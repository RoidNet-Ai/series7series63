import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('no ad-free claims in app strings, store listing or README', () {
    final bad = RegExp(
      r'remove ads|remove the ads|removes the ads|ad-free|ad free|without ads|no ads|hide the banner|'
      r'إزالة الإعلانات|يزيل الإعلانات|بدون إعلانات|بلا إعلانات|إخفاء الإعلانات|'
      r'sin anuncios|quitar anuncios|eliminar anuncios|'
      r'reklamsız|reklamları kaldır|reklam yok',
      caseSensitive: false,
    );
    final files = <File>[File('README.md')];
    for (final d in ['lib', 'store']) {
      for (final f in Directory(d).listSync(recursive: true)) {
        if (f is File &&
            RegExp(r'\.(dart|txt|md|json|yaml)$').hasMatch(f.path) &&
            !f.path.endsWith('no_adfree_claims_test.dart')) {
          files.add(f);
        }
      }
    }
    for (final f in files) {
      final text = f.readAsStringSync();
      expect(bad.hasMatch(text), isFalse, reason: 'ad-free claim in ${f.path}');
    }
  });
}
