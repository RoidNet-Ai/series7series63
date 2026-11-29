import 'package:flutter/foundation.dart';

/// AdMob banner unit ids come from the build, never from source:
/// `--dart-define=ADMOB_BANNER_ANDROID=ca-app-pub-.../...` and
/// `--dart-define=ADMOB_BANNER_IOS=ca-app-pub-.../...`.
/// Debug and profile builds always use Google's official test ids. A release
/// build without ids shows no banner.
class AdConfig {
  AdConfig._();

  // Google's public test banner unit IDs.
  static const String _testBannerAndroid =
      'ca-app-pub-3940256099942544/6300978111';
  static const String _testBannerIos = 'ca-app-pub-3940256099942544/2934735716';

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
      : (_ios ? _testBannerIos : _testBannerAndroid);
}
