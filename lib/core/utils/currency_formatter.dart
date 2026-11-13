import 'package:intl/intl.dart';

class CurrencyFormatter {
  static bool isPrivacyMode = true;

  static final NumberFormat _formatter = NumberFormat.currency(
    symbol: '\$',
    decimalDigits: 2,
  );

  static String formatCents(int cents, {bool showSign = false, bool? isPrivate}) {
    if (isPrivate ?? isPrivacyMode) {
      return '\$••••••';
    }
    final dollars = cents / 100.0;
    final formatted = _formatter.format(dollars.abs());
    if (showSign) {
      if (cents > 0) return '+$formatted';
      if (cents < 0) return '-$formatted';
    }
    return formatted;
  }
}
