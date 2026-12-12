import 'package:flutter_test/flutter_test.dart';
import 'package:series7series63/core/billing/billing.dart';

void main() {
  test('paid boundary holds even when RevenueCat never configured', () {
    // RC init failure / missing key: free share open, paid rest locked.
    expect(const BillingState(configured: false).gating, isTrue);
    expect(const BillingState(configured: true).gating, isTrue);
    expect(const BillingState(configured: false, pro: true).gating, isFalse);
    expect(const BillingState(configured: true, pro: true).gating, isFalse);
  });
}
