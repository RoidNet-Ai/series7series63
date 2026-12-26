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

/// Frames this run wrote. Printed at the end, so a run that drew one language
/// or stopped halfway cannot read as a complete set.
var _frames = 0;

/// The number of frames a complete run writes. The workflow reads this from the
/// run's own output, so the count lives in one place and cannot drift from it.
const _expectedFrames = 9;

/// What a choice looks like once the app has rendered it. A Latin run inside
/// an RTL paragraph is wrapped in U+2066...U+2069 by isolateRun, so the
/// rendered string is not the bank string and find.text cannot match it.
/// Strip the isolates and compare the words.
String _stripIsolates(String s) =>
    s.replaceAll(RegExp('[\u2066-\u2069\u200e\u200f]'), '');

Finder _choice(String text) => find.byWidgetPredicate(
      (w) => w is Text && _stripIsolates(w.data ?? '') == text,
      description: 'choice "$text"',
    );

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
  await _settle(tester);
}

/// A store frame is taken from a settled app.
///
/// The bank loads over real async IO and one provider reads every category
/// asset, so a fixed delay can settle the screen while a provider is still in
/// flight: that is how a frame ended up showing "25 of 0 questions answered"
/// beside a 0% ring. Wait until the text has stopped changing, and fail the
/// run if that never happens rather than photograph a loading state.
///
/// Text, not spinners: the ad card keeps one forever in a test with no ad to
/// fill it, and that spinner says nothing about the app's own state.
Future<void> _settle(WidgetTester tester, {int rounds = 60}) async {
  var previous = '';
  var stable = 0;
  for (var i = 0; i < rounds; i++) {
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();
    final now = _textTree(tester);
    if (now == previous) {
      if (++stable >= 2) return;
    } else {
      stable = 0;
    }
    previous = now;
  }
  fail('screen did not settle after ${rounds * 200}ms: a frame taken now '
      'would photograph a loading state');
}

String _textTree(WidgetTester tester) => tester
    .widgetList<Text>(find.byType(Text))
    .map((t) => t.data ?? '')
    .join('\u0001');

Future<void> _snap(
  WidgetTester tester,
  Widget child,
  SharedPreferences prefs,
  String name, {
  Brightness brightness = Brightness.light,
}) async {
  await _pumpScreen(tester, child, prefs, brightness: brightness);
  await _write(tester, name);
}

Future<void> _write(WidgetTester tester, String name) async {
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('$_dir/$name.png'),
  );
  _frames++;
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
    await tester.tap(_choice(q.choices[wrong]));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    await _write(tester, '02_quiz_answered');

    // There is no 03_explanation, and there cannot be one.
    //
    // This block used to drag the body by 560 px and write a second frame called
    // '03_explanation'. The drag moved the page by 0 px - the answered question,
    // its explanation card and the source chip all fit the viewport - so the
    // frame it wrote was byte-identical to 02_quiz_answered, and the store set
    // shipped one screen twice under two captions. The explanation the caption
    // promises is already in 02: the card reads "Incorrect", "Explanation" and
    // the source line. A second frame of the same picture was never going to
    // show more, so the frame is gone rather than duplicated.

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
    await tester.tap(_choice(calc.first.choices[calc.first.answerIndex]));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    await _write(tester, '06_series7_options');

    await _snap(tester, const ExamPage(), prefs, '04_exam');
    await _snap(tester, const StatsPage(), prefs, '05_stats');
    await _snap(tester, const PracticePage(), prefs, '07_practice');
    // Dark quiz question (settings page overflows in golden layout).
    await _pumpScreen(tester, QuizPage(key: UniqueKey(), config: quiz), prefs,
        brightness: Brightness.dark);
    await _write(tester, '08_dark_quiz');

    // Search with a real query so results lead the frame.
    await _pumpScreen(tester, const SearchPage(), prefs);
    await tester.enterText(find.byType(TextField), 'straddle');
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 1)));
    await tester.pumpAndSettle();
    await _write(tester, '09_search');

    await _snap(tester, const HomePage(), prefs, '10_home_dark',
        brightness: Brightness.dark);

    // What this run produced, in the run's own output: the language it drew
    // and how many frames it wrote. A default in a harness is a language
    // nobody asked for, and "produced frames" is true of a partial set.
    // ignore: avoid_print
    print('store shots: lang=$_lang frames=$_frames expected=$_expectedFrames dir=$_dir');
    // Nine, not ten: 03_explanation is gone. It was a second copy of the
    // answered-question frame - the drag that was supposed to scroll the
    // explanation into view moved the page by 0 px, because the answered
    // question, the explanation card and the source chip all fit the viewport.
    // The explanation the caption promises is in 02.
    expect(_frames, _expectedFrames,
        reason: 'a run that wrote fewer frames is a partial set');
    },
  );
}
