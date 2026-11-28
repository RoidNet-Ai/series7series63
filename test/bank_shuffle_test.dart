import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('correct answer index is spread across positions', () {
    final counts = List<int>.filled(4, 0);
    var total = 0;
    for (final f in Directory('assets/questions').listSync()) {
      if (f is! File || f.path.endsWith('manifest.json')) continue;
      final data = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
      for (final q in data['questions'] as List) {
        counts[q['answer'] as int]++;
        total++;
      }
    }
    for (final c in counts) {
      expect(c / total, greaterThan(0.15));
      expect(c / total, lessThan(0.35));
    }
  });
}
