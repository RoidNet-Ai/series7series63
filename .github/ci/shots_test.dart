import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
// The app builds its widgets from package:material_ui, a re-hosted copy of the
// material library with its own Scaffold, InkWell, NavigationBar and the rest. A
// walker importing flutter/material.dart gets classes the app never builds, so
// every byType below finds nothing and falls back to pixels: that is how the
// Arabic tab walk came to treat the leftmost target as home in every repo.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:series7series63/main.dart' as app;

Future<void> pumpFor(WidgetTester t, int ms) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

const _go = [
  'next', 'continue', 'start', 'get started', 'begin', 'done', "let's go", 'ok', 'got it', 'accept',
  'ileri', 'i\u0307leri', 'devam', 'ba\u015fla', 'basla', 'bitti', 'tamam', 'kabul',
  '\u0627\u0644\u062a\u0627\u0644\u064a', '\u0645\u062a\u0627\u0628\u0639\u0629', '\u0627\u0628\u062f\u0623', '\u062a\u0645', '\u0645\u0648\u0627\u0641\u0642',
];


// The shell's own tab bar, found by widget type: a card chevron sitting in the
// same bottom strip is never mistaken for a tab. Falls back to the pixel
// heuristic when an app builds its bar some other way.
// Destination order in the widget tree is the logical order: index 0 is home
// in every locale. This used to sort the centres by dx and call the leftmost
// tab home. In an RTL shell the leftmost destination is the LAST one, usually
// settings, so the reset tap and the home scroll photographed settings and
// called it home.
List<Offset> navTargets(WidgetTester t) {
  final res = <Offset>[];
  for (final bar in find.byType(NavigationBar).evaluate()) {
    for (final e in find.descendant(of: find.byElementPredicate((x) => x == bar), matching: find.byType(NavigationDestination)).evaluate()) {
      try { res.add(t.getCenter(find.byElementPredicate((x) => x == e))); } catch (_) {}
    }
  }
  // No geometry fallback and no re-sorting: the element order is the app's own
  // destination order, which is logical order and is already correct in Arabic.
  // A bar that cannot be read here returns empty, and requireNavTargets() is
  // what fails loudly at the point of use.
  return res;
}

// The tab bar, or a loud stop. A finder that cannot resolve is a broken harness,
// not a screen without tabs, and it must never fall back to geometry: the pixel
// fallback is what let the leftmost target be read as home in Arabic.
List<Offset> requireNavTargets(WidgetTester t, String where) {
  final found = navTargets(t);
  if (found.length >= 2) return found;
  final texts = find
      .byType(Text)
      .evaluate()
      .map((e) => ((e.widget as Text).data ?? '').trim())
      .where((s) => s.isNotEmpty)
      .take(10)
      .join(' | ');
  throw StateError('$where: the tab bar did not resolve - ${found.length} targets '
      'from ${find.byType(NavigationBar).evaluate().length} NavigationBar widgets; '
      'texts on screen: $texts');
}



Offset? goButton(WidgetTester t) {
  Offset? best;
  for (final e in find.byType(Text).evaluate()) {
    final w = e.widget as Text;
    final s = (w.data ?? w.textSpan?.toPlainText() ?? '').trim().toLowerCase();
    if (s.isEmpty) continue;
    if (!(_go.contains(s) || _go.any((k) => k.length > 3 && s.startsWith(k)) || s.startsWith('start ') || s.startsWith('ba\u015fla') || s.startsWith('\u0627\u0628\u062f\u0623'))) continue;
    try {
      final c = t.getCenter(find.byElementPredicate((x) => x == e));
      if (best == null || c.dy > best.dy) best = c;
    } catch (_) {}
  }
  if (best != null) return best;
  final size = t.view.physicalSize / t.view.devicePixelRatio;
  for (final e in find.byType(Text).evaluate()) {
    final w = e.widget as Text;
    final s = (w.data ?? '').trim().toLowerCase();
    if (s.isEmpty || s == 'back' || s == 'skip' || s == 'geri' || s.startsWith('skip')) continue;
    try {
      final c = t.getCenter(find.byElementPredicate((x) => x == e));
      if (c.dy > size.height * 0.85 && c.dy < size.height - 4 && (best == null || c.dx > best.dx)) best = c;
    } catch (_) {}
  }
  return best;
}

Offset? closeIcon(WidgetTester t) {
  final size = t.view.physicalSize / t.view.devicePixelRatio;
  Offset? best;
  for (final e in find.byType(Icon).evaluate()) {
    final w = e.widget as Icon;
    if (w.icon != Icons.close && w.icon != Icons.cancel) continue;
    try {
      final c = t.getCenter(find.byElementPredicate((x) => x == e));
      if (c.dy < size.height * 0.25 && (best == null || c.dy < best.dy)) best = c;
    } catch (_) {}
  }
  return best;
}

String pageSig(WidgetTester t) {
  final parts = <String>[];
  for (final e in find.byType(Text).evaluate().take(40)) {
    final w = e.widget as Text;
    final s = (w.data ?? w.textSpan?.toPlainText() ?? '').trim();
    if (s.isNotEmpty) parts.add(s);
  }
  return parts.join('|');
}


Offset? midRow(WidgetTester t) {
  final size = t.view.physicalSize / t.view.devicePixelRatio;
  Offset? best;
  var bestD = 1e9;
  for (final e in find.byType(Text).evaluate()) {
    final w = e.widget as Text;
    final s = (w.data ?? '').trim();
    if (s.length < 4) continue;
    try {
      final c = t.getCenter(find.byElementPredicate((x) => x == e));
      if (c.dy < size.height * 0.22 || c.dy > size.height * 0.85) continue;
      final d = (c.dy - size.height * 0.5).abs();
      if (d < bestD) {
        bestD = d;
        best = c;
      }
    } catch (_) {}
  }
  return best;
}


const _cta = [
  'mock exam', 'exam simulator', 'full exam', 'practice test', 'deneme s\u0131nav\u0131',
  'quick', 'flashcards', 'quiz', 'study plan', '\u00e7al\u0131\u015fma plan\u0131',
];

Offset? ctaButton(WidgetTester t) {
  final size = t.view.physicalSize / t.view.devicePixelRatio;
  Offset? best;
  for (final e in find.byType(Text).evaluate()) {
    final w = e.widget as Text;
    final s = (w.data ?? '').trim().toLowerCase();
    if (s.isEmpty) continue;
    if (!_cta.any((k) => s.contains(k))) continue;
    try {
      final c = t.getCenter(find.byElementPredicate((x) => x == e));
      if (c.dy < size.height * 0.15 || c.dy > size.height * 0.9) continue;
      if (best == null || c.dy < best.dy) best = c;
    } catch (_) {}
  }
  return best;
}

// Where the navigation stack stands: how many routes are stacked, and which one is
// on top. Both, because neither alone is arrival. Depth alone misses a replace, which
// keeps the depth and swaps the screen. canPop alone is wrong at depth two: standing
// on a pushed screen, every push is canPop-true before and after the tap, so a correct
// tap read as no navigation and the screen behind it became unphotographable.
class StackTop {
  const StackTop(this.depth, this.top);
  final int depth;
  final String top;
  @override
  String toString() => 'depth $depth, top $top';
}

// The pages-based navigator's stack, or null when this navigator does not use the
// pages API. Null is not "no navigation": it means this walker cannot judge arrival
// here, and the caller records a named gap instead of guessing from a boolean that
// means something else.
// A stack top, from whichever navigator this app uses.
//
// The pages API is the clean read where it exists, but it is empty on a Navigator
// 1.0 app even while routes are pushed, and null here means "unmeasured", which the
// tap steps record as a gap. That is how one capture lost cta and detail with the
// taps having worked: the walker could not see the stack, so it blamed the app.
//
// When pages is empty the stack is read from the routes themselves. A route is on
// the stack while it is active, and the one on top is the current one, so counting
// the active routes is the depth and naming the current route is the top.
/// Which screen the frame just taken is on: the current route, and the first
/// real title drawn near the top of it.
String screenMarker(WidgetTester t) {
  final top = stackTop(t)?.top ?? '';
  final route = top.replaceFirst(RegExp(r'#[^#]*$'), '');
  final size = t.view.physicalSize / t.view.devicePixelRatio;
  final cutoff = size.height * 0.22;
  final looksNumeric = RegExp(r'^[0-9:.,/ %+-]+$');
  var title = '';
  var bestY = double.infinity;
  for (final e in find.byType(Text).evaluate().take(40)) {
    final w = e.widget as Text;
    final s = (w.data ?? w.textSpan?.toPlainText() ?? '').trim();
    if (s.length < 4 || looksNumeric.hasMatch(s)) continue;
    final ro = e.renderObject;
    if (ro is! RenderBox || !ro.hasSize) continue;
    final y = ro.localToGlobal(Offset.zero).dy;
    if (y > cutoff || y >= bestY) continue;
    bestY = y;
    title = s.length > 48 ? s.substring(0, 48) : s;
  }
  if (title.isEmpty) return route;
  return route.isEmpty ? title : '$route :: $title';
}

StackTop? stackTop(WidgetTester t) {
  final f = find.byType(Navigator);
  if (f.evaluate().isEmpty) return null;
  try {
    final pages = t.state<NavigatorState>(f.first).widget.pages;
    if (pages.isNotEmpty) {
      final last = pages.last;
      final name = last.name == null ? '' : ':${last.name}';
      final key = last.key == null ? '' : '#${last.key}';
      return StackTop(pages.length, '${last.runtimeType}$name$key');
    }
  } catch (_) {
    // A navigator that cannot be read here is not the end of it: the routes below
    // may still be visible.
  }
  try {
    final active = <Route<dynamic>>{};
    Route<dynamic>? current;
    for (final e in t.allElements) {
      // ModalRoute.of registers the element as a dependent of that route, and a
      // deactivated element is not a descendant of it any more: asking about one is
      // what made the canary throw a framework assertion during the next rebuild.
      if (!e.mounted) continue;
      Route<dynamic>? r;
      try {
        r = ModalRoute.of(e);
      } catch (_) {
        r = null;
      }
      if (r == null || !r.isActive) continue;
      active.add(r);
      if (r.isCurrent) current = r;
    }
    if (active.isEmpty || current == null) return null;
    // The route's own identity, not only its type and name: two pushes of the same
    // route type with no name are two different screens, and comparing type and name
    // alone reads the second one as no navigation at all - which is the defect this
    // fallback exists to fix, one level down.
    final name = current.settings.name == null ? '' : ':${current.settings.name}';
    return StackTop(active.length, '${current.runtimeType}$name#${current.hashCode}');
  } catch (_) {
    return null;
  }
}

// Which arrival fact fired, or null when neither did. Pure, so the test suite can
// hold the cases: a push at depth one, a push from depth two, a replace that keeps
// the depth, and a tap that changed nothing.
String? arrivalReason(StackTop? before, StackTop? after) {
  if (before == null || after == null) return null;
  if (after.depth > before.depth) return 'depth ${before.depth} -> ${after.depth}';
  if (after.top != before.top) return 'the top of the stack changed to ${after.top}';
  return null;
}

void _gap(String dirPath, String id, String why) {
  debugPrint('GAP $id: $why; no frame is named $id');
  File('$dirPath/manifest.txt')
      .writeAsStringSync('- $id#0 not-applicable:no-arrival\n', mode: FileMode.append);
}

/// Bring the home screen back to the top of its own content.
///
/// The scroll step leaves the home screen part-way down, and a pop back to the shell
/// does not reset a ScrollController: the offset survives the route. Anything the
/// walker looks for above the fold - a call-to-action card, a primary button - is
/// invisible from there, and a step that looked anyway would name a gap the app does
/// not have. The pre-state is enforced rather than assumed: shell first, then offset
/// zero, and the step throws if it cannot get there.
Future<void> homeToTop(WidgetTester t, Offset homeTab) async {
  for (var i = 0; i < 4; i++) {
    final nav = navTargets(t);
    if (nav.isEmpty) break;
    if (nav.length >= 2) {
      await t.binding.handlePopRoute();
      await pumpFor(t, 1000);
      continue;
    }
    break;
  }
  final nav = navTargets(t);
  if (nav.isEmpty) {
    throw StateError('the shell bar is not on screen, so the walk cannot return to the '
        'home screen at offset zero');
  }
  await t.tapAt(homeTab);
  await pumpFor(t, 1200);
  for (var i = 0; i < 5; i++) {
    final sc = find.byType(Scrollable);
    if (sc.evaluate().isEmpty) return;
    double px;
    try {
      px = t.state<ScrollableState>(sc.first).position.pixels;
    } catch (_) {
      return;
    }
    if (px <= 0.5) return;
    await t.drag(sc.first, const Offset(0, 600));
    await pumpFor(t, 900);
  }
  throw StateError('the home content would not return to offset zero, so any lookup '
      'from here would describe the walk position and not the app');
}

void main() {
  final b = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('store shots', (t) async {
    const dirPath = String.fromEnvironment('SHOT_DIR', defaultValue: '/tmp/shots/x');
    // The language comes from the app's own setting, not the simulator locale,
    // so an Arabic pass really renders the Arabic UI.
    const shotLang = String.fromEnvironment('SHOT_LANG', defaultValue: 'en');
    Directory(dirPath).createSync(recursive: true);
    // flutter_test checks that the test left ErrorWidget.builder alone, and the
    // app sets it in main(). Save it here and put it back when the test ends.
    final savedErrorBuilder = ErrorWidget.builder;
    addTearDown(() => ErrorWidget.builder = savedErrorBuilder);
    // A retried run writes into the same directory, so the rows are kept in memory
    // and the file is rewritten whole on every frame. Appending to a file that
    // already holds an earlier pass is how a manifest ends up naming every screen
    // twice while only half of them exist as files.
    final manifestLines = <String>[];
    // Which device kind this set was drawn on. The verifier matches a set to a
    // table row by this line, and without it the whole set is unmeasurable: a
    // complete capture that nothing can compare, which is what happened on the
    // first dispatch. The workflow declares the kind because it booted the
    // simulator and cannot be wrong about it, and there is deliberately no
    // default here - a run that forgot to say which device writes no line at
    // all, and the verifier keeps refusing that set rather than filing it under
    // a guess.
    const shotKind = String.fromEnvironment('SHOT_KIND');
    File('$dirPath/manifest.txt')
        .writeAsStringSync(shotKind.isEmpty ? '' : '# kind: $shotKind\n');
    var n = 0;
    // Frames already captured in this pass, by their bytes. Two shots that
    // produce the same image are the same screen however the widget tree got
    // there, so the second is dropped instead of being written under a new id.
    final capturedBytes = <List<int>>[];
    var shotCalls = 0;
    bool sameAsEarlier(List<int> bytes) {
      for (final prev in capturedBytes) {
        if (prev.length != bytes.length) continue;
        var same = true;
        for (var i = 0; i < bytes.length; i++) {
          if (prev[i] != bytes[i]) { same = false; break; }
        }
        if (same) return true;
      }
      return false;
    }

    Future<bool> shot(String label) async {
      // A screenshot taken too early can return the previous surface, so an
      // image that repeats an earlier frame is retried before it is dropped.
      for (var attempt = 0; attempt < 3; attempt++) {
        await b.convertFlutterSurfaceToImage();
        await t.pump();
        final bytes = await b.takeScreenshot('s${shotCalls++}');
        if (sameAsEarlier(bytes)) {
          debugPrint('SKIP $label: identical to an earlier frame (try ${attempt + 1})');
          await pumpFor(t, 800);
          continue;
        }
        capturedBytes.add(bytes);
        final p = '$dirPath/${(++n).toString().padLeft(2, '0')}.png';
        File(p).writeAsBytesSync(bytes);
        // The guard reads this: which screen each file is. The marker is the
        // screen the walker is standing on, read from the tree at the moment the
        // frame was taken.
        final mk = screenMarker(t);
        manifestLines.add('$p $label#$n${mk.isEmpty ? '' : ' marker=$mk'}');
        File('$dirPath/manifest.txt')
            .writeAsStringSync('${manifestLines.join('\n')}\n');
        debugPrint('SHOT $n $label');
        return true;
      }
      return false;
    }

    // Screens already photographed. A screen captured under one id is never
    // photographed again under another, so a tap that lands in a nested flow
    // cannot fill the set with the same screen under different names.
    // The screen's text signature is a hint, not the decision: a screen whose
    // texts repeat is still photographed, and the image comparison above drops
    // it only when the pixels really are the same. Deciding on the text alone
    // skipped real screens and missed repeats at the same time.
    final seen = <String>{};
    Future<bool> shotScreen(String label) async {
      if (!seen.add(pageSig(t))) {
        debugPrint('NOTE $label: same text signature as an earlier screen');
      }
      return shot(label);
    }
    final sp = await SharedPreferences.getInstance();
    // Fixture: a plausible used device, for screenshots only. Never runs in a real install.
    final _n = DateTime.now();
    String _d(int ago) {
      final x = _n.subtract(Duration(days: ago));
      return '${x.year.toString().padLeft(4, '0')}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')}';
    }
    await sp.setString('progress_v1', jsonEncode({
      'attempts': {'sie_markets-001': 2, 'sie_markets-002': 2, 'sie_markets-003': 2, 'sie_markets-004': 2, 'sie_markets-005': 2, 'sie_markets-006': 2, 'sie_markets-007': 2, 'sie_markets-008': 2, 'sie_markets-009': 2, 'sie_markets-010': 2, 'sie_markets-011': 2, 'sie_markets-012': 2, 'sie_markets-013': 1, 'sie_markets-014': 1, 'sie_markets-015': 1, 'sie_markets-016': 1, 'sie_markets-017': 1, 'sie_markets-018': 1, 'sie_markets-019': 1, 'sie_markets-020': 1, 'sie_markets-021': 1, 'sie_markets-022': 1, 'sie_products-001': 1, 'sie_products-002': 1, 'sie_products-003': 1, 'sie_products-004': 1, 'sie_products-005': 1, 'sie_products-006': 1, 'sie_products-007': 1, 'sie_products-008': 1, 'sie_products-009': 1, 'sie_products-010': 1, 'sie_products-011': 1, 'sie_products-012': 1, 'sie_products-013': 1, 'sie_products-014': 1, 'sie_products-015': 1, 'sie_products-016': 1, 'sie_products-017': 1, 'sie_products-018': 1, 'sie_products-019': 1, 'sie_products-020': 1, 'sie_products-021': 1, 'sie_products-022': 1, 'sie_products-023': 1, 'sie_products-024': 1, 'sie_products-025': 1, 'sie_products-026': 1, 'sie_products-027': 1, 'sie_products-028': 1, 'sie_products-029': 1, 'sie_products-030': 1, 'sie_products-031': 1, 'sie_products-032': 1, 'sie_products-033': 1, 'sie_products-034': 1, 'sie_products-035': 1, 'sie_products-036': 1, 'sie_products-037': 1, 'sie_products-038': 1, 'sie_products-039': 1, 'sie_products-040': 1, 'sie_trading-001': 1, 'sie_trading-002': 1, 'sie_trading-003': 1, 'sie_trading-004': 1, 'sie_trading-005': 1, 'sie_trading-006': 1, 'sie_trading-007': 1, 'sie_trading-008': 1, 'sie_trading-009': 1, 'sie_trading-010': 1, 'sie_trading-011': 1, 'sie_trading-012': 1, 'sie_trading-013': 1, 'sie_trading-014': 1, 'sie_trading-015': 1, 'sie_trading-016': 1, 'sie_trading-017': 1, 'sie_trading-018': 1, 'sie_trading-019': 1, 'sie_trading-020': 1, 'sie_trading-021': 1, 'sie_trading-022': 1, 'sie_trading-023': 1, 'sie_trading-024': 1, 'sie_trading-025': 1, 'sie_trading-026': 1, 'sie_trading-027': 1, 'sie_trading-028': 1, 'sie_trading-029': 1, 'sie_trading-030': 1, 'sie_regs-001': 1, 'sie_regs-002': 1, 'sie_regs-003': 1, 'sie_regs-004': 1, 'sie_regs-005': 1, 'sie_regs-006': 1, 'sie_regs-007': 1, 'sie_regs-008': 1, 'sie_regs-009': 1, 'sie_regs-010': 1, 'sie_regs-011': 1, 'sie_regs-012': 1, 'sie_regs-013': 1, 'sie_regs-014': 1, 'sie_regs-015': 1, 'sie_regs-016': 1, 'sie_regs-017': 1, 'sie_regs-018': 1, 'sie_regs-019': 1, 'sie_regs-020': 1, 'sie_regs-021': 1, 'sie_regs-022': 1, 'sie_regs-023': 1, 'sie_regs-024': 1, 'sie_regs-025': 1, 'sie_regs-026': 1, 'sie_regs-027': 1, 'sie_regs-028': 1, 'sie_regs-029': 1, 'sie_regs-030': 1, 'sie_regs-031': 1, 'sie_regs-032': 1, 'sie_regs-033': 1, 'sie_regs-034': 1, 'sie_regs-035': 1, 'sie_regs-036': 1, 'sie_regs-037': 1, 'sie_regs-038': 1, 'sie_regs-039': 1, 'sie_regs-040': 1, 's7_equity-001': 1, 's7_equity-002': 1, 's7_equity-003': 1, 's7_equity-004': 1, 's7_equity-005': 1, 's7_equity-006': 1, 's7_equity-007': 1, 's7_equity-008': 1, 's7_equity-009': 1, 's7_equity-010': 1, 's7_equity-011': 1, 's7_equity-012': 1, 's7_equity-013': 1, 's7_equity-014': 1, 's7_equity-015': 1, 's7_equity-016': 1, 's7_equity-017': 1, 's7_equity-018': 1, 's7_equity-019': 1, 's7_equity-020': 1, 's7_equity-021': 1, 's7_equity-022': 1, 's7_equity-023': 1, 's7_equity-024': 1, 's7_equity-025': 1, 's7_equity-026': 1, 's7_equity-027': 1, 's7_equity-028': 1, 's7_equity-029': 1, 's7_equity-030': 1, 's7_equity-031': 1, 's7_equity-032': 1, 's7_equity-033': 1, 's7_equity-034': 1, 's7_equity-035': 1, 's7_equity-036': 1, 's7_equity-037': 1, 's7_equity-038': 1, 's7_equity-039': 1, 's7_equity-040': 1, 's7_equity-041': 1, 's7_equity-042': 1, 's7_equity-043': 1, 's7_equity-044': 1, 's7_equity-045': 1, 's7_equity-046': 1, 's7_equity-047': 1, 's7_equity-048': 1, 's7_equity-049': 1, 's7_equity-050': 1, 's7_equity-051': 1, 's7_equity-052': 1, 's7_equity-053': 1, 's7_equity-054': 1, 's7_equity-055': 1, 's7_equity-056': 1, 's7_equity-057': 1, 's7_equity-058': 1, 's7_equity-059': 1, 's7_equity-060': 1, 's7_equity-061': 1, 's7_equity-062': 1, 's7_equity-063': 1, 's7_equity-064': 1, 's7_equity-065': 1, 's7_equity-066': 1, 's7_equity-067': 1, 's7_equity-068': 1, 's7_equity-069': 1, 's7_equity-070': 1, 's7_equity-071': 1, 's7_equity-072': 1, 's7_equity-073': 1, 's7_equity-074': 1, 's7_debt-001': 1, 's7_debt-002': 1, 's7_debt-003': 1, 's7_debt-004': 1, 's7_debt-005': 1, 's7_debt-006': 1, 's7_debt-007': 1, 's7_debt-008': 1, 's7_debt-009': 1, 's7_debt-010': 1, 's7_debt-011': 1, 's7_debt-012': 1, 's7_debt-013': 1, 's7_debt-014': 1, 's7_debt-015': 1, 's7_debt-016': 1, 's7_debt-017': 1, 's7_debt-018': 1, 's7_debt-019': 1, 's7_debt-020': 1, 's7_debt-021': 1, 's7_debt-022': 1, 's7_debt-023': 1, 's7_debt-024': 1, 's7_debt-025': 1, 's7_debt-026': 1, 's7_debt-027': 1, 's7_debt-028': 1, 's7_debt-029': 1, 's7_debt-030': 1, 's7_debt-031': 1, 's7_debt-032': 1, 's7_debt-033': 1, 's7_debt-034': 1, 's7_debt-035': 1, 's7_debt-036': 1, 's7_debt-037': 1, 's7_debt-038': 1, 's7_debt-039': 1, 's7_debt-040': 1, 's7_debt-041': 1, 's7_debt-042': 1, 's7_debt-043': 1, 's7_debt-044': 1, 's7_debt-045': 1, 's7_debt-046': 1, 's7_debt-047': 1, 's7_debt-048': 1, 's7_debt-049': 1, 's7_debt-050': 1, 's7_debt-051': 1, 's7_debt-052': 1, 's7_debt-053': 1, 's7_debt-054': 1, 's7_debt-055': 1, 's7_debt-056': 1, 's7_debt-057': 1, 's7_debt-058': 1, 's7_debt-059': 1, 's7_debt-060': 1, 's7_debt-061': 1, 's7_debt-062': 1, 's7_debt-063': 1, 's7_debt-064': 1, 's7_debt-065': 1, 's7_debt-066': 1, 's7_debt-067': 1, 's7_debt-068': 1, 's7_debt-069': 1, 's7_debt-070': 1, 's7_debt-071': 1, 's7_debt-072': 1, 's7_debt-073': 1, 's7_options-001': 1, 's7_options-002': 1, 's7_options-003': 1, 's7_options-004': 1, 's7_options-005': 1, 's7_options-006': 1, 's7_options-007': 1, 's7_options-008': 1, 's7_options-009': 1, 's7_options-010': 1, 's7_options-011': 1, 's7_options-012': 1, 's7_options-013': 1, 's7_options-014': 1, 's7_options-015': 1, 's7_options-016': 1, 's7_options-017': 1, 's7_options-018': 1, 's7_options-019': 1, 's7_options-020': 1, 's7_options-021': 1, 's7_options-022': 1, 's7_options-023': 1, 's7_options-024': 1, 's7_options-025': 1, 's7_options-026': 1, 's7_options-027': 1, 's7_options-028': 1, 's7_options-029': 1, 's7_options-030': 1, 's7_options-031': 1, 's7_options-032': 1, 's7_options-033': 1, 's7_options-034': 1, 's7_options-035': 1, 's7_options-036': 1, 's7_options-037': 1, 's7_options-038': 1, 's7_options-039': 1, 's7_options-040': 1, 's7_options-041': 1, 's7_options-042': 1, 's7_options-043': 1, 's7_options-044': 1, 's7_options-045': 1, 's7_options-046': 1, 's7_options-047': 1, 's7_options-048': 1, 's7_options-049': 1, 's7_options-050': 1, 's7_options-051': 1, 's7_options-052': 1, 's7_options-053': 1, 's7_options-054': 1, 's7_options-055': 1, 's7_options-056': 1, 's7_options-057': 1, 's7_options-058': 1, 's7_options-059': 1, 's7_options-060': 1, 's7_options-061': 1, 's7_options-062': 1, 's7_options-063': 1, 's7_options-064': 1, 's7_options-065': 1, 's7_options-066': 1, 's7_options-067': 1, 's7_options-068': 1, 's7_options-069': 1, 's7_options-070': 1, 's7_options-071': 1, 's7_options-072': 1, 's7_options-073': 1, 's7_options-074': 1, 's7_options-075': 1, 's7_options-076': 1, 's7_options-077': 1, 's7_options-078': 1, 's7_options-079': 1, 's7_packaged-001': 1, 's7_packaged-002': 1, 's7_packaged-003': 1, 's7_packaged-004': 1, 's7_packaged-005': 1, 's7_packaged-006': 1, 's7_packaged-007': 1, 's7_packaged-008': 1, 's7_packaged-009': 1, 's7_packaged-010': 1, 's7_packaged-011': 1, 's7_packaged-012': 1, 's7_packaged-013': 1, 's7_packaged-014': 1, 's7_packaged-015': 1, 's7_packaged-016': 1, 's7_packaged-017': 1, 's7_packaged-018': 1, 's7_packaged-019': 1, 's7_packaged-020': 1, 's7_packaged-021': 1, 's7_packaged-022': 1, 's7_packaged-023': 1, 's7_packaged-024': 1, 's7_packaged-025': 1, 's7_accounts-001': 1, 's7_accounts-002': 1, 's7_accounts-003': 1, 's7_accounts-004': 1, 's7_accounts-005': 1, 's7_accounts-006': 1, 's7_accounts-007': 1, 's7_accounts-008': 1, 's7_accounts-009': 1, 's7_accounts-010': 1, 's7_accounts-011': 1, 's7_accounts-012': 1, 's7_accounts-013': 1, 's7_accounts-014': 1, 's7_accounts-015': 1, 's7_accounts-016': 1, 's7_accounts-017': 1, 's7_accounts-018': 1, 's7_accounts-019': 1, 's7_accounts-020': 1, 's7_accounts-021': 1, 's7_accounts-022': 1, 's7_accounts-023': 1, 's7_accounts-024': 1, 's7_accounts-025': 1, 's7_accounts-026': 1, 's7_accounts-027': 1, 's7_accounts-028': 1, 's7_accounts-029': 1, 's7_accounts-030': 1, 's7_accounts-031': 1, 's7_accounts-032': 1, 's7_accounts-033': 1, 's7_accounts-034': 1, 's7_accounts-035': 1, 's7_accounts-036': 1, 's7_accounts-037': 1, 's7_accounts-038': 1, 's7_trading-001': 1, 's7_trading-002': 1, 's7_trading-003': 1, 's7_trading-004': 1, 's7_trading-005': 1, 's7_trading-006': 1, 's7_trading-007': 1, 's7_trading-008': 1, 's7_trading-009': 1, 's7_trading-010': 1, 's7_trading-011': 1, 's7_trading-012': 1, 's7_trading-013': 1, 's7_trading-014': 1, 's7_trading-015': 1, 's7_trading-016': 1, 's7_trading-017': 1, 's7_trading-018': 1, 's7_trading-019': 1, 's7_trading-020': 1, 's7_trading-021': 1, 's7_trading-022': 1, 's7_trading-023': 1, 's7_trading-024': 1, 's7_trading-025': 1, 's7_trading-026': 1, 's7_trading-027': 1, 's7_rules-001': 1, 's7_rules-002': 1, 's7_rules-003': 1, 's7_rules-004': 1, 's7_rules-005': 1, 's7_rules-006': 1, 's7_rules-007': 1, 's7_rules-008': 1, 's7_rules-009': 1, 's7_rules-010': 1, 's7_rules-011': 1, 's7_rules-012': 1, 's7_rules-013': 1, 's7_rules-014': 1, 's7_rules-015': 1, 's7_rules-016': 1, 's7_rules-017': 1, 's7_rules-018': 1, 's7_rules-019': 1, 's7_rules-020': 1, 's7_rules-021': 1, 's7_rules-022': 1, 's7_rules-023': 1, 's7_rules-024': 1, 's7_rules-025': 1, 's7_rules-026': 1, 's7_rules-027': 1, 's7_rules-028': 1, 's7_rules-029': 1, 's7_rules-030': 1, 's7_rules-031': 1, 's7_rules-032': 1, 's7_rules-033': 1, 's7_rules-034': 1, 's7_rules-035': 1, 's7_rules-036': 1, 's7_rules-037': 1, 's7_rules-038': 1, 's7_rules-039': 1, 's7_rules-040': 1, 's7_rules-041': 1, 's7_rules-042': 1, 's7_rules-043': 1, 's7_rules-044': 1, 's7_rules-045': 1, 's7_rules-046': 1, 's7_rules-047': 1, 's7_rules-048': 1, 's7_rules-049': 1, 's7_rules-050': 1, 's7_rules-051': 1, 's7_rules-052': 1, 's7_rules-053': 1, 's7_rules-054': 1, 's7_rules-055': 1, 's7_rules-056': 1, 's7_rules-057': 1, 's63_ia-001': 1, 's63_ia-002': 1, 's63_ia-003': 1, 's63_ia-004': 1, 's63_ia-005': 1, 's63_ia-006': 1, 's63_ia-007': 1, 's63_ia-008': 1, 's63_ia-009': 1, 's63_ia-010': 1, 's63_ia-011': 1, 's63_ia-012': 1, 's63_ia-013': 1, 's63_ia-014': 1, 's63_ia-015': 1, 's63_ia-016': 1, 's63_ia-017': 1, 's63_ia-018': 1, 's63_ia-019': 1, 's63_ia-020': 1, 's63_ia-021': 1, 's63_ia-022': 1, 's63_ia-023': 1, 's63_ia-024': 1, 's63_ia-025': 1, 's63_ia-026': 1, 's63_ia-027': 1, 's63_ia-028': 1, 's63_ia-029': 1, 's63_ia-030': 1, 's63_ia-031': 1, 's63_ia-032': 1, 's63_ia-033': 1, 's63_ia-034': 1, 's63_ia-035': 1, 's63_ia-036': 1, 's63_ia-037': 1, 's63_ia-038': 1, 's63_ia-039': 1, 's63_ia-040': 1, 's63_ia-041': 1, 's63_ia-042': 1, 's63_ia-043': 1, 's63_ia-044': 1, 's63_ia-045': 1, 's63_ia-046': 1, 's63_ia-047': 1, 's63_ia-048': 1, 's63_ia-049': 1, 's63_ia-050': 1, 's63_ia-051': 1, 's63_ia-052': 1, 's63_ia-053': 1, 's63_ia-054': 1, 's63_ia-055': 1, 's63_ia-056': 1, 's63_ia-057': 1, 's63_ia-058': 1, 's63_ia-059': 1, 's63_ia-060': 1, 's63_ia-061': 1, 's63_bd-001': 1, 's63_bd-002': 1, 's63_bd-003': 1, 's63_bd-004': 1, 's63_bd-005': 1, 's63_bd-006': 1, 's63_bd-007': 1, 's63_bd-008': 1, 's63_bd-009': 1, 's63_bd-010': 1, 's63_bd-011': 1, 's63_bd-012': 1, 's63_bd-013': 1, 's63_bd-014': 1, 's63_bd-015': 1, 's63_bd-016': 1, 's63_bd-017': 1, 's63_bd-018': 1, 's63_bd-019': 1, 's63_bd-020': 1, 's63_bd-021': 1, 's63_bd-022': 1, 's63_bd-023': 1, 's63_bd-024': 1, 's63_bd-025': 1, 's63_bd-026': 1, 's63_bd-027': 1, 's63_bd-028': 1, 's63_bd-029': 1, 's63_bd-030': 1, 's63_bd-031': 1, 's63_bd-032': 1, 's63_bd-033': 1, 's63_bd-034': 1, 's63_bd-035': 1, 's63_bd-036': 1, 's63_bd-037': 1, 's63_bd-038': 1, 's63_bd-039': 1, 's63_bd-040': 1, 's63_bd-041': 1, 's63_bd-042': 1, 's63_secs-001': 1, 's63_secs-002': 1, 's63_secs-003': 1, 's63_secs-004': 1, 's63_secs-005': 1, 's63_secs-006': 1, 's63_secs-007': 1, 's63_secs-008': 1, 's63_secs-009': 1, 's63_secs-010': 1, 's63_secs-011': 1, 's63_secs-012': 1, 's63_secs-013': 1, 's63_secs-014': 1, 's63_secs-015': 1, 's63_secs-016': 1, 's63_secs-017': 1, 's63_secs-018': 1, 's63_secs-019': 1, 's63_secs-020': 1, 's63_secs-021': 1, 's63_secs-022': 1, 's63_secs-023': 1, 's63_secs-024': 1, 's63_secs-025': 1, 's63_secs-026': 1, 's63_secs-027': 1, 's63_secs-028': 1, 's63_secs-029': 1, 's63_secs-030': 1, 's63_secs-031': 1, 's63_secs-032': 1, 's63_secs-033': 1, 's63_secs-034': 1, 's63_secs-035': 1, 's63_secs-036': 1, 's63_secs-037': 1, 's63_secs-038': 1, 's63_secs-039': 1, 's63_secs-040': 1, 's63_secs-041': 1, 's63_secs-042': 1, 's63_secs-043': 1, 's63_secs-044': 1, 's63_secs-045': 1, 's63_secs-046': 1, 's63_secs-047': 1, 's63_secs-048': 1, 's63_secs-049': 1, 's63_secs-050': 1, 's63_secs-051': 1, 's63_secs-052': 1, 's63_secs-053': 1, 's63_secs-054': 1, 's63_secs-055': 1, 's63_secs-056': 1, 's63_secs-057': 1, 's63_secs-058': 1, 's63_secs-059': 1, 's63_secs-060': 1, 's63_secs-061': 1, 's63_secs-062': 1, 's63_secs-063': 1, 's63_secs-064': 1, 's63_secs-065': 1, 's63_secs-066': 1, 's63_secs-067': 1, 's63_secs-068': 1, 's63_secs-069': 1, 's63_secs-070': 1, 's63_secs-071': 1, 's63_secs-072': 1, 's63_secs-073': 1, 's63_secs-074': 1, 's63_secs-075': 1, 's63_secs-076': 1, 's63_secs-077': 1, 's63_secs-078': 1, 's63_secs-079': 1, 's63_remedies-001': 1, 's63_remedies-002': 1, 's63_remedies-003': 1, 's63_remedies-004': 1, 's63_remedies-005': 1, 's63_remedies-006': 1, 's63_remedies-007': 1, 's63_remedies-008': 1, 's63_remedies-009': 1, 's63_remedies-010': 1, 's63_remedies-011': 1, 's63_remedies-012': 1, 's63_remedies-013': 1, 's63_remedies-014': 1, 's63_remedies-015': 1, 's63_remedies-016': 1, 's63_remedies-017': 1, 's63_remedies-018': 1, 's63_remedies-019': 1, 's63_remedies-020': 1, 's63_remedies-021': 1, 's63_remedies-022': 1, 's63_remedies-023': 1, 's63_remedies-024': 1, 's63_remedies-025': 1, 's63_remedies-026': 1, 's63_remedies-027': 1, 's63_remedies-028': 1, 's63_remedies-029': 1, 's63_remedies-030': 1, 's63_remedies-031': 1, 's63_remedies-032': 1, 's63_remedies-033': 1, 's63_remedies-034': 1, 's63_remedies-035': 1, 's63_remedies-036': 1, 's63_remedies-037': 1, 's63_remedies-038': 1, 's63_remedies-039': 1, 's63_remedies-040': 1, 's63_remedies-041': 1, 's63_remedies-042': 1, 's63_remedies-043': 1, 's63_remedies-044': 1, 's63_remedies-045': 1, 's63_remedies-046': 1, 's63_remedies-047': 1, 's63_remedies-048': 1, 's63_remedies-049': 1, 's63_remedies-050': 1, 's63_remedies-051': 1, 's63_remedies-052': 1, 's63_remedies-053': 1, 's63_remedies-054': 1, 's63_remedies-055': 1, 's63_remedies-056': 1, 's63_remedies-057': 1, 's63_remedies-058': 1, 's63_remedies-059': 1, 's63_remedies-060': 1, 's63_remedies-061': 1, 's63_remedies-062': 1, 's63_remedies-063': 1, 's63_remedies-064': 1, 's63_remedies-065': 1, 's63_remedies-066': 1, 's63_remedies-067': 1, 's63_remedies-068': 1, 's63_remedies-069': 1, 's63_remedies-070': 1, 's63_remedies-071': 1, 's63_remedies-072': 1, 's63_remedies-073': 1, 's63_remedies-074': 1, 's63_remedies-075': 1, 's63_remedies-076': 1, 's63_remedies-077': 1, 's63_remedies-078': 1, 's63_remedies-079': 1, 's63_remedies-080': 1, 's63_remedies-081': 1, 's63_remedies-082': 1, 's63_remedies-083': 1, 's63_remedies-084': 1, 's63_remedies-085': 1, 's63_remedies-086': 1, 's63_remedies-087': 1, 's63_remedies-088': 1, 's63_remedies-089': 1},
      'correct': {'sie_markets-001': 1, 'sie_markets-002': 1, 'sie_markets-003': 1, 'sie_markets-004': 1, 'sie_markets-005': 1, 'sie_markets-006': 1, 'sie_markets-007': 1, 'sie_markets-008': 1, 'sie_markets-009': 1, 'sie_markets-010': 1, 'sie_markets-011': 1, 'sie_markets-012': 1, 'sie_markets-013': 1, 'sie_markets-014': 1, 'sie_markets-015': 1, 'sie_markets-016': 1, 'sie_markets-017': 1, 'sie_markets-018': 1, 'sie_markets-019': 1, 'sie_markets-020': 1, 'sie_markets-021': 1, 'sie_markets-022': 1, 'sie_products-001': 1, 'sie_products-002': 1, 'sie_products-003': 1, 'sie_products-004': 1, 'sie_products-005': 1, 'sie_products-006': 1, 'sie_products-007': 1, 'sie_products-008': 1, 'sie_products-009': 1, 'sie_products-010': 1, 'sie_products-011': 1, 'sie_products-012': 1, 'sie_products-013': 1, 'sie_products-014': 1, 'sie_products-015': 1, 'sie_products-016': 1, 'sie_products-017': 1, 'sie_products-018': 1, 'sie_products-019': 1, 'sie_products-020': 1, 'sie_products-021': 1, 'sie_products-022': 1, 'sie_products-023': 1, 'sie_products-024': 1, 'sie_products-025': 1, 'sie_products-026': 1, 'sie_products-027': 1, 'sie_products-028': 1, 'sie_products-029': 1, 'sie_products-030': 1, 'sie_products-031': 1, 'sie_products-032': 1, 'sie_products-033': 1, 'sie_products-034': 1, 'sie_products-035': 1, 'sie_products-036': 1, 'sie_products-037': 1, 'sie_products-038': 1, 'sie_products-039': 1, 'sie_products-040': 1, 'sie_trading-001': 1, 'sie_trading-002': 1, 'sie_trading-003': 1, 'sie_trading-004': 1, 'sie_trading-005': 1, 'sie_trading-006': 1, 'sie_trading-007': 1, 'sie_trading-008': 1, 'sie_trading-009': 1, 'sie_trading-010': 1, 'sie_trading-011': 1, 'sie_trading-012': 1, 'sie_trading-013': 1, 'sie_trading-014': 1, 'sie_trading-015': 1, 'sie_trading-016': 1, 'sie_trading-017': 1, 'sie_trading-018': 1, 'sie_trading-019': 1, 'sie_trading-020': 1, 'sie_trading-021': 0, 'sie_trading-022': 0, 'sie_trading-023': 0, 'sie_trading-024': 0, 'sie_trading-025': 0, 'sie_trading-026': 0, 'sie_trading-027': 0, 'sie_trading-028': 0, 'sie_trading-029': 0, 'sie_trading-030': 0, 'sie_regs-001': 0, 'sie_regs-002': 0, 'sie_regs-003': 0, 'sie_regs-004': 0, 'sie_regs-005': 0, 'sie_regs-006': 0, 'sie_regs-007': 0, 'sie_regs-008': 0, 'sie_regs-009': 1, 'sie_regs-010': 1, 'sie_regs-011': 1, 'sie_regs-012': 1, 'sie_regs-013': 1, 'sie_regs-014': 1, 'sie_regs-015': 1, 'sie_regs-016': 1, 'sie_regs-017': 1, 'sie_regs-018': 1, 'sie_regs-019': 1, 'sie_regs-020': 1, 'sie_regs-021': 1, 'sie_regs-022': 1, 'sie_regs-023': 1, 'sie_regs-024': 1, 'sie_regs-025': 1, 'sie_regs-026': 1, 'sie_regs-027': 1, 'sie_regs-028': 1, 'sie_regs-029': 1, 'sie_regs-030': 1, 'sie_regs-031': 1, 'sie_regs-032': 1, 'sie_regs-033': 1, 'sie_regs-034': 1, 'sie_regs-035': 1, 'sie_regs-036': 1, 'sie_regs-037': 1, 'sie_regs-038': 1, 'sie_regs-039': 1, 'sie_regs-040': 1, 's7_equity-001': 1, 's7_equity-002': 1, 's7_equity-003': 1, 's7_equity-004': 1, 's7_equity-005': 1, 's7_equity-006': 1, 's7_equity-007': 1, 's7_equity-008': 1, 's7_equity-009': 1, 's7_equity-010': 1, 's7_equity-011': 1, 's7_equity-012': 1, 's7_equity-013': 1, 's7_equity-014': 1, 's7_equity-015': 1, 's7_equity-016': 1, 's7_equity-017': 1, 's7_equity-018': 1, 's7_equity-019': 1, 's7_equity-020': 1, 's7_equity-021': 1, 's7_equity-022': 1, 's7_equity-023': 1, 's7_equity-024': 1, 's7_equity-025': 1, 's7_equity-026': 1, 's7_equity-027': 1, 's7_equity-028': 1, 's7_equity-029': 1, 's7_equity-030': 1, 's7_equity-031': 1, 's7_equity-032': 1, 's7_equity-033': 1, 's7_equity-034': 1, 's7_equity-035': 1, 's7_equity-036': 1, 's7_equity-037': 1, 's7_equity-038': 1, 's7_equity-039': 1, 's7_equity-040': 1, 's7_equity-041': 1, 's7_equity-042': 1, 's7_equity-043': 1, 's7_equity-044': 1, 's7_equity-045': 1, 's7_equity-046': 1, 's7_equity-047': 1, 's7_equity-048': 1, 's7_equity-049': 1, 's7_equity-050': 1, 's7_equity-051': 0, 's7_equity-052': 0, 's7_equity-053': 0, 's7_equity-054': 0, 's7_equity-055': 0, 's7_equity-056': 0, 's7_equity-057': 0, 's7_equity-058': 0, 's7_equity-059': 0, 's7_equity-060': 0, 's7_equity-061': 0, 's7_equity-062': 0, 's7_equity-063': 0, 's7_equity-064': 0, 's7_equity-065': 0, 's7_equity-066': 0, 's7_equity-067': 0, 's7_equity-068': 0, 's7_equity-069': 1, 's7_equity-070': 1, 's7_equity-071': 1, 's7_equity-072': 1, 's7_equity-073': 1, 's7_equity-074': 1, 's7_debt-001': 1, 's7_debt-002': 1, 's7_debt-003': 1, 's7_debt-004': 1, 's7_debt-005': 1, 's7_debt-006': 1, 's7_debt-007': 1, 's7_debt-008': 1, 's7_debt-009': 1, 's7_debt-010': 1, 's7_debt-011': 1, 's7_debt-012': 1, 's7_debt-013': 1, 's7_debt-014': 1, 's7_debt-015': 1, 's7_debt-016': 1, 's7_debt-017': 1, 's7_debt-018': 1, 's7_debt-019': 1, 's7_debt-020': 1, 's7_debt-021': 1, 's7_debt-022': 1, 's7_debt-023': 1, 's7_debt-024': 1, 's7_debt-025': 1, 's7_debt-026': 1, 's7_debt-027': 1, 's7_debt-028': 1, 's7_debt-029': 1, 's7_debt-030': 1, 's7_debt-031': 1, 's7_debt-032': 1, 's7_debt-033': 1, 's7_debt-034': 1, 's7_debt-035': 1, 's7_debt-036': 1, 's7_debt-037': 1, 's7_debt-038': 1, 's7_debt-039': 1, 's7_debt-040': 1, 's7_debt-041': 1, 's7_debt-042': 1, 's7_debt-043': 1, 's7_debt-044': 1, 's7_debt-045': 1, 's7_debt-046': 1, 's7_debt-047': 1, 's7_debt-048': 1, 's7_debt-049': 1, 's7_debt-050': 1, 's7_debt-051': 1, 's7_debt-052': 1, 's7_debt-053': 1, 's7_debt-054': 1, 's7_debt-055': 1, 's7_debt-056': 1, 's7_debt-057': 1, 's7_debt-058': 1, 's7_debt-059': 1, 's7_debt-060': 1, 's7_debt-061': 1, 's7_debt-062': 1, 's7_debt-063': 1, 's7_debt-064': 1, 's7_debt-065': 1, 's7_debt-066': 1, 's7_debt-067': 1, 's7_debt-068': 1, 's7_debt-069': 1, 's7_debt-070': 1, 's7_debt-071': 1, 's7_debt-072': 1, 's7_debt-073': 1, 's7_options-001': 1, 's7_options-002': 1, 's7_options-003': 1, 's7_options-004': 0, 's7_options-005': 0, 's7_options-006': 0, 's7_options-007': 0, 's7_options-008': 0, 's7_options-009': 0, 's7_options-010': 0, 's7_options-011': 0, 's7_options-012': 0, 's7_options-013': 0, 's7_options-014': 0, 's7_options-015': 0, 's7_options-016': 0, 's7_options-017': 0, 's7_options-018': 0, 's7_options-019': 0, 's7_options-020': 0, 's7_options-021': 0, 's7_options-022': 1, 's7_options-023': 1, 's7_options-024': 1, 's7_options-025': 1, 's7_options-026': 1, 's7_options-027': 1, 's7_options-028': 1, 's7_options-029': 1, 's7_options-030': 1, 's7_options-031': 1, 's7_options-032': 1, 's7_options-033': 1, 's7_options-034': 1, 's7_options-035': 1, 's7_options-036': 1, 's7_options-037': 1, 's7_options-038': 1, 's7_options-039': 1, 's7_options-040': 1, 's7_options-041': 1, 's7_options-042': 1, 's7_options-043': 1, 's7_options-044': 1, 's7_options-045': 1, 's7_options-046': 1, 's7_options-047': 1, 's7_options-048': 1, 's7_options-049': 1, 's7_options-050': 1, 's7_options-051': 1, 's7_options-052': 1, 's7_options-053': 1, 's7_options-054': 1, 's7_options-055': 1, 's7_options-056': 1, 's7_options-057': 1, 's7_options-058': 1, 's7_options-059': 1, 's7_options-060': 1, 's7_options-061': 1, 's7_options-062': 1, 's7_options-063': 1, 's7_options-064': 1, 's7_options-065': 1, 's7_options-066': 1, 's7_options-067': 1, 's7_options-068': 1, 's7_options-069': 1, 's7_options-070': 1, 's7_options-071': 1, 's7_options-072': 1, 's7_options-073': 1, 's7_options-074': 1, 's7_options-075': 1, 's7_options-076': 1, 's7_options-077': 1, 's7_options-078': 1, 's7_options-079': 1, 's7_packaged-001': 1, 's7_packaged-002': 1, 's7_packaged-003': 1, 's7_packaged-004': 1, 's7_packaged-005': 1, 's7_packaged-006': 1, 's7_packaged-007': 1, 's7_packaged-008': 1, 's7_packaged-009': 1, 's7_packaged-010': 1, 's7_packaged-011': 1, 's7_packaged-012': 1, 's7_packaged-013': 1, 's7_packaged-014': 1, 's7_packaged-015': 1, 's7_packaged-016': 1, 's7_packaged-017': 1, 's7_packaged-018': 1, 's7_packaged-019': 1, 's7_packaged-020': 1, 's7_packaged-021': 1, 's7_packaged-022': 1, 's7_packaged-023': 1, 's7_packaged-024': 1, 's7_packaged-025': 0, 's7_accounts-001': 0, 's7_accounts-002': 0, 's7_accounts-003': 0, 's7_accounts-004': 0, 's7_accounts-005': 0, 's7_accounts-006': 0, 's7_accounts-007': 0, 's7_accounts-008': 0, 's7_accounts-009': 0, 's7_accounts-010': 0, 's7_accounts-011': 0, 's7_accounts-012': 0, 's7_accounts-013': 0, 's7_accounts-014': 0, 's7_accounts-015': 0, 's7_accounts-016': 0, 's7_accounts-017': 0, 's7_accounts-018': 1, 's7_accounts-019': 1, 's7_accounts-020': 1, 's7_accounts-021': 1, 's7_accounts-022': 1, 's7_accounts-023': 1, 's7_accounts-024': 1, 's7_accounts-025': 1, 's7_accounts-026': 1, 's7_accounts-027': 1, 's7_accounts-028': 1, 's7_accounts-029': 1, 's7_accounts-030': 1, 's7_accounts-031': 1, 's7_accounts-032': 1, 's7_accounts-033': 1, 's7_accounts-034': 1, 's7_accounts-035': 1, 's7_accounts-036': 1, 's7_accounts-037': 1, 's7_accounts-038': 1, 's7_trading-001': 1, 's7_trading-002': 1, 's7_trading-003': 1, 's7_trading-004': 1, 's7_trading-005': 1, 's7_trading-006': 1, 's7_trading-007': 1, 's7_trading-008': 1, 's7_trading-009': 1, 's7_trading-010': 1, 's7_trading-011': 1, 's7_trading-012': 1, 's7_trading-013': 1, 's7_trading-014': 1, 's7_trading-015': 1, 's7_trading-016': 1, 's7_trading-017': 1, 's7_trading-018': 1, 's7_trading-019': 1, 's7_trading-020': 1, 's7_trading-021': 1, 's7_trading-022': 1, 's7_trading-023': 1, 's7_trading-024': 1, 's7_trading-025': 1, 's7_trading-026': 1, 's7_trading-027': 1, 's7_rules-001': 1, 's7_rules-002': 1, 's7_rules-003': 1, 's7_rules-004': 1, 's7_rules-005': 1, 's7_rules-006': 1, 's7_rules-007': 1, 's7_rules-008': 1, 's7_rules-009': 1, 's7_rules-010': 1, 's7_rules-011': 1, 's7_rules-012': 1, 's7_rules-013': 1, 's7_rules-014': 1, 's7_rules-015': 1, 's7_rules-016': 1, 's7_rules-017': 1, 's7_rules-018': 1, 's7_rules-019': 1, 's7_rules-020': 1, 's7_rules-021': 1, 's7_rules-022': 1, 's7_rules-023': 1, 's7_rules-024': 1, 's7_rules-025': 1, 's7_rules-026': 1, 's7_rules-027': 1, 's7_rules-028': 1, 's7_rules-029': 1, 's7_rules-030': 1, 's7_rules-031': 1, 's7_rules-032': 1, 's7_rules-033': 1, 's7_rules-034': 1, 's7_rules-035': 0, 's7_rules-036': 0, 's7_rules-037': 0, 's7_rules-038': 0, 's7_rules-039': 0, 's7_rules-040': 0, 's7_rules-041': 0, 's7_rules-042': 0, 's7_rules-043': 0, 's7_rules-044': 0, 's7_rules-045': 0, 's7_rules-046': 0, 's7_rules-047': 0, 's7_rules-048': 0, 's7_rules-049': 0, 's7_rules-050': 0, 's7_rules-051': 0, 's7_rules-052': 0, 's7_rules-053': 1, 's7_rules-054': 1, 's7_rules-055': 1, 's7_rules-056': 1, 's7_rules-057': 1, 's63_ia-001': 1, 's63_ia-002': 1, 's63_ia-003': 1, 's63_ia-004': 1, 's63_ia-005': 1, 's63_ia-006': 1, 's63_ia-007': 1, 's63_ia-008': 1, 's63_ia-009': 1, 's63_ia-010': 1, 's63_ia-011': 1, 's63_ia-012': 1, 's63_ia-013': 1, 's63_ia-014': 1, 's63_ia-015': 1, 's63_ia-016': 1, 's63_ia-017': 1, 's63_ia-018': 1, 's63_ia-019': 1, 's63_ia-020': 1, 's63_ia-021': 1, 's63_ia-022': 1, 's63_ia-023': 1, 's63_ia-024': 1, 's63_ia-025': 1, 's63_ia-026': 1, 's63_ia-027': 1, 's63_ia-028': 1, 's63_ia-029': 1, 's63_ia-030': 1, 's63_ia-031': 1, 's63_ia-032': 1, 's63_ia-033': 1, 's63_ia-034': 1, 's63_ia-035': 1, 's63_ia-036': 1, 's63_ia-037': 1, 's63_ia-038': 1, 's63_ia-039': 1, 's63_ia-040': 1, 's63_ia-041': 1, 's63_ia-042': 1, 's63_ia-043': 1, 's63_ia-044': 1, 's63_ia-045': 1, 's63_ia-046': 1, 's63_ia-047': 1, 's63_ia-048': 1, 's63_ia-049': 1, 's63_ia-050': 1, 's63_ia-051': 1, 's63_ia-052': 1, 's63_ia-053': 1, 's63_ia-054': 1, 's63_ia-055': 1, 's63_ia-056': 1, 's63_ia-057': 1, 's63_ia-058': 1, 's63_ia-059': 1, 's63_ia-060': 1, 's63_ia-061': 1, 's63_bd-001': 1, 's63_bd-002': 1, 's63_bd-003': 1, 's63_bd-004': 1, 's63_bd-005': 1, 's63_bd-006': 1, 's63_bd-007': 1, 's63_bd-008': 1, 's63_bd-009': 1, 's63_bd-010': 1, 's63_bd-011': 1, 's63_bd-012': 1, 's63_bd-013': 1, 's63_bd-014': 1, 's63_bd-015': 1, 's63_bd-016': 1, 's63_bd-017': 0, 's63_bd-018': 0, 's63_bd-019': 0, 's63_bd-020': 0, 's63_bd-021': 0, 's63_bd-022': 0, 's63_bd-023': 0, 's63_bd-024': 0, 's63_bd-025': 0, 's63_bd-026': 0, 's63_bd-027': 0, 's63_bd-028': 0, 's63_bd-029': 0, 's63_bd-030': 0, 's63_bd-031': 0, 's63_bd-032': 0, 's63_bd-033': 0, 's63_bd-034': 0, 's63_bd-035': 1, 's63_bd-036': 1, 's63_bd-037': 1, 's63_bd-038': 1, 's63_bd-039': 1, 's63_bd-040': 1, 's63_bd-041': 1, 's63_bd-042': 1, 's63_secs-001': 1, 's63_secs-002': 1, 's63_secs-003': 1, 's63_secs-004': 1, 's63_secs-005': 1, 's63_secs-006': 1, 's63_secs-007': 1, 's63_secs-008': 1, 's63_secs-009': 1, 's63_secs-010': 1, 's63_secs-011': 1, 's63_secs-012': 1, 's63_secs-013': 1, 's63_secs-014': 1, 's63_secs-015': 1, 's63_secs-016': 1, 's63_secs-017': 1, 's63_secs-018': 1, 's63_secs-019': 1, 's63_secs-020': 1, 's63_secs-021': 1, 's63_secs-022': 1, 's63_secs-023': 1, 's63_secs-024': 1, 's63_secs-025': 1, 's63_secs-026': 1, 's63_secs-027': 1, 's63_secs-028': 1, 's63_secs-029': 1, 's63_secs-030': 1, 's63_secs-031': 1, 's63_secs-032': 1, 's63_secs-033': 1, 's63_secs-034': 1, 's63_secs-035': 1, 's63_secs-036': 1, 's63_secs-037': 1, 's63_secs-038': 1, 's63_secs-039': 1, 's63_secs-040': 1, 's63_secs-041': 1, 's63_secs-042': 1, 's63_secs-043': 1, 's63_secs-044': 1, 's63_secs-045': 1, 's63_secs-046': 1, 's63_secs-047': 1, 's63_secs-048': 1, 's63_secs-049': 1, 's63_secs-050': 1, 's63_secs-051': 1, 's63_secs-052': 1, 's63_secs-053': 1, 's63_secs-054': 1, 's63_secs-055': 1, 's63_secs-056': 1, 's63_secs-057': 1, 's63_secs-058': 1, 's63_secs-059': 1, 's63_secs-060': 1, 's63_secs-061': 1, 's63_secs-062': 1, 's63_secs-063': 1, 's63_secs-064': 1, 's63_secs-065': 1, 's63_secs-066': 1, 's63_secs-067': 1, 's63_secs-068': 1, 's63_secs-069': 1, 's63_secs-070': 1, 's63_secs-071': 1, 's63_secs-072': 1, 's63_secs-073': 1, 's63_secs-074': 1, 's63_secs-075': 0, 's63_secs-076': 0, 's63_secs-077': 0, 's63_secs-078': 0, 's63_secs-079': 0, 's63_remedies-001': 0, 's63_remedies-002': 0, 's63_remedies-003': 0, 's63_remedies-004': 0, 's63_remedies-005': 0, 's63_remedies-006': 0, 's63_remedies-007': 0, 's63_remedies-008': 0, 's63_remedies-009': 0, 's63_remedies-010': 0, 's63_remedies-011': 0, 's63_remedies-012': 0, 's63_remedies-013': 0, 's63_remedies-014': 1, 's63_remedies-015': 1, 's63_remedies-016': 1, 's63_remedies-017': 1, 's63_remedies-018': 1, 's63_remedies-019': 1, 's63_remedies-020': 1, 's63_remedies-021': 1, 's63_remedies-022': 1, 's63_remedies-023': 1, 's63_remedies-024': 1, 's63_remedies-025': 1, 's63_remedies-026': 1, 's63_remedies-027': 1, 's63_remedies-028': 1, 's63_remedies-029': 1, 's63_remedies-030': 1, 's63_remedies-031': 1, 's63_remedies-032': 1, 's63_remedies-033': 1, 's63_remedies-034': 1, 's63_remedies-035': 1, 's63_remedies-036': 1, 's63_remedies-037': 1, 's63_remedies-038': 1, 's63_remedies-039': 1, 's63_remedies-040': 1, 's63_remedies-041': 1, 's63_remedies-042': 1, 's63_remedies-043': 1, 's63_remedies-044': 1, 's63_remedies-045': 1, 's63_remedies-046': 1, 's63_remedies-047': 1, 's63_remedies-048': 1, 's63_remedies-049': 1, 's63_remedies-050': 1, 's63_remedies-051': 1, 's63_remedies-052': 1, 's63_remedies-053': 1, 's63_remedies-054': 1, 's63_remedies-055': 1, 's63_remedies-056': 1, 's63_remedies-057': 1, 's63_remedies-058': 1, 's63_remedies-059': 1, 's63_remedies-060': 1, 's63_remedies-061': 1, 's63_remedies-062': 1, 's63_remedies-063': 1, 's63_remedies-064': 1, 's63_remedies-065': 1, 's63_remedies-066': 1, 's63_remedies-067': 1, 's63_remedies-068': 1, 's63_remedies-069': 1, 's63_remedies-070': 1, 's63_remedies-071': 1, 's63_remedies-072': 1, 's63_remedies-073': 1, 's63_remedies-074': 1, 's63_remedies-075': 1, 's63_remedies-076': 1, 's63_remedies-077': 1, 's63_remedies-078': 1, 's63_remedies-079': 1, 's63_remedies-080': 1, 's63_remedies-081': 1, 's63_remedies-082': 1, 's63_remedies-083': 1, 's63_remedies-084': 1, 's63_remedies-085': 1, 's63_remedies-086': 1, 's63_remedies-087': 1, 's63_remedies-088': 1, 's63_remedies-089': 1},
      'missedStreak': {'sie_trading-021': 1, 'sie_trading-022': 1, 'sie_trading-023': 1},
      'bookmarks': ['sie_markets-021', 'sie_markets-022', 'sie_products-001', 'sie_products-002', 'sie_products-003', 'sie_products-004'],
      'exams': [
        {'categoryId': 'sie_markets', 'correct': 17, 'total': 20, 'passed': true, 'secondsUsed': 812, 'dateIso': '${_d(1)}T19:20:00'},
        {'categoryId': 'sie_products', 'correct': 18, 'total': 20, 'passed': true, 'secondsUsed': 905, 'dateIso': '${_d(3)}T20:05:00'},
        {'categoryId': 'sie_markets', 'correct': 15, 'total': 20, 'passed': true, 'secondsUsed': 1020, 'dateIso': '${_d(5)}T18:40:00'},
      ],
      'daily': {_d(0): 52, _d(1): 38, _d(2): 61, _d(3): 24, _d(4): 45, _d(5): 31, _d(6): 57},
      'practiceDaily': {_d(0): 52, _d(1): 38},
      'themeCode': 'system',
      'dailyGoal': 30,
      'onboarded': true,
      'targetClass': 'A',
      'endorsements': <String>[],
      'disclaimerAccepted': true,
      'lastCategory': 'sie_markets',
      'localeCode': shotLang,
      'testWindow': 'month',
      'firstPaywallShown': true,
      'resultPaywallShown': true,
      'welcomeShown': true,
    }));
    await Future.any([app.main(), Future<void>.delayed(const Duration(seconds: 45))]);
    await pumpFor(t, 7000);

    for (var k = 0; k < 3; k++) {
      final c = closeIcon(t);
      if (c == null) break;
      debugPrint('STEP close');
      await t.tapAt(c);
      await pumpFor(t, 2000);
    }

    var steps = 0;
    while (steps < 12 && navTargets(t).length < 2) {
      final p = goButton(t);
      if (p == null) break;
      debugPrint('STEP go $steps');
      await t.tapAt(p);
      await pumpFor(t, 2500);
      steps++;
    }
    await shotScreen('main');
    final tabs = requireNavTargets(t, 'tabs');
    // The tab loop is only meaningful on the home screen. If onboarding never
    // finished, fail here instead of photographing the same screen four times.
    if (tabs.length < 2) {
      throw StateError('home screen not reached: ${tabs.length} tabs after onboarding');
    }
    debugPrint('STEP tabs ${tabs.length} lang=$shotLang');
    final home = tabs.first;
    var tabNo = 0;
    for (final p in tabs) {
      if (n >= 9) break;
      // Back to the home tab before every tab shot: a tap that lands in a nested
      // flow would otherwise leave the next tab shot photographing that flow.
      await t.tapAt(home);
      await pumpFor(t, 1500);
      await t.tapAt(p);
      await pumpFor(t, 2500);
      if (navTargets(t).length < 2) {
        // That tap opened a nested flow instead of switching tabs. Back out so
        // the next shot is not taken inside it.
        debugPrint('BACK tab${tabNo + 1}: left the shell');
        await t.binding.handlePopRoute();
        await pumpFor(t, 1500);
        continue;
      }
      if (await shotScreen('tab${tabNo + 1}')) tabNo++;
    }
    await t.tapAt(home);
    await pumpFor(t, 2000);
    final sc = find.byType(Scrollable);
    var extent = 0.0;
    var before = 0.0;
    if (sc.evaluate().isNotEmpty) {
      try {
        final st = t.state<ScrollableState>(sc.first);
        extent = st.position.maxScrollExtent;
        before = st.position.pixels;
      } catch (_) {
        extent = -1;
      }
    }
    debugPrint('SCROLL extent=$extent before=$before');
    if (extent == 0) {
      // The content genuinely fits on this device. That is the only honest
      // reason to have no scroll screen, and it is recorded rather than left
      // to look like a walker that stopped walking.
      debugPrint('NA scroll: no scroll extent on this device');
      manifestLines.add('- scroll#0 not-applicable:no-scroll-extent');
      File('$dirPath/manifest.txt')
          .writeAsStringSync('${manifestLines.join('\n')}\n');
    } else if (extent < 0) {
      throw StateError('the capture could not read the scroll position on this device, so it '
          'cannot say whether this screen scrolls');
    } else if (n < 9) {
      await t.drag(sc.first, const Offset(0, -420));
      await pumpFor(t, 1500);
      var after = before;
      try {
        after = t.state<ScrollableState>(find.byType(Scrollable).first).position.pixels;
      } catch (_) {}
      debugPrint('SCROLL extent=$extent before=$before after=$after');
      if (after == before) {
        throw StateError('the scroll drag did not move the scrollable: extent=$extent '
            'before=$before after=$after; the walker never scrolled, so this is a walker '
            'defect and not a screen this device cannot produce');
      }
      if (!await shotScreen('scroll')) {
        throw StateError('the scrollable moved from $before to $after but the frame is '
            'identical to one already taken; a pinned header or a stuck scrollable');
      }
    }
    if (n < 9) {
      // Pre-state: shell, offset zero. The call-to-action sits above the fold.
      await homeToTop(t, home);
      final cta = ctaButton(t);
      if (cta != null) {
        debugPrint('STEP cta');
        final before = stackTop(t);
        await t.tapAt(cta);
        await pumpFor(t, 3000);
        final why = arrivalReason(before, stackTop(t));
        if (why != null) {
          debugPrint('ARRIVED $why');
          await shotScreen('cta');
        } else {
          _gap(dirPath, 'cta', 'the call-to-action tap pushed no route (the stack top did not change: $why)');
        }
      }
    }
    if (n < 9) {
      // Pre-state: shell, offset zero, so a row tap starts from a list and a pushed
      // route is unambiguous.
      await homeToTop(t, home);
      final row = midRow(t);
      if (row != null) {
        debugPrint('STEP row');
        final before = stackTop(t);
        await t.tapAt(row);
        await pumpFor(t, 2500);
        final why = arrivalReason(before, stackTop(t));
        if (why != null) {
          debugPrint('ARRIVED $why');
          await shotScreen('detail');
        } else {
          _gap(dirPath, 'detail', 'the mid-list row pushed no route (the stack top did not change: $why)');
        }
      }
    }

    // Leave the app on its shell, then prove the frames are on disk and exit. The
    // walk ending on a pushed route leaves flutter_test waiting for the app, and on
    // some apps that wait never returns: two passes finished their walk and the job
    // still died at its limit. Every frame is written by then, so the capture ends
    // here, and only after the manifest and the files agree.
    for (var i = 0; i < 4 && navTargets(t).length < 2; i++) {
      await t.binding.handlePopRoute();
      await pumpFor(t, 800);
    }
    final rows = File('$dirPath/manifest.txt')
        .readAsLinesSync()
        .where((l) => l.trim().isNotEmpty && !l.startsWith('-'))
        .toList();
    final missing = rows
        .map((l) => l.split(' ').first)
        .where((p) => !File(p).existsSync() || File(p).lengthSync() == 0)
        .toList();
    if (missing.isNotEmpty || rows.length != n) {
      throw StateError('the capture took $n frames but ${rows.length} manifest rows '
          'name ${missing.length} missing or empty files: ${missing.join(", ")}');
    }
    debugPrint('FLUSH ok frames=$n');
    // No exit here. `exit(0)` inside the body ends the process before the test
    // reporter sees the test finish, and the runner then prints "No tests were
    // found. 0 tests passed" and fails the job even though every frame is on
    // disk. Run 48537418126 finished its body and reported one passing test six
    // seconds later, so the body is allowed to end on its own; the job's alarm
    // still bounds a walk that never returns.
  });
}
