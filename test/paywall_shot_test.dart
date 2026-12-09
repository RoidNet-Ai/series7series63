// PAYWALL_SHOT=1 flutter test test/paywall_shot_test.dart -> build/pw/paywall.png
// Renders the paywall with the spec prices (mocked offering) for App Store
// review reference. Skipped in the default test run.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:series7series63/core/billing/billing.dart';
import 'package:series7series63/core/state/app_state.dart';
import 'package:series7series63/core/theme/app_theme.dart';
import 'package:series7series63/features/paywall/paywall_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeBilling extends BillingNotifier {
  _FakeBilling(this._s);
  final BillingState _s;
  @override
  BillingState build() => _s;
}

Package _pkg(String id, double price, String ps, String cur) => Package(
      id,
      PackageType.custom,
      StoreProduct(id, 'd', id, price, ps, cur),
      PresentedOfferingContext('default', null, null),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'paywall shot',
    skip: Platform.environment['PAYWALL_SHOT'] == null,
    (tester) async {
      final sdk = Platform.environment['FLUTTER_ROOT']!;
      Future<ByteData> bytes(String n) async =>
          File('$sdk/bin/cache/artifacts/material_fonts/$n')
              .readAsBytesSync()
              .buffer
              .asByteData();
      Future<ByteData> f(String p) async =>
          File(p).readAsBytesSync().buffer.asByteData();
      // Mirror the repo's golden harness: register Roboto (what its
      // goldens use) plus the real Ubuntu assets.
      final roboto = FontLoader('Roboto')
        ..addFont(f('test/fonts/Roboto-Regular.ttf'));
      await roboto.load();
      final main = FontLoader('Ubuntu')
        ..addFont(f('assets/fonts/ubuntu/Ubuntu-Regular.ttf'))
        ..addFont(f('assets/fonts/ubuntu/Ubuntu-Bold.ttf'));
      await main.load();
      final alm = FontLoader('Almarai')
        ..addFont(f('assets/fonts/almarai/Almarai-Regular.ttf'))
        ..addFont(f('assets/fonts/almarai/Almarai-Bold.ttf'));
      await alm.load();
      final icons = FontLoader('MaterialIcons')..addFont(bytes('MaterialIcons-Regular.otf'));
      await icons.load();

      tester.view.physicalSize = const Size(1170, 3600);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({'locale': 'en'});
      final prefs = await SharedPreferences.getInstance();

      final offering = Offering('default', 'default', const <String, Object>{}, [
        _pkg('pro_weekly', 4.99, '\u00244.99', 'USD'),
        _pkg('pro_monthly', 9.99, '\u00249.99', 'USD'),
        _pkg('pro_yearly', 49.99, '\u002449.99', 'USD'),
        _pkg('pro_lifetime', 99.99, '\u002499.99', 'USD'),
      ]);
      final state = BillingState(configured: true, current: offering);

      final key = GlobalKey();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            prefsProvider.overrideWithValue(prefs),
            billingProvider.overrideWith(() => _FakeBilling(state)),
          ],
          child: RepaintBoundary(
            key: key,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: AppTheme.build(Brightness.light),
              home: const PaywallPage(
                  args: PaywallArgs(source: PaywallSource.settings)),
            ),
          ),
        ),
      );
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }
      await tester.runAsync(() async {
        final b =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final img = await b.toImage(pixelRatio: 2);
        final data = await img.toByteData(format: ui.ImageByteFormat.png);
        File('build/pw/paywall.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(data!.buffer.asUint8List());
      });
    },
  );
}
