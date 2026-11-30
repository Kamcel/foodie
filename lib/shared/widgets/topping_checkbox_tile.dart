import 'package:flutter/material.dart';
import 'package:foodie/core/utils/money_formatter.dart';

/// Selectable customization/topping tile displaying an integer kobo surcharge.
class ToppingCheckboxTile extends StatelessWidget {
  final String name;

  /// Additional price in kobo (integer). Zero means free.
  final int priceKobo;
  final bool isSelected;
  final VoidCallback onTap;

  const ToppingCheckboxTile({
    super.key,
    required this.name,
    required this.priceKobo,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          children: [
            Expanded(child: Text(name)),
            Text(
              priceKobo > 0 ? '+${MoneyFormatter.formatKobo(priceKobo)}' : 'Free',
            ),
            const SizedBox(width: 16),
            Container(
              height: 22,
              width: 22,
              decoration: BoxDecoration(
                color: isSelected ? colors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: isSelected ? colors.primary : colors.outline,
                  width: 1.5,
                ),
              ),
              child: isSelected
                  ? Icon(Icons.check, size: 16, color: colors.onPrimary)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
