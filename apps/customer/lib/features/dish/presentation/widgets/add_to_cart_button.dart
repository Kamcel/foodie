import 'package:flutter/material.dart';
import 'package:foodie/core/utils/money_formatter.dart';

class AddToCartButton extends StatelessWidget {
  /// Total price in kobo
  final int priceKobo;
  final VoidCallback? onPressed;
  const AddToCartButton(
      {super.key, required this.onPressed, required this.priceKobo});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return ElevatedButton(
        style: ElevatedButton.styleFrom(
            backgroundColor: colors.primary,
            foregroundColor: colors.onPrimary,
            minimumSize: const Size(double.infinity, 48),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
        onPressed: onPressed,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Add to Cart',
              style: textTheme.titleMedium!.copyWith(color: colors.onPrimary),
            ),
            const SizedBox(
              width: 8,
            ),
            Text(
              MoneyFormatter.formatKobo(priceKobo),
              style: textTheme.titleMedium!.copyWith(color: colors.onPrimary),
            )
          ],
        ));
  }
}
