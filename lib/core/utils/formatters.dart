import 'package:intl/intl.dart';

/// Date, currency and size formatting helpers.
class Formatters {
  Formatters._();

  /// Thai baht price with two decimals, e.g. `฿38.19`.
  static String price(double value) => '฿${value.toStringAsFixed(2)}';

  /// Signed price difference, e.g. `+0.70` or `-0.70`.
  static String signedPrice(double value) {
    final sign = value > 0 ? '+' : '';
    return '$sign${value.toStringAsFixed(2)}';
  }

  static String dateTime(DateTime value, bool thai) {
    final locale = thai ? 'th' : 'en';
    return DateFormat('d MMM yyyy, HH:mm', locale).format(value);
  }

  static String date(DateTime value, bool thai) {
    final locale = thai ? 'th' : 'en';
    return DateFormat('d MMM yyyy', locale).format(value);
  }

  static String shortDate(DateTime value) => DateFormat('dd/MM').format(value);

  static String monthYear(DateTime value, bool thai) {
    final locale = thai ? 'th' : 'en';
    return DateFormat('MMM yy', locale).format(value);
  }

  static String bytes(int value) {
    if (value < 1024) return '$value B';
    return '${(value / 1024).toStringAsFixed(1)} KB';
  }
}
