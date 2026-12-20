// Screenshot generator. Run with:
//   flutter test test/screenshot_test.dart --update-goldens
// Goldens land in test/screenshots/*.png and are uploaded by CI.
// NOT part of the default test run (goldens are generated, not compared).

import 'dart:convert';
import 'dart:io';

import 'package:series7series63/features/exam/exam_page.dart';
import 'package:series7series63/features/home/home_page.dart';
import 'package:series7series63/features/quiz/quiz_page.dart';
import 'package:series7series63/features/quiz/session.dart';
import 'package:series7series63/features/stats/stats_page.dart';
import 'package:series7series63/features/practice/practice_page.dart';
import 'package:series7series63/features/search/search_page.dart';
import 'package:series7series63/core/data/question_repository.dart';
import 'package:series7series63/core/state/app_state.dart';
import 'package:series7series63/core/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _lang = String.fromEnvironment('SHOT_LANG', defaultValue: 'en');
final _dir = _lang == 'en' ? 'screenshots' : 'screenshots/$_lang';

Future<void> _loadFonts() async {
  final files = {
    'Roboto': 'test/fonts/Roboto-Regular.ttf',
    // Bundled with the Flutter SDK so icons render in goldens.
    'MaterialIcons':
        '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  };
  for (final e in files.entries) {
    final f = File(e.value);
    if (!f.existsSync()) continue;
    final loader = FontLoader(e.key)
      ..addFont(Future.value(f.readAsBytesSync().buffer.asByteData()));
    await loader.load();
  }
  // Arabic glyph fallback, registered under the same family.
  final ar = [
    File('test/fonts/NotoSansArabic.ttf'),
    File('/usr/share/fonts/truetype/noto/NotoSansArabic-Regular.ttf'),
  ].firstWhere((f) => f.existsSync(), orElse: () => File('test/fonts/NotoSansArabic.ttf'));
  if (ar.existsSync()) {
    final loader = FontLoader('NotoArabic')
      ..addFont(Future.value(ar.readAsBytesSync().buffer.asByteData()));
    await loader.load();
  }
}

Future<void> _pumpScreen(
  WidgetTester tester,
  Widget child,
  SharedPreferences prefs, {
  Brightness brightness = Brightness.light,
}) async {
  // Phone logical size (390x844 dp) at 3x so store-frame text reads
  // like a real phone, not a tablet.
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [prefsProvider.overrideWithValue(prefs)],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: Locale(_lang),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: () {
          final t = AppTheme.build(brightness);
          return t.copyWith(
              textTheme: t.textTheme.apply(fontFamilyFallback: ['NotoArabic']));
        }(),
        home: child,
      ),
    ),
  );
  // Question bank loads over real async IO; give it time before settling.
  await tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 6)));
  await tester.pumpAndSettle();
  await tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 4)));
  await tester.pumpAndSettle();
}

Future<void> _snap(
  WidgetTester tester,
  Widget child,
  SharedPreferences prefs,
  String name, {
  Brightness brightness = Brightness.light,
}) async {
  await _pumpScreen(tester, child, prefs, brightness: brightness);
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('$_dir/$name.png'),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'generate store screenshots',
    // Goldens are generated on demand, not compared in the default run.
    skip: Platform.environment['STORE_SHOTS'] == null,
    (tester) async {
    await _loadFonts();
    // Seed realistic progress so the home screenshot shows a live app.
    final today = DateTime.now().toIso8601String().substring(0, 10);
    // The exam in the history row was taken on a past date, so it carries one.
    // Seeding it as "today" made the frame move with the clock for no reason a
    // reader could see; a fixed past date is both true and repeatable.
    const examTaken = '2026-12-18';
    final demoAttempts = <String, int>{
      for (var i = 1; i <= 22; i++)
        'sie_markets-${i.toString().padLeft(3, '0')}': 1,
      's7_options-001': 1, 's7_options-002': 1, 's7_options-003': 1,
    };
    final demoCorrect = <String, int>{
      for (var i = 1; i <= 18; i++)
        'sie_markets-${i.toString().padLeft(3, '0')}': 1,
      's7_options-001': 1,
    };
    SharedPreferences.setMockInitialValues({
      'progress_v1': jsonEncode({
        'attempts': demoAttempts,
        'correct': demoCorrect,
        'missedStreak': {'sie_markets-020': 0, 'sie_markets-021': 0},
        'bookmarks': <String>[],
        'exams': <dynamic>[
          {
            'categoryId': 'mixed',
            'correct': 42,
            'total': 50,
            'passed': true,
            'secondsUsed': 1500,
            'dateIso': examTaken,
          },
        ],
        'daily': {today: 14},
        'themeCode': 'system',
        'dailyGoal': 20,
        'localeCode': _lang,
        'onboarded': true,
        'track': 'sie',
        'disclaimerAccepted': true,
        'lastCategory': 'sie_markets',
      }),
    });
    final prefs = await SharedPreferences.getInstance();

    await _snap(tester, const HomePage(), prefs, '01_home');

    final repo = QuestionRepository(debugShuffleSeed: 42);
    final cats = await repo.categories();
    // The name the app itself shows, so a capture in another language cannot
    // end up with an English quiz header.
    String catTitle(String id) =>
        cats.firstWhere((c) => c.id == id, orElse: () => cats.first).title;
    final general = await repo.questionsFor('sie_products');
    final qs = general.take(5).toList();
    final quiz = QuizConfig(
      title: catTitle('sie_products'),
      questions: qs,
      mode: QuizMode.practice,
      categoryId: 'sie_products',
    );

    // Answered state: pick a wrong choice, check, green/red + explanation.
    await _pumpScreen(tester, QuizPage(config: quiz), prefs);
    final q = qs.first;
    final wrong = (q.answerIndex + 1) % q.choices.length;
    await tester.tap(find.text(q.choices[wrong]));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$_dir/02_quiz_answered.png'),
    );

    // Scroll the body so the explanation card and source chip lead the frame.
    await tester.drag(find.byType(ListView).first, const Offset(0, -560));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$_dir/03_explanation.png'),
    );

    // Series 7 calculation question, answered correctly.
    final opts = await repo.questionsFor('s7_options');
    final calc = opts.where((x) => x.question.contains('straddle')).take(3).toList();
    final calcQuiz = QuizConfig(
      title: catTitle('s7_options'),
      questions: calc,
      mode: QuizMode.practice,
      categoryId: 's7_options',
    );
    await _pumpScreen(tester, QuizPage(key: UniqueKey(), config: calcQuiz), prefs);
    await tester.tap(find.text(calc.first.choices[calc.first.answerIndex]));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$_dir/06_series7_options.png'),
    );

    await _snap(tester, const ExamPage(), prefs, '04_exam');
    await _snap(tester, const StatsPage(), prefs, '05_stats');
    await _snap(tester, const PracticePage(), prefs, '07_practice');
    // Dark quiz question (settings page overflows in golden layout).
    await _pumpScreen(tester, QuizPage(key: UniqueKey(), config: quiz), prefs,
        brightness: Brightness.dark);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$_dir/08_dark_quiz.png'),
    );

    // Search with a real query so results lead the frame.
    await _pumpScreen(tester, const SearchPage(), prefs);
    await tester.enterText(find.byType(TextField), 'straddle');
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 1)));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('$_dir/09_search.png'),
    );

    await _snap(tester, const HomePage(), prefs, '10_home_dark',
        brightness: Brightness.dark);
    },
  );
}
