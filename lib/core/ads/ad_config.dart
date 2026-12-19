import 'package:flutter/foundation.dart';

/// AdMob banner unit ids come from the build, never from source:
/// `--dart-define=ADMOB_BANNER_ANDROID=ca-app-pub-.../...` and
/// `--dart-define=ADMOB_BANNER_IOS=ca-app-pub-.../...`.
/// Debug and profile builds always use Google's official test ids. A release
/// build without ids shows no banner.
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

  /// Empty when no unit id is configured for this build.
  static String get bannerUnitId => kReleaseMode
      ? (_ios ? _prodBannerIos : _prodBannerAndroid)
      : (_testBannerIos);

  // Interstitial, app open, rewarded, native: real ids from CI secrets via
  // dart-define; debug builds use Google's test units; empty = format off.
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

  static String get interstitialUnitId {
    if (kReleaseMode) return _ios ? _prodInterIos : _prodInterAndroid;
    return _testInterIos;
  }

  static String get appOpenUnitId {
    if (kReleaseMode) return _ios ? _prodAppopenIos : _prodAppopenAndroid;
    return _testAppopenIos;
  }

  static String get rewardedUnitId {
    if (kReleaseMode) return _ios ? _prodRewardedIos : _prodRewardedAndroid;
    return _testRewardedIos;
  }

  static String get nativeUnitId {
    if (kReleaseMode) return _ios ? _prodNativeIos : _prodNativeAndroid;
    return _testNativeIos;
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
