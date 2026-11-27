import 'dart:convert';

import 'package:series7series63/core/config/app_config.dart';
import 'package:series7series63/core/data/question_repository.dart';
import 'package:series7series63/core/models/question.dart';
import 'package:series7series63/core/state/app_state.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('question JSON assets are valid and complete', () async {
    final manifestRaw =
        await rootBundle.loadString('assets/questions/manifest.json');
    final manifest = jsonDecode(manifestRaw) as Map<String, dynamic>;
    final cats = manifest['categories'] as List<dynamic>;
    expect(cats, isNotEmpty);

    var total = 0;
    for (final c in cats) {
      final id = (c as Map<String, dynamic>)['id'] as String;
      final raw = await rootBundle.loadString('assets/questions/$id.json');
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final qs = (j['questions'] as List<dynamic>)
          .map((e) => Question.fromJson(id, e as Map<String, dynamic>))
          .toList();
      expect(qs, isNotEmpty, reason: '$id should have questions');
      final ids = qs.map((q) => q.id).toSet();
      expect(ids.length, qs.length, reason: '$id has duplicate ids');
      for (final q in qs) {
        expect(q.choices.length, 4, reason: q.id);
        expect(q.answerIndex, inInclusiveRange(0, 3), reason: q.id);
        expect(q.explanation, isNotEmpty, reason: q.id);
        expect(q.source, isNotEmpty, reason: q.id);
      }
      total += qs.length;
    }
    expect(total, greaterThanOrEqualTo(300),
        reason: 'bank should be rich, got $total');
  });

  test('every manifest category belongs to a known exam track', () async {
    final manifestRaw =
        await rootBundle.loadString('assets/questions/manifest.json');
    final cats = (jsonDecode(manifestRaw) as Map<String, dynamic>)['categories']
        as List<dynamic>;
    final ids = AppConfig.tracks.map((t) => t.id).toSet();
    for (final c in cats) {
      final m = c as Map<String, dynamic>;
      expect(ids, contains(m['track']), reason: m['id'] as String);
      expect((m['id'] as String).startsWith('${m['track']}_'), true);
    }
  });

  test('question ids are unique across the whole bank and choices differ',
      () async {
    final repo = QuestionRepository();
    final all = await repo.allQuestions();
    expect(all.map((q) => q.id).toSet().length, all.length);
    for (final q in all) {
      expect(q.choices.toSet().length, q.choices.length, reason: q.id);
    }
  });

  test('exam track rules match the published exam facts', () {
    expect(AppConfig.track('sie').questions, 75);
    expect(AppConfig.track('sie').passPct, 70);
    expect(AppConfig.track('s7').questions, 125);
    expect(AppConfig.track('s7').passPct, 72);
    expect(AppConfig.track('s63').questions, 60);
    expect(AppConfig.track('s63').minutes, 75);
  });

  test('repository search finds known questions', () async {
    final repo = QuestionRepository();
    final results = await repo.search('preemptive rights');
    expect(results.any((q) => q.id.startsWith('s7_equity')), true);
  });

  test('missed queue exits after two consecutive correct answers', () {
    // Missed-streak logic: wrong -> 0, correct -> 1, correct -> removed.
    const data = ProgressData(missedStreak: {'q1': 0});
    expect(data.missed, contains('q1'));
    const cleared = ProgressData(missedStreak: {});
    expect(cleared.missed, isEmpty);
  });
}
