import 'package:flutter/foundation.dart';

/// AdMob unit ids come from the build, never from source:
/// `--dart-define=ADMOB_BANNER_ANDROID=ca-app-pub-.../...` and
/// `--dart-define=ADMOB_BANNER_IOS=ca-app-pub-.../...` (same pattern for
/// INTERSTITIAL, APPOPEN, REWARDED and NATIVE). There is no test-id
/// fallback in any mode.
///
/// Empty-unit guard (Omar Work audit): an empty dart-define disables that
/// format fail-closed (no crash), but never silently: the first access
/// logs the missing define name, a debug assert logs it too, and
/// [missingDefineNames] lists every missing define for this platform so
/// CI/QA can see exactly what a release build lacked.
class AdConfig {
  AdConfig._();

  static const String _prodBannerAndroid = String.fromEnvironment(
    'ADMOB_BANNER_ANDROID',
  );
  static const String _prodBannerIos = String.fromEnvironment(
    'ADMOB_BANNER_IOS',
  );

  /// Set once the consent flow allows ads and the SDK is initialised.
  static final ValueNotifier<bool> adsReady = ValueNotifier<bool>(false);

  static bool get _ios => defaultTargetPlatform == TargetPlatform.iOS;

  static final Set<String> _loggedMissing = <String>{};

  /// Fail-closed empty-unit check: returns [unitId] unchanged; when empty,
  /// logs the missing [defineName] once (plus a debug assert log) and the
  /// caller disables the format. Release never crashes and never falls
  /// back to a test id.
  static String _checked(String format, String unitId, String defineName) {
    if (unitId.isNotEmpty) return unitId;
    final message =
        'AdConfig: $format ad unit is empty (missing --dart-define='
        '$defineName); format disabled fail-closed, no test fallback.';
    if (_loggedMissing.add(format)) {
      debugPrint(message);
      assert(() {
        debugPrint('$message (debug assert: fix the build defines)');
        return true;
      }());
    }
    return unitId;
  }

  // Interstitial, app open, rewarded, native: real ids from CI secrets via
  // dart-define; empty = format off (logged, never silent). Non-release
  // builds keep these formats off by design and do not log.
  static const String _prodInterAndroid =
      String.fromEnvironment('ADMOB_INTERSTITIAL_ANDROID');
  static const String _prodInterIos =
      String.fromEnvironment('ADMOB_INTERSTITIAL_IOS');
  static const String _prodAppopenAndroid =
      String.fromEnvironment('ADMOB_APPOPEN_ANDROID');
  static const String _prodAppopenIos =
      String.fromEnvironment('ADMOB_APPOPEN_IOS');
  static const String _prodRewardedAndroid =
      String.fromEnvironment('ADMOB_REWARDED_ANDROID');
  static const String _prodRewardedIos =
      String.fromEnvironment('ADMOB_REWARDED_IOS');
  static const String _prodNativeAndroid =
      String.fromEnvironment('ADMOB_NATIVE_ANDROID');
  static const String _prodNativeIos =
      String.fromEnvironment('ADMOB_NATIVE_IOS');

  /// Dart-define names missing (empty) for this platform, in format order.
  /// Based on the raw defines, so it is truthful in debug builds too.
  static List<String> get missingDefineNames => <String>[
        if ((_ios ? _prodBannerIos : _prodBannerAndroid).isEmpty)
          _ios ? 'ADMOB_BANNER_IOS' : 'ADMOB_BANNER_ANDROID',
        if ((_ios ? _prodInterIos : _prodInterAndroid).isEmpty)
          _ios ? 'ADMOB_INTERSTITIAL_IOS' : 'ADMOB_INTERSTITIAL_ANDROID',
        if ((_ios ? _prodAppopenIos : _prodAppopenAndroid).isEmpty)
          _ios ? 'ADMOB_APPOPEN_IOS' : 'ADMOB_APPOPEN_ANDROID',
        if ((_ios ? _prodRewardedIos : _prodRewardedAndroid).isEmpty)
          _ios ? 'ADMOB_REWARDED_IOS' : 'ADMOB_REWARDED_ANDROID',
        if ((_ios ? _prodNativeIos : _prodNativeAndroid).isEmpty)
          _ios ? 'ADMOB_NATIVE_IOS' : 'ADMOB_NATIVE_ANDROID',
      ];

  /// Logs every missing define once; safe in release (no crash).
  static void logMissingUnits() {
    final missing = missingDefineNames;
    if (missing.isNotEmpty) {
      debugPrint(
        'AdConfig: missing ad unit define(s): ${missing.join(', ')}; '
        'those formats are disabled fail-closed.',
      );
    }
  }

  /// Empty when no unit id is configured for this build (logged).
  static String get bannerUnitId => _checked(
        'banner',
        _ios ? _prodBannerIos : _prodBannerAndroid,
        _ios ? 'ADMOB_BANNER_IOS' : 'ADMOB_BANNER_ANDROID',
      );

  static bool get hasBanner => bannerUnitId.isNotEmpty;

  static String get interstitialUnitId {
    if (!kReleaseMode) return '';
    return _checked(
      'interstitial',
      _ios ? _prodInterIos : _prodInterAndroid,
      _ios ? 'ADMOB_INTERSTITIAL_IOS' : 'ADMOB_INTERSTITIAL_ANDROID',
    );
  }

  static String get appOpenUnitId {
    if (!kReleaseMode) return '';
    return _checked(
      'appOpen',
      _ios ? _prodAppopenIos : _prodAppopenAndroid,
      _ios ? 'ADMOB_APPOPEN_IOS' : 'ADMOB_APPOPEN_ANDROID',
    );
  }

  static String get rewardedUnitId {
    if (!kReleaseMode) return '';
    return _checked(
      'rewarded',
      _ios ? _prodRewardedIos : _prodRewardedAndroid,
      _ios ? 'ADMOB_REWARDED_IOS' : 'ADMOB_REWARDED_ANDROID',
    );
  }

  static String get nativeUnitId {
    if (!kReleaseMode) return '';
    return _checked(
      'native',
      _ios ? _prodNativeIos : _prodNativeAndroid,
      _ios ? 'ADMOB_NATIVE_IOS' : 'ADMOB_NATIVE_ANDROID',
    );
  }

  static bool get hasInterstitial => interstitialUnitId.isNotEmpty;
  static bool get hasAppOpen => appOpenUnitId.isNotEmpty;
  static bool get hasRewarded => rewardedUnitId.isNotEmpty;
  static bool get hasNative => nativeUnitId.isNotEmpty;

  /// True only when a real unit id is configured for this build.
  /// No test id is ever used as a fallback: without a real unit the app
  /// shows no ads at all.
  static bool get isConfigured => bannerUnitId.isNotEmpty;
}
