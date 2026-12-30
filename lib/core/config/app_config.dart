import '../ads/ad_config.dart';

/// One FINRA / NASAA exam the app prepares for. Figures come from the
/// official exam pages (finra.org qualification exams).
class ExamTrack {
  const ExamTrack({
    required this.id,
    required this.name,
    required this.short,
    required this.questions,
    required this.minutes,
    required this.passScore,
    this.passOfficial = true,
  });

  final String id;
  final String name;
  final String short;

  /// Number of scored questions on the real exam.
  final int questions;
  final int minutes;

  /// Passing score as a fraction (0.70 = 70%).
  final double passScore;

  /// False when the pass mark comes from third-party sources only.
  final bool passOfficial;

  int get passPct => (passScore * 100).round();
}

/// Central app configuration. All app-wide values flow through here;
/// nothing is hardcoded in widgets.
class AppConfig {
  AppConfig._();

  // Identity
  static const String packageName = 'com.roidnet.series7series63';
  static const String packageSuffix = 'series7series63';
  static const String appName = 'Series 7, 63 & SIE Prep';
  static const String storeTitle = 'Series 7, 63 & SIE Exam Prep';
  static const String developerName = 'RoidNet';

  /// Free tier: full mock exams per day. Applies only when billing is
  /// configured (RevenueCat keys passed at build time).
  static const int freeMocksPerDay = 1;

  /// Practice answers a free user can check per day. Pro is unlimited.
  static const int freePracticePerDay = 25;

  /// Banner ads show only when AdMob unit ids are passed at build time.
  static bool get adsEnabled => AdConfig.isConfigured;
  static const bool iapEnabled = true;

  /// Numeric App Store id, filled once App Store Connect confirms the app
  /// (ios_publish dry-run prints it). Empty keeps the rate button on the
  /// in-app review prompt only.
  static const String appStoreId = '6844227238';

  // Links (all external links carry UTM tracking).
  static const String website =
      'https://roidnet.com/?utm_source=$packageSuffix';
  static const String playStoreUrl =
      'https://play.google.com/store/apps/details?id=$packageName&utm_source=$packageSuffix';

  /// Exam rules as published by FINRA (SIE, Series 7) and NASAA via FINRA
  /// (Series 63). Order is the display order.
  static const List<ExamTrack> tracks = [
    ExamTrack(
      id: 'sie',
      name: 'Securities Industry Essentials (SIE)',
      short: 'SIE',
      questions: 75,
      minutes: 105,
      passScore: 0.70,
    ),
    ExamTrack(
      id: 's7',
      name: 'General Securities Representative (Series 7)',
      short: 'Series 7',
      questions: 125,
      minutes: 225,
      passScore: 0.72,
    ),
    ExamTrack(
      id: 's63',
      name: 'Uniform Securities Agent State Law (Series 63)',
      short: 'Series 63',
      questions: 60,
      minutes: 75,
      passScore: 43 / 60, // NASAA: at least 43 of 60 scored questions
    ),
  ];

  static ExamTrack track(String id) =>
      tracks.firstWhere((t) => t.id == id, orElse: () => tracks.first);

  // Daily goal options (questions/day)
  static const List<int> dailyGoalOptions = [10, 20, 30];
  static const int defaultDailyGoal = 20;

  // Standard RoidNet settings/contact config (skills: roidnet-standards)
  static const bool isReligiousApp = false;
  static const String feedbackCollection = 'feedback';
  static String get privacyPolicyUrl =>
      'https://roidnet.com/links/app-privacy.html?utm_source=$packageSuffix';
  static String get termsOfUseUrl =>
      'https://roidnet.com/links/app-terms.html?utm_source=$packageSuffix';
  static String get iqraUrl =>
      'https://roidnet.com/links/iqra.html?utm_source=$packageSuffix';
  static String get ourAppsUrl =>
      'https://roidnet.com/links/apps.html?utm_source=$packageSuffix';
  static String get whatsappChannelUrl =>
      'https://roidnet.com/l/wa-channel/?utm_source=$packageSuffix';
  static const String roidnetUrl = 'https://roidnet.com/';
  static const String supportEmail = 'info@roidnet.com';
  static const String whatsappNumber = '+963933025098';
  static String getWhatsappUrl(String languageCode) {
    final isArabic = languageCode == 'ar';
    final waName = appName;
    final message = isArabic
        ? 'السلام عليكم، أنا قادم من تطبيق ($waName) وأرغب في الاستفسار عن خدمات تطوير التطبيقات مخصصة.'
        : 'Hello, I need help with the ($waName) app.';
    return 'https://wa.me/${whatsappNumber.replaceAll('+', '').replaceAll(' ', '')}?text=${Uri.encodeComponent(message)}';
  }

  // English/US UI: support email is the primary contact (2026-12-18).
  // Arabic UI keeps the WhatsApp button above; the number itself is
  // never shown as text in either language.
  static String getSupportEmailUrl() {
    final subject = Uri.encodeComponent('$appName support');
    return 'mailto:$supportEmail?subject=$subject';
  }
}
