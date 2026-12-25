import 'package:flutter/material.dart';
import 'package:foodie_core/src/utils/money_formatter.dart';

/// Displays an integer kobo amount formatted consistently in NGN (₦).
class MoneyText extends StatelessWidget {
  final int kobo;
  final TextStyle? style;
  final bool showDecimals;
  final String? prefix;

  const MoneyText({
    super.key,
    required this.kobo,
    this.style,
    this.showDecimals = false,
    this.prefix,
  });

  @override
  Widget build(BuildContext context) {
    final formatted = MoneyFormatter.formatKobo(
      kobo,
      trimZeroDecimals: !showDecimals,
    );
    return Text(
      prefix != null ? '$prefix$formatted' : formatted,
      style: style ?? Theme.of(context).textTheme.bodyMedium,
    );
  }
}
