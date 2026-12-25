import 'package:intl/intl.dart';

/// Single source of truth for all monetary formatting and conversions.
/// All monetary values in Foodie are stored and manipulated as integer KOBO (1 NGN = 100 kobo).
class MoneyFormatter {
  MoneyFormatter._();

  static final NumberFormat _currencyFormat = NumberFormat.currency(
    symbol: '₦',
    decimalDigits: 2,
    customPattern: '¤#,##0.00',
  );

  static final NumberFormat _compactCurrencyFormat = NumberFormat.currency(
    symbol: '₦',
    decimalDigits: 0,
    customPattern: '¤#,##0',
  );

  /// Formats an integer amount in kobo to a display string (e.g. 150050 kobo -> "₦1,500.50").
  /// If [trimZeroDecimals] is true and kobo has no fraction (kobo % 100 == 0), returns e.g. "₦1,500".
  static String formatKobo(
    int kobo, {
    bool showSymbol = true,
    bool trimZeroDecimals = false,
  }) {
    final double naira = kobo / 100.0;
    if (trimZeroDecimals && kobo % 100 == 0) {
      final formatted = _compactCurrencyFormat.format(naira);
      return showSymbol ? formatted : formatted.replaceAll('₦', '').trim();
    }
    final formatted = _currencyFormat.format(naira);
    return showSymbol ? formatted : formatted.replaceAll('₦', '').trim();
  }

  /// Converts a naira double amount to integer kobo safely.
  static int nairaToKobo(double naira) {
    return (naira * 100).round();
  }

  /// Converts an integer kobo amount to a naira double.
  static double koboToNaira(int kobo) {
    return kobo / 100.0;
  }
}
