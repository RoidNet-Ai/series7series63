import 'dart:io' show Platform;

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/ads/fullscreen_ads.dart';
import 'core/ads/ad_config.dart';
import 'core/config/app_config.dart';
import 'core/services/firebase_boot.dart';
import 'core/state/app_state.dart';

class _AdLifecycle extends WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) FullScreenAds.onAppPaused();
    if (state == AppLifecycleState.resumed) FullScreenAds.onAppResumed();
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseBoot.init();
  final prefs = await SharedPreferences.getInstance();

  // Smart review prompt: on the 2nd open, 3 seconds after launch.
  final opens = (prefs.getInt('open_count') ?? 0) + 1;
  await prefs.setInt('open_count', opens);
  if (opens == 2) {
    Future.delayed(const Duration(seconds: 3), () async {
      try {
        final r = InAppReview.instance;
        if (await r.isAvailable()) await r.requestReview();
      } catch (_) {
        // Review prompt is best-effort only.
      }
    });
  }

  if (AppConfig.adsEnabled && !kIsWeb) {
    // Ask for consent where required (EEA/UK), then start the ads SDK.
    // Never block app start on it.
    Future<void> startAdsWhenAllowed([int attempt = 0]) async {
      // canRequestAds() reflects the UMP state, so this stays policy-safe:
      // it only starts the SDK when consent is not required or was given.
      // A single false here used to leave the app with no ads for the whole
      // session, so re-check and retry with backoff instead of checking once.
      var allowed = false;
      try {
        allowed = await ConsentInformation.instance.canRequestAds();
      } catch (_) {
        // Treat an SDK error as "not yet": the retry below covers it.
      }
      if (!allowed) {
        if (attempt < 4) {
          await Future<void>.delayed(Duration(seconds: 3 * (attempt + 1)));
          return startAdsWhenAllowed(attempt + 1);
        }
        debugPrint('Ads: consent not granted after ${attempt + 1} checks');
        return;
      }
      if (attempt == 0 && Platform.isIOS) {
        // Apple needs the app active before the tracking prompt; ask once.
        await Future<void>.delayed(const Duration(milliseconds: 1200));
        try {
          await AppTrackingTransparency.requestTrackingAuthorization();
        } catch (_) {
          // Not available on this iOS version: ads still start.
        }
      }
      try {
        await MobileAds.instance.initialize();
        AdConfig.adsReady.value = true;
      FullScreenAds.start();
      } catch (e) {
        debugPrint('MobileAds init failed: $e');
        if (attempt < 4) {
          await Future<void>.delayed(Duration(seconds: 3 * (attempt + 1)));
          return startAdsWhenAllowed(attempt + 1);
        }
      }
    }

    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () async {
        await ConsentForm.loadAndShowConsentFormIfRequired((_) {});
        await startAdsWhenAllowed();
      },
      (_) {
        // Consent-info failure must not silently kill ads: start when allowed.
        startAdsWhenAllowed();
      },
    );
  }

  WidgetsBinding.instance.addObserver(_AdLifecycle());
  // A failing widget must never hand the user a blank grey screen: show the
  // exception and the first frames of the stack instead of Flutter's grey box.
  ErrorWidget.builder = (details) => _BuildErrorCard(details);

  runApp(
    ProviderScope(
      overrides: [prefsProvider.overrideWithValue(prefs)],
      child: const SeriesPrepApp(),
    ),
  );
}

/// Shown in place of Flutter's grey box when a build throws.
class _BuildErrorCard extends StatelessWidget {
  const _BuildErrorCard(this.details);
  final FlutterErrorDetails details;

  @override
  Widget build(BuildContext context) {
    final stack =
        details.stack?.toString().split('\n').take(6).join('\n') ?? '';
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        color: const Color(0xFFFDF3E7),
        alignment: Alignment.topLeft,
        padding: const EdgeInsets.fromLTRB(14, 40, 14, 14),
        child: SingleChildScrollView(
          child: Text(
            'Build error\n\n${details.exceptionAsString()}\n\n$stack',
            style: const TextStyle(
              fontSize: 12,
              height: 1.35,
              color: Color(0xFF7A1F1F),
            ),
          ),
        ),
      ),
    );
  }
}
