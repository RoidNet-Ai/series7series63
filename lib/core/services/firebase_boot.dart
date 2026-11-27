import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart'
    show PlatformDispatcher, FlutterError, debugPrint, kIsWeb;

/// Starts Firebase when the build has its config files. Builds without
/// google-services.json or GoogleService-Info.plist keep working: every
/// Firebase feature is simply off.
class FirebaseBoot {
  FirebaseBoot._();
  static bool ready = false;

  static Future<void> init() async {
    if (kIsWeb) return;
    try {
      await Firebase.initializeApp();
      ready = true;
      FlutterError.onError =
          FirebaseCrashlytics.instance.recordFlutterFatalError;
      PlatformDispatcher.instance.onError = (error, stack) {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
        return true;
      };
      await FirebaseAnalytics.instance.logAppOpen();
    } catch (e) {
      debugPrint('Firebase not configured: $e');
    }
  }

  static Future<void> log(String name, [Map<String, Object>? params]) async {
    if (!ready) return;
    try {
      await FirebaseAnalytics.instance.logEvent(name: name, parameters: params);
    } catch (_) {}
  }
}
