// Contact-by-market guard (Muhammad, 2026-12-18; correction
// 2026-12-30 21:03). English/US UI leads with the support email
// (mailto), Arabic UI leads with the Syrian WhatsApp button carrying
// the development message, the number is never shown as text, no
// English development pitch anywhere, and the Turkish phone is the
// published store-contact/review phone in store scripts only, never
// in lib/UI.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  String read(String path) => File(path).readAsStringSync();

  final libFiles = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .toList();
  final libAll = libFiles.map((f) => f.readAsStringSync()).join('\n');
  final config = read('lib/core/config/app_config.dart');
  final settings = read('lib/features/settings/settings_page.dart');
  final strings = read('lib/core/l10n/strings.dart');

  test('English support email is wired first, Arabic WhatsApp kept', () {
    expect(config.contains("supportEmail = 'info@roidnet.com'"), isTrue,
        reason: 'support email missing from AppConfig');
    expect(config.contains('mailto:\$supportEmail'), isTrue,
        reason: 'getSupportEmailUrl must build a mailto link');
    expect(settings.contains('AppConfig.getSupportEmailUrl()'), isTrue,
        reason: 'settings must wire the support email button');
    expect(settings.contains("AppConfig.getWhatsappUrl("), isTrue,
        reason: 'settings must wire WhatsApp via getWhatsappUrl');
    expect(settings.indexOf('contactEmail'),
        lessThan(settings.indexOf('contactWhatsapp')),
        reason: 'email button must come before WhatsApp in settings');
    expect(settings.contains('isArabic'), isTrue,
        reason: 'contact order must follow UI language');
  });

  test('no English development pitch; Arabic message kept', () {
    for (final banned in [
      'inquire about custom app development',
      'Request a custom mobile app',
      'customAppPitch',
    ]) {
      expect(libAll.contains(banned), isFalse,
          reason: 'English development pitch present: $banned');
    }
    expect(
        config.contains(
            'أرغب في الاستفسار عن خدمات تطوير التطبيقات'),
        isTrue,
        reason: 'Arabic WhatsApp development message missing');
    expect(config.contains('Hello, I need help with the'), isTrue,
        reason: 'English WhatsApp must be an app-support message');
    expect(libAll.contains('ملاحظات تطبيق'), isFalse,
        reason: 'app-notes WhatsApp message is forbidden');
  });

  test('number only in AppConfig, never rendered as text', () {
    final number =
        RegExp(r"whatsappNumber = '([^']+)'").firstMatch(config)!.group(1)!;
    expect(number.startsWith('+963'), isTrue,
        reason: 'WhatsApp number must be the Syrian number from skills');
    final digits = number.replaceAll('+', '');
    for (final f in libFiles) {
      if (f.path.endsWith('app_config.dart')) continue;
      final src = f.readAsStringSync();
      expect(src.contains(digits), isFalse,
          reason: '${f.path} hardcodes the WhatsApp number');
    }
    expect(RegExp(r'Text\([^)]*(whatsappNumber|contactPhone)')
        .hasMatch(libAll), isFalse,
        reason: 'phone number rendered as text');
  });

  test('store/review scripts use Turkish phone, never in lib/UI', () {
    const storePhone = '+905510185488';
    final whatsapp =
        RegExp(r"whatsappNumber = '([^']+)'").firstMatch(config)!.group(1)!;
    expect(whatsapp.startsWith('+963'), isTrue,
        reason: 'in-app WhatsApp must stay the Syrian number');
    const allowed = {
      '.github/store_contact.py',
      'tools/ios/asc_review_notes.py',
    };
    for (final path in allowed) {
      final src = read(path);
      expect(src.contains(storePhone), isTrue,
          reason: '$path must use the Turkish published store/review '
              'phone (correction 2026-12-30 21:03)');
      expect(src.contains(whatsapp), isFalse,
          reason: '$path must not use the in-app Syrian WhatsApp '
              'number as the store phone');
    }
    final turkish = RegExp(r'\+90[\s\-]?5|9055\d|0090');
    for (final root in ['lib', 'tools', '.github']) {
      for (final f in Directory(root)
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) =>
              f.path.endsWith('.dart') ||
              f.path.endsWith('.py') ||
              f.path.endsWith('.yml') ||
              f.path.endsWith('.md'))) {
        if (allowed.contains(f.path)) continue;
        expect(turkish.hasMatch(f.readAsStringSync()), isFalse,
            reason: '${f.path} contains the Turkish store phone '
                'outside the store scripts (never lib/UI)');
      }
    }
  });

  test('contact strings use Latin digits only', () {
    for (final src in [config, settings]) {
      for (final rune in src.runes) {
        final eastern = (rune >= 0x0660 && rune <= 0x0669) ||
            (rune >= 0x06F0 && rune <= 0x06F9);
        expect(eastern, isFalse,
            reason: 'Arabic-Indic digit in contact code; use 0-9');
      }
    }
    expect(strings.contains("'contactEmail': 'Email support'"), isTrue);
  });
}
