import 'package:flutter_test/flutter_test.dart';
import 'package:series7series63/core/l10n/strings.dart';

void main() {
  test('dual after preposition uses oblique form', () {
    final ar = Strings('ar');
    final goal = ar.t('goalPlan', {'n': '5', 'total': '100', 'days': '2'});
    expect(goal.contains('يومين'), isTrue, reason: goal);
    expect(goal.contains('يومان'), isFalse, reason: goal);
    final streak = ar.t('homeStreak', {'n': '2'});
    expect(streak.contains('يومين'), isTrue, reason: streak);
  });
}
