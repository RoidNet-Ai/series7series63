import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('correct answer is the strictly longest option in at most 45%', () {
    var longest = 0;
    var total = 0;
    for (final f in Directory('assets/questions').listSync()) {
      if (f is! File || f.path.endsWith('manifest.json')) continue;
      final data = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
      for (final q in data['questions'] as List) {
        final lens = (q['choices'] as List).map((c) => (c as String).length).toList();
        final best = lens.reduce((a, b) => a > b ? a : b);
        final ci = q['answer'] as int;
        if (lens[ci] == best && lens.where((l) => l == best).length == 1) longest++;
        total++;
      }
    }
    expect(longest / total, lessThanOrEqualTo(0.45));
  });
}
