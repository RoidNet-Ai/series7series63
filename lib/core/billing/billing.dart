import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../state/app_state.dart';

/// RevenueCat public SDK keys are passed at build time, for example
/// `--dart-define=RC_ANDROID_KEY=goog_xxx --dart-define=RC_IOS_KEY=appl_xxx`.
/// Without a key for the current platform billing stays off: nothing is
/// gated and no paywall is shown, so a build without keys never locks users.
class BillingConfig {
  BillingConfig._();

  static const String androidKey = String.fromEnvironment('RC_ANDROID_KEY');
  static const String iosKey = String.fromEnvironment('RC_IOS_KEY');

  /// Entitlement identifier configured in RevenueCat.
  static const String entitlement = 'pro';

  /// Offering identifier of the one-time welcome offer (optional).
  static const String welcomeOffering = 'welcome';

  static String get apiKey {
    if (kIsWeb) return '';
    return defaultTargetPlatform == TargetPlatform.iOS ? iosKey : androidKey;
  }

  /// Store product ids follow com.roidnet.series7series63.`<product>`. Matching is done
  /// with "contains" because Google appends the base plan to subscription ids.
  static const String pass1Day = 'pass_1day';
  static const String pass1Week = 'pass_1week';
  static const String pass1Month = 'pass_1month';
  static const String yearly = 'pro_yearly';
  static const String lifetime = 'pro_lifetime';

  /// Pass lengths in days. Passes are non-renewing. On iOS a non-renewing
  /// subscription has no store duration and RevenueCat never expires it, so
  /// the app computes expiry itself: purchase date + days.
  static const Map<String, int> passDays = {
    pass1Day: 1,
    pass1Week: 7,
    pass1Month: 30,
  };

  static int? daysFor(String productId) {
    for (final e in passDays.entries) {
      if (productId.contains(e.key)) return e.value;
    }
    return null;
  }
}

class BillingState {
  const BillingState({
    this.configured = false,
    this.pro = false,
    this.current,
    this.welcome,
    this.loading = false,
    this.error,
  });

  final bool configured;
  final bool pro;
  final Offering? current;
  final Offering? welcome;
  final bool loading;
  final String? error;

  /// True when free-tier limits and paywalls apply.
  bool get gating => configured && !pro;

  BillingState copyWith({
    bool? configured,
    bool? pro,
    Offering? current,
    Offering? welcome,
    bool? loading,
    String? error,
    bool clearError = false,
  }) =>
      BillingState(
        configured: configured ?? this.configured,
        pro: pro ?? this.pro,
        current: current ?? this.current,
        welcome: welcome ?? this.welcome,
        loading: loading ?? this.loading,
        error: clearError ? null : (error ?? this.error),
      );
}

class BillingNotifier extends Notifier<BillingState> {
  static const _proKey = 'pro_cached';
  static const _passKey = 'pass_expiry_ms';
  static const _lifeKey = 'lifetime_owned';
  static const _subKey = 'sub_entitled';

  @override
  BillingState build() {
    final prefs = ref.watch(prefsProvider);
    Future.microtask(_init);
    final lifetime = prefs.getBool(_lifeKey) ?? false;
    final sub = prefs.getBool(_subKey) ?? false;
    final pass = prefs.getInt(_passKey) ?? 0;
    final pro = lifetime ||
        sub ||
        pass > DateTime.now().millisecondsSinceEpoch;
    return BillingState(pro: pro);
  }

  Future<void> _init() async {
    final key = BillingConfig.apiKey;
    if (key.isEmpty) return;
    try {
      await Purchases.configure(PurchasesConfiguration(key));
      state = state.copyWith(configured: true);
      Purchases.addCustomerInfoUpdateListener(_apply);
      _apply(await Purchases.getCustomerInfo());
      await refreshOfferings();
    } catch (_) {
      state = state.copyWith(error: 'init');
    }
  }

  void _apply(CustomerInfo info) {
    final prefs = ref.read(prefsProvider);
    final now = DateTime.now();
    var lifetime = false;
    var sub = false;
    DateTime? passEnd;

    void addPass(String productId, String? date) {
      final days = BillingConfig.daysFor(productId);
      if (days == null || date == null) return;
      final bought = DateTime.tryParse(date);
      if (bought == null) return;
      final end = bought.add(Duration(days: days));
      if (passEnd == null || end.isAfter(passEnd!)) passEnd = end;
    }

    for (final t in info.nonSubscriptionTransactions) {
      if (t.productIdentifier.contains(BillingConfig.lifetime)) {
        lifetime = true;
      } else {
        addPass(t.productIdentifier, t.purchaseDate);
      }
    }
    final purchaseDates = info.allPurchaseDates;
    for (final id in info.allPurchasedProductIdentifiers) {
      if (id.contains(BillingConfig.lifetime)) lifetime = true;
      addPass(id, purchaseDates[id]);
    }
    for (final id in info.activeSubscriptions) {
      if (id.contains(BillingConfig.yearly)) sub = true;
    }
    // An active entitlement from any non-pass product also counts, so new
    // subscription products keep working. Pass products are decided only by
    // the local expiry above.
    final ent = info.entitlements.active[BillingConfig.entitlement];
    if (ent != null && BillingConfig.daysFor(ent.productIdentifier) == null) {
      sub = true;
    }

    prefs.setBool(_lifeKey, lifetime);
    prefs.setBool(_subKey, sub);
    if (passEnd != null) {
      prefs.setInt(_passKey, passEnd!.millisecondsSinceEpoch);
    }
    final passActive = passEnd != null && passEnd!.isAfter(now);
    final pro = lifetime || sub || passActive;
    prefs.setBool(_proKey, pro);
    state = state.copyWith(pro: pro);
    _expiryTimer?.cancel();
    if (!lifetime && !sub && passActive) {
      _expiryTimer = Timer(passEnd!.difference(now), () {
        state = state.copyWith(pro: false);
        prefs.setBool(_proKey, false);
      });
    }
  }

  Timer? _expiryTimer;

  Future<void> refreshOfferings() async {
    if (!state.configured) return;
    state = state.copyWith(loading: true, clearError: true);
    try {
      final offerings = await Purchases.getOfferings();
      state = state.copyWith(
        current: offerings.current,
        welcome: offerings.all[BillingConfig.welcomeOffering],
        loading: false,
      );
    } catch (_) {
      state = state.copyWith(loading: false, error: 'offerings');
    }
  }

  /// Returns true when the purchase unlocked pro.
  Future<bool> buy(Package package) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final result = await Purchases.purchase(PurchaseParams.package(package));
      _apply(result.customerInfo);
      state = state.copyWith(loading: false);
      return state.pro;
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      state = state.copyWith(
        loading: false,
        error: code == PurchasesErrorCode.purchaseCancelledError
            ? null
            : 'purchase',
      );
      return false;
    }
  }

  Future<bool> restore() async {
    if (!state.configured) return false;
    state = state.copyWith(loading: true, clearError: true);
    try {
      _apply(await Purchases.restorePurchases());
      state = state.copyWith(loading: false);
      return state.pro;
    } on PlatformException {
      state = state.copyWith(loading: false, error: 'restore');
      return false;
    }
  }
}

final billingProvider =
    NotifierProvider<BillingNotifier, BillingState>(BillingNotifier.new);
