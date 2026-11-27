import 'package:material_ui/material_ui.dart';

/// String table. All user-facing text goes through here so a locale
/// (e.g. Spanish) can be added later by adding one more map.
class Strings {
  Strings(this.code);
  final String code;

  static Strings of(BuildContext context) =>
      Strings(Localizations.localeOf(context).languageCode);

  String t(String key, [Map<String, String> args = const {}]) {
    var value = (_table[code] ?? _table['en']!)[key] ?? _table['en']![key] ?? key;
    args.forEach((k, v) => value = value.replaceAll('{$k}', v));
    return value;
  }

  static const Map<String, Map<String, String>> _table = {
    'en': {
      'appName': 'Series & SIE Prep',
      'tabHome': 'Home',
      'tabPractice': 'Practice',
      'tabExam': 'Exam',
      'tabReview': 'Review',
      'tabStats': 'Stats',
      'tabSettings': 'Settings',
      'pressBackAgain': 'Press back again to exit',

      // Onboarding
      'onboardingTitle': 'Which exam are you preparing for?',
      'onboardingSubtitle': 'Pick your first exam. Its topics come first, and you can study the others any time.',
      'onboardingDone': 'Build my plan',

      // Home
      'homeGreeting': 'Ready for your exam?',
      'homeReadiness': 'Question bank covered',
      'homeOfBank': '{done} of {total} questions answered',
      'homeContinue': 'Continue',
      'homeDailyGoal': 'Daily goal',
      'homeAccuracy': 'Accuracy: {acc}% (pass mark {pass})',
      'homeAccuracyNeed': 'Answer 20 questions to see your accuracy against the pass mark.',
      'homeAccuracyNote': 'Your own practice accuracy, not a prediction of your exam result.',
      'trackHeader': '{name}',
      'trackExamInfo': '{n} questions, {min} min, pass mark {pct}',
      'examFull': 'Full mock exam',
      'examFullSub': '{n} questions from the {name} bank, timed to the real pace. The real exam has {real}.',
      'onboardingTrackSie': 'Start here if you have no FINRA exam yet. Required before any representative exam.',
      'onboardingTrackS7': 'General Securities Representative: the broad exam for selling most securities.',
      'onboardingTrackS63': 'State law exam for securities agents. Covers state registration and conduct rules.',
      'homeDailyProgress': '{done} / {goal} today',
      'homeStreak': '{n}-day streak',
      'homeCategories': 'Study by category',
      'homeQuickExam': 'Exam simulator',
      'homeQuickMissed': 'Missed questions',
      'homeQuickBookmarks': 'Bookmarks',
      'homeQuickSearch': 'Search',
      'comingSoon': 'Coming soon',
      'sampleTag': 'Sample',
      'questionsCount': '{n} questions',

      // Practice
      'practiceTitle': 'Practice',
      'smartModes': 'Quick modes',
      'smartRandom': 'Random 20',
      'smartRandomSub': 'Mixed questions from every category',
      'smartHard': 'Hard questions',
      'smartHardSub': 'Questions you get wrong most often',
      'smartSaved': 'Saved questions',
      'smartSavedSub': 'Your bookmarks',
      'smartDiagnostic': 'Diagnostic test',
      'smartDiagnosticSub': '30 mixed questions from your exam, timed, no feedback until the end',
      'smartEmpty': 'Nothing here yet. Answer some questions first.',
      'practiceStart': 'Start practice',
      'practiceAll': 'All questions',
      'practiceUnseen': 'Unseen only',
      'practiceMissed': 'Previously missed',

      // Quiz
      'questionOf': 'Question {current} of {total}',
      'checkAnswer': 'Check',
      'nextQuestion': 'Next',
      'finishQuiz': 'Finish',
      'correctAnswer': 'Correct',
      'wrongAnswer': 'Incorrect',
      'explanation': 'Explanation',
      'sourceLabel': 'Source',
      'bookmark': 'Bookmark',
      'bookmarked': 'Bookmarked',
      'quitQuiz': 'End session?',
      'quitQuizBody': 'Your progress in this session will be lost.',
      'keepGoing': 'Keep going',
      'endSession': 'End session',
      'timeLeft': '{time} left',

      // Exam
      'examTitle': 'Exam simulator',
      'examSubtitle':
          'Timed, no feedback until the end. Pass marks follow the real exams.',
      'examQuestions': '{n} questions',
      'examMinutes': '~{n} min',
      'examStart': 'Start exam',
      'examAllMixed': 'All topics mixed',

      // Results
      'resultsPassed': 'At or above the pass mark',
      'resultsFailed': 'Below the pass mark',
      'resultsScore': '{correct} / {total} correct',
      'resultsPct': '{pct}%',
      'resultsReview': 'Review answers',
      'resultsRetryMissed': 'Retry missed',
      'resultsNewSession': 'New session',
      'resultsBackHome': 'Back to home',
      'resultsTime': 'Time used: {time}',

      // Review
      'reviewMissed': 'Missed questions',
      'reviewBookmarks': 'Bookmarked',
      'reviewEmptyMissed': 'No missed questions. Nice work.',
      'reviewEmptyBookmarks': 'No bookmarks yet. Tap the bookmark icon on any question.',
      'reviewCleared': 'Removed from missed after two correct answers in a row',

      // Search
      'searchHint': 'Search questions, topics, rules...',
      'searchEmpty': 'No matches. Try another word.',

      // Stats
      'statsTitle': 'Your stats',
      'statsAnswered': 'Answered',
      'statsAccuracy': 'Accuracy',
      'statsByCategory': 'Accuracy by category',
      'statsExams': 'Exam history',
      'statsNoExams': 'No exams taken yet.',
      'statsPassed': 'Passed',
      'statsFailed': 'Failed',
      'statsBestCategory': 'Strongest topic',
      'statsWorstCategory': 'Needs work',

      // Settings
      'settingsTitle': 'Settings',
      'settingsTheme': 'Theme',
      'themeSystem': 'System',
      'themeLight': 'Light',
      'themeDark': 'Dark',
      'settingsDailyGoal': 'Daily goal',
      'settingsDailyGoalSub': '{n} questions per day',
      'settingsReset': 'Reset all progress',
      'settingsResetConfirm': 'This deletes every answer, streak and exam result. Sure?',
      'settingsResetYes': 'Reset everything',
      'cancel': 'Cancel',
      'settingsShare': 'Share this app',
      'settingsRate': 'Rate the app',
      'settingsAbout': 'About & disclaimer',
      'settingsPrivacy': 'Privacy',
      'settingsPrivacyBody':
          'Questions, answers and progress are stored on your phone and are not uploaded. No account is needed. The app shows ads through Google AdMob, which may use device identifiers and, where you allow it, personalized ads. In some regions you can change your ad choices when asked. Purchases are handled by the app store and RevenueCat; we do not see your payment details.',
      'developedBy': 'Developed by RoidNet',
      'customAppPitch': 'Request a custom mobile app for your business',
      'contactWhatsapp': 'WhatsApp',
      'website': 'Website',
      'version': 'Version {v}',

      // Disclaimer
      'disclaimerTitle': 'About & disclaimer',
      'disclaimerBody':
          'Series & SIE Prep contains practice questions written by RoidNet. They are NOT official '
          'exam questions and are not copied from FINRA, NASAA or any exam provider. They are based on '
          'public rules and the published FINRA and NASAA content outlines.\n\n'
          'Rules, limits and exam formats change. Always confirm details with the current FINRA and '
          'NASAA content outlines and rule text before relying on them. Practice results do not predict '
          'your result on the real exam.\n\n'
          'This app does not give investment, legal or tax advice.\n\n'
          'Series & SIE Prep is an independent app. It is not affiliated with or endorsed by FINRA, NASAA, '
          'the SEC or any exam provider. SIE, Series 7 and Series 63 are names of exams administered by '
          'FINRA.',
      'disclaimerAccept': 'I understand',

      // Misc
      'ok': 'OK',
      'done': 'Done',
      'seeAll': 'See all',
      'emptyCategoryBody': 'Questions for this topic are being written and will ship in an update.',

      // Billing, onboarding, languages
      'close': 'Close',
      'back': 'Back',
      'continue': 'Continue',
      'retry': 'Try again',
      'welcomeTitle': 'Prepare for the SIE, Series 7 and Series 63',
      'welcomeSub': 'Practice that follows your progress, with every answer explained and sourced.',
      'welcomeB1': 'Original questions with a full explanation for each answer',
      'welcomeB2': 'Timed mock exams with the real question count and pass mark',
      'welcomeB3': 'See your accuracy and weak topics',
      'dateTitle': 'When is your test?',
      'dateSub': 'We use this to set your study pace.',
      'date_soon': 'Within 2 weeks',
      'date_month': 'Within a month',
      'date_later': 'In 1 to 3 months',
      'date_none': 'No date yet',
      'goalTitle': 'Pick a daily goal',
      'goalSub': 'A small daily habit beats a last-minute cram.',
      'goalPlan': '{n} questions a day covers all {total} questions in about {days} days.',
      'paywallTitle': 'Unlock everything for your exam',
      'paywallLimitTitle': 'You used today\'s free mock exam',
      'paywallResultTitle': 'Ready for the next mock exam?',
      'paywallSub': 'Free keeps core practice and one mock exam a day. Pro removes the limits.',
      'paywallB1': 'Unlimited full mock exams',
      'paywallB2': 'Weak-area drills built from your mistakes',
      'paywallB3': 'Remove ads',
      'paywallB4': 'Everything works offline',
      'plansUnavailable': 'Plans could not be loaded. Check your connection and try again.',
      'perWeek': '{price} per week',
      'perMonth': '{price} per month',
      'plan_pro_monthly': 'Monthly',
      'plan_pro_yearly': 'Yearly',
      'plan_pro_lifetime': 'Lifetime',
      'planLifetimeNote': 'One payment, yours for good',
      'planMonthlyNote': 'Renews every month until you cancel',
      'planRecommended': 'Recommended',
      'ctaContinue': 'Continue',
      'purchaseFailed': 'The purchase did not go through. You have not been charged.',
      'restorePurchases': 'Restore purchases',
      'restoreOk': 'Purchases restored',
      'restoreNone': 'No purchases found to restore',
      'legalSub': 'Monthly and yearly plans are subscriptions. They renew automatically at the price shown, in the same period, until you cancel. Payment is charged to your store account at confirmation and again at each renewal. If the store shows an introductory price or free period, its terms and the date of the first full charge appear before you confirm. Manage or cancel any time in your store account settings; deleting the app does not cancel a subscription.',
      'legalOneOff': 'One-time payment charged to your store account. It does not renew.',
      'welcomeOffer': 'One-time welcome offer',
      'proUpgrade': 'Upgrade to Pro',
      'proActive': 'Pro is active',
      'examSuffix': 'exam',
      'suffixNew': 'new',
      'suffixMissed': 'missed',
    },
  };
}

extension Tr on BuildContext {

  String tr(String key, [Map<String, String> args = const {}]) =>
      Strings.of(this).t(key, args);
}
