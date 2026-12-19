import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../config/app_config.dart';
import '../state/app_state.dart';

/// RevenueCat public SDK keys are passed at build time, for example
/// `--dart-define=RC_ANDROID_KEY=goog_xxx --dart-define=RC_IOS_KEY=appl_xxx`.
/// Without a key for the current platform billing stays off: nothing is
/// gated and no paywall is shown, so a build without keys never locks users.
/// A screenshot capture build opens the whole app, so the store images show the
/// real lessons, question banks and answered states instead of rows with a lock
/// on them. Only the capture workflow passes this define; a release build never
/// sets it, so shipped users are gated exactly as before.
const bool captureUnlocked =
    bool.fromEnvironment('SHOTS_UNLOCKED') && !kReleaseMode;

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
  /// Monthly and yearly are auto-renewing subscriptions; lifetime is a
  /// one-time purchase.
  static const String weekly = 'pro_weekly';
  static const String monthly = 'pro_monthly';
  static const String yearly = 'pro_yearly';
  static const String lifetime = 'pro_lifetime';
  static const String yearlyDiscount = 'pro_yrdisc';
  static const String lifetimeDiscount = 'pro_lifetime_discount';

  /// Unified store price points (USD, Play = Apple), reference only: the UI
  /// always shows the store price from the offering, never these values.
  /// Evidence: store/pricing-study-2026-12-12.md. Weekly $3.99, monthly
  /// $9.99, yearly $39.99, yearly welcome $29.99, lifetime $79.99,
  /// lifetime welcome $59.99.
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

  /// True when free-tier limits and paywalls apply. Deliberately independent
  /// of [configured]: if RevenueCat fails to initialise (offline, bad key,
  /// store error) the free 35% per bank stays open and the paid rest stays
  /// locked, instead of the whole bank opening for free.
  bool get gating => !captureUnlocked && AppConfig.iapEnabled && !pro;

  BillingState copyWith({
    bool? configured,
    bool? pro,
    Offering? current,
    Offering? welcome,
    bool? loading,
    String? error,
    bool clearError = false,
  }) => BillingState(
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
  static const _lifeKey = 'lifetime_owned';
  static const _subKey = 'sub_entitled';

  @override
  BillingState build() {
    final prefs = ref.watch(prefsProvider);
    Future.microtask(_init);
    final lifetime = prefs.getBool(_lifeKey) ?? false;
    final sub = prefs.getBool(_subKey) ?? false;
    final pro = lifetime || sub;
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
    var lifetime = false;
    var sub = false;

    for (final t in info.nonSubscriptionTransactions) {
      if (t.productIdentifier.contains(BillingConfig.lifetime)) lifetime = true;
    }
    for (final id in info.allPurchasedProductIdentifiers) {
      if (id.contains(BillingConfig.lifetime)) lifetime = true;
    }
    for (final id in info.activeSubscriptions) {
      if (id.contains(BillingConfig.weekly) ||
          id.contains(BillingConfig.monthly) ||
          id.contains(BillingConfig.yearly) ||
          id.contains(BillingConfig.yearlyDiscount)) {
        sub = true;
      }
    }
    // Any active entitlement also counts, so the store state stays the
    // source of truth for renewals, cancellations and expiry.
    if (info.entitlements.active[BillingConfig.entitlement] != null) sub = true;

    prefs.setBool(_lifeKey, lifetime);
    prefs.setBool(_subKey, sub);
    final pro = lifetime || sub;
    prefs.setBool(_proKey, pro);
    state = state.copyWith(pro: pro);
  }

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

final billingProvider = NotifierProvider<BillingNotifier, BillingState>(
  BillingNotifier.new,
);
