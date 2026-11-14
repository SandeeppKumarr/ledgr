import 'package:intl/intl.dart';

class CurrencyFormatter {
  /// Privacy mode toggle specific to the Overview screen.
  static bool overviewPrivacyMode = true;

  static final NumberFormat _formatter = NumberFormat.currency(
    symbol: '\$',
    decimalDigits: 2,
  );

  /// Formats cents to standard currency text ($XX.XX or -$XX.XX for negative).
  ///
  /// Note: Global privacy hiding is strictly scoped to the Overview screen.
  /// All other screens/tabs always display the real formatted numbers.
  static String formatCents(
    int cents, {
    bool showSign = false,
    bool isPrivate = false,
  }) {
    if (isPrivate) {
      return '\$••••••';
    }
    final dollars = cents / 100.0;
    final formatted = _formatter.format(dollars.abs());
    if (cents < 0) return '-$formatted';
    if (showSign && cents > 0) return '+$formatted';
    return formatted;
  }
}
