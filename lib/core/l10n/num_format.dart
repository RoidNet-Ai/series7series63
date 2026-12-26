import 'package:intl/intl.dart';
import '../format.dart';

/// Numbers follow the reader's language: Turkish and Arabic write a decimal
/// comma, English writes a point. One place, so a price cannot be formatted two
/// ways in the same app.
String _localeOf(String lang) => lang == 'en' ? 'en' : 'tr';

/// An amount with [decimals] places, always showing them: 149.9 renders as
/// "149,90" in tr and ar, "149.90" in en.
String formatDecimal(String lang, num value, {int decimals = 2}) =>
    formatDecimalDigits(value, _localeOf(lang), decimals: decimals);
