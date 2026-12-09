import 'package:flutter_test/flutter_test.dart';
import 'package:series7series63/core/l10n/strings.dart';

void main() {
  final ar = Strings('ar');

  test('homeOfBank counts use the Arabic question forms', () {
    final one = ar.t('homeOfBank', {'done': '1', 'total': '1'});
    expect(one.contains('سؤال واحد'), isTrue, reason: one);
    final two = ar.t('homeOfBank', {'done': '2', 'total': '2'});
    expect(two.contains('سؤالين'), isTrue, reason: two);
    final few = ar.t('homeOfBank', {'done': '3', 'total': '10'});
    expect(few.contains('3 أسئلة'), isTrue, reason: few);
    expect(few.contains('10 أسئلة'), isTrue, reason: few);
    final many = ar.t('homeOfBank', {'done': '11', 'total': '40'});
    expect(many.contains('11 سؤالًا'), isTrue, reason: many);
    expect(many.contains('سؤالاً سؤال'), isFalse, reason: many);
  });
}
