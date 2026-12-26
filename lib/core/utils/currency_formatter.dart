import 'package:intl/intl.dart';

class CurrencyFormatter {
  /// Privacy mode toggle specific to the Overview screen.
  static bool overviewPrivacyMode = true;

  /// User-configurable decimal display and currency symbol (synced from VaultState).
  static bool showCents = true;
  static String currencyCode = 'USD';

  static const Map<String, String> currencySymbols = {
    'USD': '\$',
    'INR': '₹',
    'EUR': '€',
    'GBP': '£',
    'JPY': '¥',
  };

  static String get currencySymbol => currencySymbols[currencyCode] ?? '\$';

  static NumberFormat _cachedFormatter = _buildFormatter();
  static String _cachedCode = currencyCode;
  static bool _cachedShowCents = showCents;

  static NumberFormat _buildFormatter() => NumberFormat.currency(
        symbol: currencySymbol,
        decimalDigits: (showCents && currencyCode != 'JPY') ? 2 : 0,
      );

  static NumberFormat get _formatter {
    if (_cachedCode != currencyCode || _cachedShowCents != showCents) {
      _cachedCode = currencyCode;
      _cachedShowCents = showCents;
      _cachedFormatter = _buildFormatter();
    }
    return _cachedFormatter;
  }

  /// Formats cents to standard currency text ($XX.XX or -$XX.XX for negative).
  static String formatCents(
    int cents, {
    bool showSign = false,
    bool isPrivate = false,
    bool compact = false,
  }) {
    if (isPrivate) {
      return '$currencySymbol••••••';
    }
    final dollars = cents / 100.0;
    if (compact) {
      final abs = dollars.abs();
      final prefix = cents < 0 ? '-' : (showSign && cents > 0 ? '+' : '');
      if (abs >= 1000000) {
        return '$prefix$currencySymbol${(abs / 1000000).toStringAsFixed(1)}M';
      }
      if (abs >= 1000) {
        final k = abs / 1000;
        final str = k >= 10 ? k.toStringAsFixed(0) : k.toStringAsFixed(1);
        return '$prefix$currencySymbol${str}k';
      }
      return '$prefix$currencySymbol${abs.toStringAsFixed(0)}';
    }
    final formatted = _formatter.format(dollars.abs());
    if (cents < 0) return '-$formatted';
    if (showSign && cents > 0) return '+$formatted';
    return formatted;
  }
}
