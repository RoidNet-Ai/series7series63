import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('glossary has unique terms with definitions', () {
    final list = jsonDecode(File('assets/glossary/glossary.json').readAsStringSync()) as List;
    final seen = <String>{};
    for (final e in list) {
      expect((e['t'] as String).isNotEmpty, true);
      expect((e['d'] as String).length > 10, true);
      expect(seen.add(e['t'] as String), true);
    }
    expect(list.length, greaterThan(100));
  });
}
