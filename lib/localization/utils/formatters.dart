import 'package:intl/intl.dart';

/// Simple locale formatters
class LocaleFormatters {
  /// Get currency formatter for locale
  static NumberFormat getCurrencyFormatter(String localeCode) {
    return NumberFormat.currency(
      locale: localeCode,
      symbol: '₹',
      decimalDigits: 0,
    );
  }
  
  /// Get date formatter for locale
  static DateFormat getDateFormatter(String localeCode) {
    return DateFormat.yMMMd(localeCode);
  }
  
  /// Format compact currency (1K, 1L, 1Cr)
  static String formatCompactCurrency(double amount, String localeCode) {
    if (amount >= 10000000) {
      return '${(amount / 10000000).toStringAsFixed(1)} Cr';
    } else if (amount >= 100000) {
      return '${(amount / 100000).toStringAsFixed(1)} L';
    } else if (amount >= 1000) {
      return '${(amount / 1000).toStringAsFixed(1)} K';
    }
    
    return getCurrencyFormatter(localeCode).format(amount);
  }
  
  /// Get compact number format
  static String formatCompactNumber(num value, String localeCode) {
    if (value >= 10000000) {
      return '${(value / 10000000).toStringAsFixed(1)}Cr';
    } else if (value >= 100000) {
      return '${(value / 100000).toStringAsFixed(1)}L';
    } else if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}K';
    }
    
    return NumberFormat.decimalPattern(localeCode).format(value);
  }
}