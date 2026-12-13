// App Review screen-recording walk (Guideline 2.1 information request).
// Driven on the iOS simulator by .github/workflows/review-video.yml, which
// records the screen with `xcrun simctl io recordVideo` while this runs.
//
// The walk is paced like a person: reading holds of a few seconds and slow
// timed drags. Order: home/banks -> a free question answered with its
// explanation -> the locked/Pro boundary on Practice -> the daily free mock
// limit leading to the paywall (and the one-time welcome offer on close) ->
// Settings with the language picker.
//
// State seeded below is a returning free user: onboarding and the disclaimer
// already done, first/result paywalls already seen, welcome offer not yet
// seen, and today's one free mock exam already used (so starting another
// mock shows the limit and the paywall, exactly as a free user sees it).
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:series7series63/main.dart' as app;

Future<void> hold(WidgetTester t, int ms) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

bool hasText(String s) => find.text(s).evaluate().isNotEmpty;
bool hasContaining(String s) => find.textContaining(s).evaluate().isNotEmpty;

Future<bool> waitFor(WidgetTester t, bool Function() cond, String label,
    {int seconds = 25}) async {
  for (var i = 0; i < seconds * 4; i++) {
    if (cond()) {
      debugPrint('STEP visible: $label');
      return true;
    }
    await hold(t, 700);
  }
  debugPrint('STEP TIMEOUT waiting for: $label');
  return false;
}

Future<void> tapText(WidgetTester t, String s, {int settleMs = 1200}) async {
  final f = find.text(s);
  if (f.evaluate().isEmpty) {
    debugPrint('STEP tap-missing: $s');
    return;
  }
  await t.tap(f.first, warnIfMissed: false);
  debugPrint('STEP tap: $s');
  await hold(t, settleMs);
}


/// Scroll (slowly) until [s] is inside the viewport, then tap it. A plain
/// tap on a below-the-fold finder silently misses, which is how the first
/// recording never opened the quiz.
Future<bool> tapVisibleText(WidgetTester t, String s,
    {int settleMs = 1400}) async {
  final size = t.view.physicalSize / t.view.devicePixelRatio;
  for (var i = 0; i < 8; i++) {
    final f = find.text(s);
    if (f.evaluate().isNotEmpty) {
      try {
        final c = t.getCenter(f.first);
        if (c.dy > 130 && c.dy < size.height - 190) {
          // Let scroll momentum die first: a tap during momentum is
          // absorbed to stop the list and never reaches the button.
          await hold(t, 1300);
          await t.tap(f.first, warnIfMissed: false);
          debugPrint('STEP tap-visible: $s at dy=${c.dy.round()}');
          await hold(t, settleMs);
          return true;
        }
      } catch (_) {}
    }
    await scrollUp(t, dy: -280, ms: 700);
    await hold(t, 700);
  }
  debugPrint('STEP tap-visible FAILED: $s');
  return false;
}

/// Slow human scroll: a timed drag from mid-screen.
Future<void> scrollUp(WidgetTester t, {double dy = -380, int ms = 850}) async {
  final size = t.view.physicalSize / t.view.devicePixelRatio;
  await t.timedDragFrom(
      Offset(size.width / 2, size.height * 0.66), Offset(0, dy),
      Duration(milliseconds: ms));
  await hold(t, 700);
}

Future<void> scrollDown(WidgetTester t, {double dy = 380, int ms = 850}) =>
    scrollUp(t, dy: dy, ms: ms);

void logPlans(String where) {
  final plans = <String>[];
  for (final p in ['Weekly', 'Monthly', 'Yearly', 'Lifetime']) {
    if (hasText(p)) plans.add(p);
  }
  final prices = find
      .byType(Text)
      .evaluate()
      .map((e) => ((e.widget as Text).data ?? '').trim())
      .where((s) => s.contains('\$') || s.contains('USD'))
      .toSet()
      .join(' | ');
  debugPrint('PAYWALL $where plans=[${plans.join(',')}] prices=[$prices] '
      'unavailable=${hasContaining('Plans could not be loaded')} '
      'welcome=${hasText('One-time welcome offer')}');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('app review video walk', (t) async {
    final savedErrorBuilder = ErrorWidget.builder;
    addTearDown(() => ErrorWidget.builder = savedErrorBuilder);

    final now = DateTime.now();
    final today =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final sp = await SharedPreferences.getInstance();
    await sp.setInt('open_count', 5);
    await sp.setString(
        'progress_v1',
        jsonEncode({
          'attempts': <String, int>{},
          'correct': <String, int>{},
          'missedStreak': <String, int>{},
          'bookmarks': <String>[],
          'exams': [
            {
              'categoryId': 'sie',
              'correct': 50,
              'total': 75,
              'passed': false,
              'secondsUsed': 5400,
              'dateIso': '${today}T09:00:00',
            }
          ],
          'daily': <String, int>{},
          'practiceDaily': <String, int>{},
          'themeCode': 'light',
          'localeCode': 'en',
          'dailyGoal': 20,
          'onboarded': true,
          'track': 'sie',
          'disclaimerAccepted': true,
          'lastCategory': 'sie_markets',
          'testWindow': 'month',
          'firstPaywallShown': true,
          'resultPaywallShown': true,
          'welcomeShown': false,
        }));

    await Future.any(
        [app.main(), Future<void>.delayed(const Duration(seconds: 45))]);

    // 1) Home: readiness hero, quick actions, category banks.
    await waitFor(t, () => hasText('Ready for your exam?'), 'home');
    debugPrint('HOME_EPOCH_MS=${DateTime.now().millisecondsSinceEpoch}');
    await hold(t, 2856);
    await scrollUp(t, dy: -420);
    await hold(t, 2176);
    await scrollUp(t, dy: -420);
    await hold(t, 1904);

    // Practice banks: free summary line and per-bank free/Pro lock rows.
    await tapText(t, 'Practice', settleMs: 1600);
    await waitFor(t, () => hasContaining('Free '), 'practice free line');
    await hold(t, 2584);
    await scrollUp(t, dy: -400);
    await hold(t, 2448);
    await scrollUp(t, dy: -340);
    await hold(t, 1768);
    await scrollDown(t, dy: 520);
    await hold(t, 816);
    await scrollDown(t, dy: 520);
    await hold(t, 1088);

    // 2) Open a free bank and answer one question, then read the explanation.
    await tapVisibleText(t, 'Capital Markets', settleMs: 1600);
    await hold(t, 816);
    await tapVisibleText(t, 'All questions', settleMs: 2200);
    var quizOpen = await waitFor(
        t, () => hasContaining('Question 1 of'), 'quiz question',
        seconds: 8);
    if (!quizOpen) {
      // One retry, then the Home Continue entry, which opens the same
      // free practice session.
      debugPrint('STEP quiz retry via All questions');
      await tapVisibleText(t, 'All questions', settleMs: 2200);
      quizOpen = await waitFor(
          t, () => hasContaining('Question 1 of'), 'quiz question retry',
          seconds: 8);
    }
    if (!quizOpen) {
      debugPrint('STEP quiz fallback via Home Continue');
      await tapText(t, 'Home', settleMs: 1600);
      await scrollDown(t, dy: 600);
      await hold(t, 900);
      await scrollDown(t, dy: 600);
      await hold(t, 900);
      await tapVisibleText(t, 'Continue', settleMs: 2200);
      quizOpen = await waitFor(
          t, () => hasContaining('Question 1 of'), 'quiz question fallback',
          seconds: 10);
    }
    if (!quizOpen) {
      throw StateError('quiz did not open; refusing to record a bad walk');
    }
    await hold(t, 3536);

    // Tap the second answer choice (choice tiles are the wide InkWells in
    // the body, above the Check button).
    final size = t.view.physicalSize / t.view.devicePixelRatio;
    final centers = <Offset>[];
    for (final e in find.byType(InkWell).evaluate()) {
      try {
        final c = t.getCenter(find.byElementPredicate((x) => x == e));
        if (c.dy > 150 && c.dy < size.height - 170) centers.add(c);
      } catch (_) {}
    }
    centers.sort((a, b) => a.dy.compareTo(b.dy));
    debugPrint('STEP choice tiles found: ${centers.length}');
    if (centers.length >= 2) {
      await t.tapAt(centers[1]);
      debugPrint('STEP tap: answer choice B');
    } else if (centers.isNotEmpty) {
      await t.tapAt(centers.first);
      debugPrint('STEP tap: answer choice A (fallback)');
    }
    await hold(t, 1428);
    await tapText(t, 'Check', settleMs: 1800);
    final explained = await waitFor(
        t, () => hasText('Explanation'), 'explanation',
        seconds: 10);
    if (!explained) {
      throw StateError('explanation did not appear after Check');
    }
    await hold(t, 2176);
    await scrollUp(t, dy: -360);
    await hold(t, 3536);
    await scrollUp(t, dy: -300);
    await hold(t, 2176);

    // Leave the session (quit confirmation), back to the banks.
    var backTapped = false;
    for (final icon in [Icons.arrow_back, Icons.arrow_back_ios_new]) {
      final f = find.byIcon(icon);
      if (f.evaluate().isNotEmpty) {
        await t.tap(f.first, warnIfMissed: false);
        backTapped = true;
        break;
      }
    }
    if (!backTapped) await t.tapAt(const Offset(28, 108));
    debugPrint('STEP tap: back from quiz');
    await hold(t, 1360);
    if (hasText('End session')) {
      await hold(t, 1088);
      await tapText(t, 'End session', settleMs: 2000);
    }

    // 3) Locked/limit boundary: today's free mock is used, so starting
    // another full mock shows the limit and opens the paywall.
    await hold(t, 1224);
    await tapText(t, 'Exam', settleMs: 1800);
    await waitFor(t, () => hasText('Exam simulator'), 'exam tab');
    await hold(t, 2448);
    await tapText(t, 'Full mock exam', settleMs: 2600);

    // 4) Paywall: give RevenueCat/StoreKit time to load the plans.
    await waitFor(
        t,
        () =>
            hasContaining('free mock exam') ||
            hasText('Unlock everything for your exam'),
        'paywall',
        seconds: 20);
    await hold(t, 4420);
    logPlans('main');
    await scrollUp(t, dy: -420);
    await hold(t, 2856);
    logPlans('main-scrolled');
    await scrollDown(t, dy: 520);
    await hold(t, 2040);
    if (hasText('Monthly')) {
      await tapText(t, 'Monthly', settleMs: 2000);
    }
    // Close: first close shows the one-time welcome offer when it loaded.
    final close1 = find.byIcon(Icons.close);
    if (close1.evaluate().isNotEmpty) {
      await t.tap(close1.first, warnIfMissed: false);
      debugPrint('STEP tap: close paywall');
    }
    await hold(t, 1768);
    final welcome = await waitFor(
        t, () => hasText('One-time welcome offer'), 'welcome offer',
        seconds: 6);
    if (welcome) {
      await hold(t, 3536);
      logPlans('welcome');
      await scrollUp(t, dy: -380);
      await hold(t, 2448);
      await scrollDown(t, dy: 460);
      await hold(t, 1496);
      final close2 = find.byIcon(Icons.close);
      if (close2.evaluate().isNotEmpty) {
        await t.tap(close2.first, warnIfMissed: false);
        debugPrint('STEP tap: close welcome offer');
      }
      await hold(t, 1496);
    }

    // 5) Settings and the language picker (English -> Arabic -> English).
    await tapText(t, 'Settings', settleMs: 1800);
    await waitFor(t, () => hasText('Language'), 'settings');
    await hold(t, 2856);
    await tapText(t, 'English', settleMs: 2200);
    await hold(t, 1224);
    if (hasText('العربية')) {
      await tapText(t, 'العربية', settleMs: 2600);
      await hold(t, 2448);
      // Back to English: the dropdown now shows العربية.
      await tapText(t, 'العربية', settleMs: 2200);
      await hold(t, 952);
      if (hasText('English')) {
        await tapText(t, 'English', settleMs: 2600);
      }
    }
    await hold(t, 1632);
    await scrollUp(t, dy: -420);
    await hold(t, 2584);
    debugPrint('STEP walk complete');
    await hold(t, 1632);
    debugPrint('END_EPOCH_MS=${DateTime.now().millisecondsSinceEpoch}');
  });
}
