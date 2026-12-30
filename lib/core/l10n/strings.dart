import 'package:material_ui/material_ui.dart';

/// String table. All user-facing text goes through here so a locale
/// (e.g. Spanish) can be added later by adding one more map.
class Strings {
  Strings(this.code);
  final String code;

  static Strings of(BuildContext context) =>
      Strings(Localizations.localeOf(context).languageCode);

  String t(String key, [Map<String, String> args = const {}]) {
    var value =
        (_table[code] ?? _table['en']!)[key] ?? _table['en']![key] ?? key;
    args.forEach((k, v) {
      final formMap = code == 'ar' ? _arCountForms[key] : null;
      final forms = formMap == null ? null : formMap[k];
      final n = forms == null ? null : int.tryParse(v);
      if (forms != null && n != null) {
        if (n == 0) {
          value = value.replaceAll('{$k}', _zeroPhrase(forms));
        } else {
  var f = n == 1
              ? forms[0]
              : n == 2
                  ? forms[1]
                  : (n >= 3 && n <= 10)
                      ? forms[2]
                      : forms[3];
          if (n == 2 &&
              forms.length > 4 &&
              _arObliqueContext(value, '{$k}')) {
            f = forms[4];
          }
          value = value.replaceAll('{$k}', f.replaceAll('N', '$n'));
        }
      } else {
        value = value.replaceAll('{$k}', v);
      }
    });
    return value;
  }

  /// A count of nothing is a sentence, not a numeral with a noun.
  ///
  /// Zero is not in the three-to-ten bucket and not in the eleven-plus bucket,
  /// so the picker used to hand it the many form, which is the accusative
  /// singular a count above ten takes. Arabic says "لا توجد أسئلة بعد" instead,
  /// and the plural comes from the table's own few form so the wording stays
  /// inside the table rather than being written again here.
  static String _zeroPhrase(List<String> forms) {
    final few = forms.length > 2 ? forms[2] : '';
    final noun = few.replaceFirst(RegExp(r'^N\s*'), '');
    return noun.isEmpty ? 'لا شيء بعد' : 'لا توجد $noun بعد';
  }

  /// Arabic prepositions and construct (idafa) heads that put a following
  /// dual into the oblique form (في يومين / سلسلة يومين / مراجعة سؤالين,
  /// not يومان/سؤالان).
  static const Set<String> _arPrepositions = {
    'في', 'من', 'إلى', 'الى', 'على', 'عن', 'ب', 'ل', 'خلال', 'نحو', 'مع',
    'حتى', 'مذ', 'منذ', 'بعد', 'قبل', 'بين', 'لدى', 'ضمن',
    // construct (idafa) heads also govern the genitive: سلسلة يومين
    'سلسلة', 'مراجعة',
  };

  /// True when [placeholder] in [value] directly follows an Arabic
  /// preposition, so a dual count form must use its oblique variant.
  static bool _arObliqueContext(String value, String placeholder) {
    final i = value.indexOf(placeholder);
    if (i <= 0) return false;
    final before = value.substring(0, i).trimRight();
    final sp = before.lastIndexOf(' ');
    var word = sp < 0 ? before : before.substring(sp + 1);
    // Strip attached punctuation (e.g. 'سلسلة:' before the placeholder).
    word = word.replaceAll(RegExp(r'[:،.!؟?;]+$'), '');
    return _arPrepositions.contains(word);
  }

  /// Arabic count phrases per key+arg: [one, two, few (3-10), many (11+),
  /// oblique two].
  /// 'N' marks where the number goes. Keeps plural agreement correct.
  static const Map<String, Map<String, List<String>>> _arCountForms = {
    'homeStreak': {'n': day},
    'questionsCount': {'n': question},
    'examQuestions': {'n': question},
    'examMinutes': {'n': minute},
    'settingsDailyGoalSub': {'n': question},
    'goalPlan': {'n': question, 'days': day},
    'trackExamInfo': {'n': question, 'min': minute},
    'examFullSub': {'n': question},
    'homeOfBank': {'done': question, 'total': question},
  };
  static const List<String> day = ['يوم واحد', 'يومان', 'N أيام', 'N يومًا', 'يومين'];
  static const List<String> question = ['سؤال واحد', 'سؤالان', 'N أسئلة', 'N سؤالًا', 'سؤالين'];
  static const List<String> minute = ['دقيقة واحدة', 'دقيقتان', 'N دقائق', 'N دقيقة', 'دقيقتين'];

  /// The whole table, for the shared locale-completeness guard.
  /// Test-facing only; nothing in the app reads it.
  static Map<String, Map<String, String>> get debugTables => _table;

  static const Map<String, Map<String, String>> _table = {
    'en': {
      'adLabel': 'Ad',
      'limitTitle': 'Daily free limit reached',
      'limitBody': 'Watch a short ad for 10 more answers today, or go Pro for unlimited practice.',
      'watchAdBonus': 'Watch ad for +10',
      'dailyBonusUsed': "Today's extra answers are used up · resets tomorrow",
      'seePro': 'See Pro plans',
      'notNow': 'Not now',
      'appName': 'Series 7, 63 & SIE Prep',
      'nDone': '{n} done',
      'nMissed': '{n} missed',
      'passCommon': '{pct}% (commonly reported)',
      'settingsLanguage': 'Language',
      'langSystem': 'Device language',
      'translatedNote': 'The app is translated. Questions, answer choices and explanations stay in English, like the real exam.',
      'questionsEnglishNote':
          'Questions and explanations are in English, like the real exam.',
      'tabHome': 'Home',
      'tabPractice': 'Practice',
      'tabExam': 'Exam',
      'tabReview': 'Review',
      'tabStats': 'Stats',
      'tabSettings': 'Settings',
      'pressBackAgain': 'Press back again to exit',
      'updateTitle': 'Update available',
      'updateMsg': 'Version {v} is available with improvements. Please update.',
      'updateLater': 'Later',
      'updateNow': 'Update now',

      // Onboarding
      'onboardingTitle': 'Which exam are you preparing for?',
      'onboardingSubtitle': 'Pick your first exam. Its topics come first, and you can study the others any time.',
      'onboardingDone': 'Build my plan',

      // Home
      'homeGreeting': 'Ready for your exam?',
      'homeReadiness': 'Question bank covered',
      'homeOfBank': '{done} of {total} questions answered',
      'homeOfBankNone': 'No questions answered yet',
      'homeContinue': 'Continue',
      'homeDailyGoal': 'Daily goal',
      'homeAccuracy': 'Accuracy: {acc}% (pass mark {pass})',
      'homeAccuracyNeed':
          'Answer 20 questions to see your accuracy against the pass mark.',
      'homeAccuracyNote':
          'Your own practice accuracy, not a prediction of your exam result.',
      'trackHeader': '{name}',
      'trackExamInfo': '{n} questions, {min} min, pass mark {pct}',
      'examFull': 'Full mock exam',
      'examFullSub': '{n} questions from the {name} bank, timed to the real pace and pass mark.',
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
      'bankFreePart': 'First {n} free',
      'bankPaidPart': '{n} with Pro',
      'practiceFreeLine': 'Free {free} questions · {paid} with Pro',
      'bankUnlockAd': 'Watch an ad · open 10 questions',
      'bankUnlockDone': '{n} more questions opened',
      'smartModes': 'Quick modes',
      'smartRandom': 'Random 20',
      'smartRandomSub': 'Mixed questions from every category',
      'smartHard': 'Hard questions',
      'smartHardSub': 'Questions you get wrong most often',
      'smartSaved': 'Saved questions',
      'smartSavedSub': 'Your bookmarks',
      'smartDiagnostic': 'Diagnostic test',
      'smartDiagnosticSub':
          '30 mixed questions from your exam, timed, no feedback until the end',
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
      'reviewEmptyBookmarks':
          'No bookmarks yet. Tap the bookmark icon on any question.',
      'reviewCleared': 'Removed from missed after two correct answers in a row',

      // Search
      'searchHint': 'Search questions, topics, rules...',
      'searchEmpty': 'No matches. Try another word.',
      'glossary': 'Glossary',
      'glossaryHint': 'Search exam terms...',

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
      'settingsResetConfirm':
          'This deletes every answer, streak and exam result. Sure?',
      'settingsResetYes': 'Reset everything',
      'cancel': 'Cancel',
      'settingsShare': 'Share this app',
      'settingsRate': 'Rate the app',
      'settingsAbout': 'About & disclaimer',
      'settingsPrivacy': 'Privacy',
      'settingsPrivacyBody': 'Questions, answers and progress are stored on your phone and are not uploaded. No account is needed. The app shows ads through Google AdMob, which may use device identifiers and, where you allow it, personalized ads. In some regions you can change your ad choices when asked. Purchases are handled by the app store and RevenueCat; we do not see your payment details.',
      'developedBy': 'Developed by RoidNet',
      'contactSubtitle': 'Need help with this app? Email support.',
      'contactEmail': 'Email support',
      'contactWhatsapp': 'WhatsApp',
      'website': 'Website',
      'version': 'Version {v}',

      // Disclaimer
      'disclaimerTitle': 'About & disclaimer',
      'disclaimerBody':
          'Series 7, 63 & SIE Prep contains practice questions written by RoidNet. They are NOT official '
          'exam questions and are not copied from FINRA, NASAA or any exam provider. They are based on '
          'public rules and the published FINRA and NASAA content outlines.\n\n'
          'Rules, limits and exam formats change. Always confirm details with the current FINRA and '
          'NASAA content outlines and rule text before relying on them. Practice results do not predict '
          'your result on the real exam.\n\n'
          'This app does not give investment, legal or tax advice.\n\n'
          'Series 7, 63 & SIE Prep is an independent app. It is not affiliated with or endorsed by FINRA, NASAA, '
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
      'welcomeB2':
          'Timed mock exams with the real question count and pass mark',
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
      'pwColFree': 'Free',
      'pwColPro': 'Pro',
      'pwRowQ': 'Practice questions',
      'pwQFree': '{n} per day',
      'pwQPro': 'Unlimited',
      'pwRowMock': 'Mock exams',
      'pwMFree': '1 per day',
      'pwMPro': 'Unlimited',
      'pwRowDrill': 'Weak-area drills',
      'pwDFree': 'Locked',
      'pwDPro': 'Open',
      'pwRowAds': 'Ads',
      'pwAFree': 'Shown',
      'pwAPro': 'All removed',
      'paywallPracticeLimitTitle': 'You used today\'s free practice questions',
      'paywallB2': 'Weak-area drills built from your mistakes',
      'paywallB3': 'Supports ongoing development',
      'paywallB4': 'Everything works offline',
      'plansUnavailable':
          'Plans could not be loaded. Check your connection and try again.',
      'perWeek': '{price} per week',
      'perMonth': '{price} per month',
      'plan_pro_weekly': 'Weekly',
      'plan_pro_monthly': 'Monthly',
      'plan_pro_yearly': 'Yearly',
      'plan_pro_lifetime': 'Lifetime',
      'planLifetimeNote': 'One payment, yours for good',
      'planMonthlyNote': 'Renews every month until you cancel',
      'planWeeklyNote': 'Renews every week until you cancel',
      'planRecommended': 'Recommended',
      'ctaContinue': 'Continue',
      'purchaseFailed':
          'The purchase did not go through. You have not been charged.',
      'restorePurchases': 'Restore purchases',
      'termsOfUse': 'Terms of Use',
      'privacyPolicy': 'Privacy Policy',
      'restoreOk': 'Purchases restored',
      'restoreNone': 'No purchases found to restore',
      'legalSub': 'Weekly, monthly and yearly plans are subscriptions. They renew automatically at the price shown, in the same period, until you cancel. Payment is charged to your store account at confirmation and again at each renewal. If the store shows an introductory price or free period, its terms and the date of the first full charge appear before you confirm. Manage or cancel any time in your store account settings; deleting the app does not cancel a subscription.',
      'legalOneOff':
          'One-time payment charged to your store account. It does not renew.',
      'welcomeOffer': 'One-time welcome offer',
      'proUpgrade': 'Upgrade to Pro',
      'proActive': 'Pro is active',
      'examSuffix': 'exam',
      'suffixNew': 'new',
      'suffixMissed': 'missed',
    },
    'ar': {
      'adLabel': 'إعلان',
      'limitTitle': 'وصلت إلى الحد المجاني اليومي',
      'limitBody': 'شاهد إعلاناً قصيراً لتحصل على ١٠ إجابات إضافية اليوم، أو اشترك في Pro للتدريب غير المحدود.',
      'watchAdBonus': 'شاهد إعلاناً مقابل +١٠',
      'dailyBonusUsed': 'انتهت الإجابات الإضافية لهذا اليوم · تتجدد غدًا',
      'seePro': 'عرض خطط Pro',
      'notNow': 'ليس الآن',
      'nDone': 'المُنجز {n}',
      'nMissed': 'الأخطاء {n}',
      'passCommon': '{pct}% (رقم متداول)',
      'settingsLanguage': 'اللغة',
      'langSystem': 'لغة الجهاز',
      'translatedNote': 'واجهة التطبيق مترجمة. تبقى الأسئلة والخيارات والشروح بالإنجليزية، مثل الاختبار الحقيقي.',
      'questionsEnglishNote':
          'الأسئلة والشروح بالإنجليزية، مثل الاختبار الحقيقي.',
      'appName': 'تحضير Series ٧ و٦٣ وSIE',
      'tabHome': 'الرئيسية',
      'tabPractice': 'التدريب',
      'tabExam': 'الاختبار',
      'tabReview': 'المراجعة',
      'tabStats': 'الإحصاءات',
      'tabSettings': 'الإعدادات',
      'pressBackAgain': 'اضغط رجوع مرة أخرى للخروج',
      'updateTitle': 'يتوفر تحديث',
      'updateMsg': 'يتوفر الإصدار {v} مع تحسينات. يرجى التحديث.',
      'updateLater': 'لاحقاً',
      'updateNow': 'تحديث الآن',
      'onboardingTitle': 'لأي اختبار تستعد؟',
      'onboardingSubtitle': 'اختر اختبارك الأول. تأتي مواضيعه أولاً، ويمكنك دراسة الاختبارات الأخرى في أي وقت.',
      'onboardingDone': 'أنشئ خطتي',
      'homeGreeting': 'هل أنت جاهز لاختبارك؟',
      'homeReadiness': 'نسبة بنك الأسئلة التي غطيتها',
      'homeOfBank': 'أجبت عن {done} من {total}',
      'homeOfBankNone': 'لم تحل أي سؤال بعد',
      'homeContinue': 'متابعة',
      'homeDailyGoal': 'الهدف اليومي',
      'homeAccuracy': 'الدقة: {acc}% (درجة النجاح {pass})',
      'homeAccuracyNeed': 'أجب عن ٢٠ سؤالاً لترى دقتك مقارنة بدرجة النجاح.',
      'homeAccuracyNote':
          'هذه دقتك في التدريب فقط، وليست توقعاً لنتيجتك في الاختبار.',
      'trackHeader': '{name}',
      'trackExamInfo': '{n}، {min}، درجة النجاح {pct}',
      'examFull': 'اختبار تجريبي كامل',
      'examFullSub': '{n} من بنك {name}، بوقت مطابق للإيقاع الحقيقي ودرجة النجاح.',
      'onboardingTrackSie': 'ابدأ من هنا إذا لم تجتز أي اختبار FINRA بعد. مطلوب قبل أي اختبار تمثيل.',
      'onboardingTrackS7': 'ممثل الأوراق المالية العام: الاختبار الواسع لبيع معظم الأوراق المالية.',
      'onboardingTrackS63': 'اختبار قانون الولاية لوكلاء الأوراق المالية. يغطي التسجيل في الولاية وقواعد السلوك.',
      'homeDailyProgress': '{done} / {goal} اليوم',
      'homeStreak': 'سلسلة {n}',
      'homeCategories': 'الدراسة حسب القسم',
      'homeQuickExam': 'محاكي الاختبار',
      'homeQuickMissed': 'الأسئلة الخاطئة',
      'homeQuickBookmarks': 'المحفوظة',
      'homeQuickSearch': 'بحث',
      'comingSoon': 'قريباً',
      'sampleTag': 'عيّنة',
      'questionsCount': '{n}',
      'practiceTitle': 'التدريب',
      'bankFreePart': 'أول {n} مجانًا',
      'bankPaidPart': '{n} مع Pro',
      'practiceFreeLine': 'مجاني {free} سؤالًا · مع Pro {paid} سؤالًا',
      'bankUnlockAd': 'شاهد إعلانًا · افتح ١٠ أسئلة',
      'bankUnlockDone': 'تم فتح {n} أسئلة إضافية',
      'smartModes': 'أوضاع سريعة',
      'smartRandom': 'عشوائي ٢٠',
      'smartRandomSub': 'أسئلة متنوعة من كل الأقسام',
      'smartHard': 'الأسئلة الصعبة',
      'smartHardSub': 'الأسئلة التي تخطئ فيها أكثر',
      'smartSaved': 'الأسئلة المحفوظة',
      'smartSavedSub': 'إشاراتك المرجعية',
      'smartDiagnostic': 'اختبار تشخيصي',
      'smartDiagnosticSub':
          '٣٠ سؤالاً متنوعاً من اختبارك، بوقت محدد ودون ملاحظات حتى النهاية',
      'smartEmpty': 'لا شيء هنا بعد. أجب عن بعض الأسئلة أولاً.',
      'practiceStart': 'ابدأ التدريب',
      'practiceAll': 'كل الأسئلة',
      'practiceUnseen': 'غير المعروضة فقط',
      'practiceMissed': 'التي أخطأت فيها سابقاً',
      'questionOf': 'السؤال {current} من {total}',
      'checkAnswer': 'تحقق',
      'nextQuestion': 'التالي',
      'finishQuiz': 'إنهاء',
      'correctAnswer': 'صحيح',
      'wrongAnswer': 'خطأ',
      'explanation': 'الشرح',
      'sourceLabel': 'المصدر',
      'bookmark': 'حفظ',
      'bookmarked': 'محفوظ',
      'quitQuiz': 'إنهاء الجلسة؟',
      'quitQuizBody': 'سيضيع تقدمك في هذه الجلسة.',
      'keepGoing': 'واصل',
      'endSession': 'إنهاء الجلسة',
      'timeLeft': 'المتبقي {time}',
      'examTitle': 'محاكي الاختبار',
      'examSubtitle': 'بوقت محدد ودون ملاحظات حتى النهاية. درجات النجاح تتبع الاختبارات الحقيقية.',
      'examQuestions': '{n}',
      'examMinutes': '~{n}',
      'examStart': 'ابدأ الاختبار',
      'examAllMixed': 'كل المواضيع مختلطة',
      'resultsPassed': 'عند درجة النجاح أو أعلى منها',
      'resultsFailed': 'أقل من درجة النجاح',
      'resultsScore': '{correct} / {total} صحيحة',
      'resultsPct': '{pct}%',
      'resultsReview': 'مراجعة الإجابات',
      'resultsRetryMissed': 'أعد الخاطئة',
      'resultsNewSession': 'جلسة جديدة',
      'resultsBackHome': 'العودة إلى الرئيسية',
      'resultsTime': 'الوقت المستغرق: {time}',
      'reviewMissed': 'الأسئلة الخاطئة',
      'reviewBookmarks': 'المحفوظة',
      'reviewEmptyMissed': 'لا توجد أسئلة خاطئة. عمل ممتاز.',
      'reviewEmptyBookmarks':
          'لا توجد أسئلة محفوظة بعد. اضغط على أيقونة الحفظ في أي سؤال.',
      'reviewCleared': 'يُزال من الخاطئة بعد إجابتين صحيحتين متتاليتين',
      'searchHint': 'ابحث في الأسئلة والمواضيع والقواعد...',
      'searchEmpty': 'لا نتائج. جرّب كلمة أخرى.',
      'glossary': 'قاموس المصطلحات',
      'glossaryHint': 'ابحث في مصطلحات الاختبار...',
      'statsTitle': 'إحصاءاتك',
      'statsAnswered': 'المُجاب عنها',
      'statsAccuracy': 'الدقة',
      'statsByCategory': 'الدقة حسب القسم',
      'statsExams': 'سجل الاختبارات',
      'statsNoExams': 'لم تؤدِّ أي اختبار بعد.',
      'statsPassed': 'نجاح',
      'statsFailed': 'رسوب',
      'statsBestCategory': 'أقوى موضوع',
      'statsWorstCategory': 'يحتاج إلى جهد',
      'settingsTitle': 'الإعدادات',
      'settingsTheme': 'المظهر',
      'themeSystem': 'النظام',
      'themeLight': 'فاتح',
      'themeDark': 'داكن',
      'settingsDailyGoal': 'الهدف اليومي',
      'settingsDailyGoalSub': 'هدف يومي: {n}',
      'settingsReset': 'مسح كل التقدم',
      'settingsResetConfirm':
          'سيحذف هذا كل الإجابات والسلسلة ونتائج الاختبارات. هل أنت متأكد؟',
      'settingsResetYes': 'امسح كل شيء',
      'cancel': 'إلغاء',
      'settingsShare': 'شارك التطبيق',
      'settingsRate': 'قيّم التطبيق',
      'settingsAbout': 'حول التطبيق وإخلاء المسؤولية',
      'settingsPrivacy': 'الخصوصية',
      'settingsPrivacyBody': 'تُحفظ الأسئلة والإجابات والتقدم على هاتفك ولا تُرفع. لا حاجة إلى حساب. يعرض التطبيق إعلانات عبر Google AdMob، وقد يستخدم معرّفات الجهاز وإعلانات مخصصة إذا سمحت بذلك. في بعض المناطق يمكنك تغيير خيارات الإعلانات عند الطلب. تتولى المشتريات متجر التطبيقات وRevenueCat، ولا نطّلع على بيانات الدفع.',
      'developedBy': 'تطوير RoidNet',
      'contactSubtitle': 'اطلب تطبيق جوال مخصصاً لنشاطك',
      'contactEmail': 'البريد الإلكتروني',
      'contactWhatsapp': 'واتساب',
      'website': 'الموقع',
      'version': 'الإصدار {v}',
      'disclaimerTitle': 'حول التطبيق وإخلاء المسؤولية',
      'disclaimerBody': 'يحتوي Series ٧, ٦٣ & SIE Prep على أسئلة تدريبية كتبتها RoidNet. وهي ليست أسئلة الاختبار الرسمية ولم تُنسخ من FINRA أو NASAA أو أي جهة اختبارات. وهي مبنية على القواعد العامة وعلى مخططات المحتوى المنشورة من FINRA وNASAA.\n\nتتغير القواعد والحدود وصيغ الاختبارات. تأكد دائماً من التفاصيل في مخططات المحتوى الحالية من FINRA وNASAA ونصوص القواعد قبل الاعتماد عليها. نتائجك في التدريب لا تتنبأ بنتيجتك في الاختبار الحقيقي.\n\nلا يقدم هذا التطبيق نصائح استثمارية أو قانونية أو ضريبية.\n\nSeries ٧, ٦٣ & SIE Prep تطبيق مستقل، وليس تابعاً لـ FINRA أو NASAA أو SEC أو أي جهة اختبارات ولا معتمداً منها. SIE وSeries ٧ وSeries ٦٣ أسماء اختبارات تديرها FINRA.',
      'disclaimerAccept': 'فهمت',
      'ok': 'حسناً',
      'done': 'تم',
      'seeAll': 'عرض الكل',
      'emptyCategoryBody': 'يجري كتابة أسئلة هذا الموضوع وستصل في تحديث قادم.',
      'close': 'إغلاق',
      'back': 'رجوع',
      'continue': 'متابعة',
      'retry': 'إعادة المحاولة',
      'welcomeTitle': 'استعد لاختبارات SIE وSeries ٧ وSeries ٦٣',
      'welcomeSub': 'تدريب يتبع تقدمك، مع شرح لكل إجابة ومصدرها.',
      'welcomeB1': 'أسئلة أصلية مع شرح كامل لكل إجابة',
      'welcomeB2':
          'اختبارات تجريبية بوقت محدد بعدد الأسئلة ودرجة النجاح الحقيقيين',
      'welcomeB3': 'اطلع على دقتك ومواضيع ضعفك',
      'dateTitle': 'متى اختبارك؟',
      'dateSub': 'نستخدم ذلك لضبط وتيرة دراستك.',
      'date_soon': 'خلال أسبوعين',
      'date_month': 'خلال شهر',
      'date_later': 'بعد شهر إلى ٣ أشهر',
      'date_none': 'لا موعد بعد',
      'goalTitle': 'اختر هدفاً يومياً',
      'goalSub': 'عادة يومية صغيرة أفضل من مذاكرة اللحظة الأخيرة.',
      'goalPlan': '{n} يوميًا تغطي كل الأسئلة وعددها {total} في نحو {days}.',
      'paywallTitle': 'افتح كل شيء لاختبارك',
      'paywallLimitTitle': 'استخدمت اختبار اليوم التجريبي المجاني',
      'paywallResultTitle': 'هل أنت جاهز للاختبار التجريبي التالي؟',
      'paywallSub': 'المجاني يشمل التدريب الأساسي واختباراً تجريبياً واحداً يومياً. وPro يزيل الحدود.',
      'paywallB1': 'اختبارات تجريبية كاملة بلا حد',
      'pwColFree': 'مجاني',
      'pwColPro': 'Pro',
      'pwRowQ': 'أسئلة التدريب',
      'pwQFree': '{n} في اليوم',
      'pwQPro': 'غير محدود',
      'pwRowMock': 'الاختبارات التجريبية',
      'pwMFree': '١ في اليوم',
      'pwMPro': 'غير محدود',
      'pwRowDrill': 'تدريبات نقاط الضعف',
      'pwDFree': 'مقفل',
      'pwDPro': 'مفتوح',
      'pwRowAds': 'الإعلانات',
      'pwAFree': 'تظهر',
      'pwAPro': 'تُزال بالكامل',
      'paywallPracticeLimitTitle': 'استخدمت أسئلة التدريب المجانية لهذا اليوم',
      'paywallB2': 'تدريب على نقاط الضعف من أخطائك',
      'paywallB3': 'يدعم استمرار التطوير',
      'paywallB4': 'كل شيء يعمل دون اتصال',
      'plansUnavailable': 'تعذّر تحميل الخطط. تحقق من اتصالك وحاول مرة أخرى.',
      'perWeek': '{price} أسبوعياً',
      'perMonth': '{price} شهرياً',
      'plan_pro_weekly': 'أسبوعي',
      'plan_pro_monthly': 'شهري',
      'plan_pro_yearly': 'سنوي',
      'plan_pro_lifetime': 'مدى الحياة',
      'planLifetimeNote': 'دفعة واحدة، وهو لك للأبد',
      'planMonthlyNote': 'يتجدد كل شهر حتى تلغيه',
      'planWeeklyNote': 'يتجدد كل أسبوع حتى تلغيه',
      'planRecommended': 'موصى به',
      'ctaContinue': 'متابعة',
      'purchaseFailed': 'لم تكتمل عملية الشراء. لم يُخصم منك شيء.',
      'restorePurchases': 'استعادة المشتريات',
      'termsOfUse': 'شروط الاستخدام',
      'privacyPolicy': 'سياسة الخصوصية',
      'restoreOk': 'تمت استعادة المشتريات',
      'restoreNone': 'لا توجد مشتريات لاستعادتها',
      'legalSub': 'الخطط الأسبوعية والشهرية والسنوية اشتراكات. تتجدد تلقائياً بالسعر المعروض ولنفس المدة حتى تلغيهما. يُخصم المبلغ من حسابك في المتجر عند التأكيد ثم عند كل تجديد. إذا عرض المتجر سعراً تمهيدياً أو فترة مجانية فستظهر شروطه وتاريخ أول خصم كامل قبل أن تؤكد. يمكنك الإدارة أو الإلغاء في أي وقت من إعدادات حسابك في المتجر، وحذف التطبيق لا يلغي الاشتراك.',
      'legalOneOff': 'دفعة واحدة تُخصم من حسابك في المتجر. لا تتجدد.',
      'welcomeOffer': 'عرض ترحيبي لمرة واحدة',
      'proUpgrade': 'الترقية إلى Pro',
      'proActive': 'Pro مفعّل',
      'examSuffix': 'اختبار',
      'suffixNew': 'جديدة',
      'suffixMissed': 'خاطئة',
    },
  };
}

extension Tr on BuildContext {
  /// Pass mark text, marked when the figure is not from an official source.
  String passLabel(int pct, bool official) =>
      official ? '$pct%' : tr('passCommon', {'pct': '$pct'});

  String tr(String key, [Map<String, String> args = const {}]) =>
      Strings.of(this).t(key, args);
}
