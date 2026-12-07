import 'package:flutter/material.dart';
import 'package:foodie_core/src/theme/app_dimensions.dart';

/// Shared selectable choice chip used across discovery filters and reviews.
class FoodieChip extends StatelessWidget {
  final String label;
  final Widget? icon;
  final bool isSelected;
  final ValueChanged<bool> onSelected;
  final bool compact;

  const FoodieChip({
    super.key,
    required this.label,
    this.icon,
    required this.isSelected,
    required this.onSelected,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.spaceXXS),
      child: ChoiceChip(
        label: Text(
          label,
          style: textTheme.bodyMedium?.copyWith(
            color: isSelected ? colors.onPrimary : colors.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
        avatar: icon,
        selected: isSelected,
        selectedColor: colors.primary,
        onSelected: onSelected,
        backgroundColor: colors.surfaceContainer,
        visualDensity: compact ? VisualDensity.compact : null,
        shape: compact
            ? RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDimensions.radiusSM),
              )
            : const StadiumBorder(),
        showCheckmark: false,
      ),
    );
  }
}
