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

  /// Pass mark text for display, e.g. "70%" or "72% (commonly reported)".
  String get passText =>
      passOfficial ? '$passPct%' : '$passPct% (commonly reported)';
}

/// Central app configuration. All app-wide values flow through here;
/// nothing is hardcoded in widgets.
class AppConfig {
  AppConfig._();

  // Identity
  static const String packageName = 'com.roidnet.series7series63';
  static const String packageSuffix = 'series7series63';
  static const String appName = 'Series & SIE Prep';
  static const String storeTitle = 'Series 7, 63 & SIE Exam Prep';
  static const String developerName = 'RoidNet';

  /// Free tier: full mock exams per day. Applies only when billing is
  /// configured (RevenueCat keys passed at build time).
  static const int freeMocksPerDay = 1;

  /// Banner ads show only when AdMob unit ids are passed at build time.
  static const bool adsEnabled = true;
  static const bool iapEnabled = false;

  // Links (all external links carry UTM tracking).
  static const String website =
      'https://roidnet.com/?utm_source=$packageSuffix';
  static const String whatsapp =
      'https://wa.me/905417121571?utm_source=$packageSuffix';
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
        passScore: 0.70),
    ExamTrack(
        id: 's7',
        name: 'General Securities Representative (Series 7)',
        short: 'Series 7',
        questions: 125,
        minutes: 225,
        passScore: 0.72),
    ExamTrack(
        id: 's63',
        name: 'Uniform Securities Agent State Law (Series 63)',
        short: 'Series 63',
        questions: 60,
        minutes: 75,
        passScore: 0.72,
        passOfficial: false),
  ];

  static ExamTrack track(String id) =>
      tracks.firstWhere((t) => t.id == id, orElse: () => tracks.first);

  // Daily goal options (questions/day)
  static const List<int> dailyGoalOptions = [10, 20, 30];
  static const int defaultDailyGoal = 20;
}
