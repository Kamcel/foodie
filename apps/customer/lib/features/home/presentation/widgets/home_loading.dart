import 'package:flutter/material.dart';
import 'package:foodie/core/theme/app_dimensions.dart';

/// Skeleton placeholder for the Home screen while loading.
class HomeLoading extends StatelessWidget {
  const HomeLoading({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final boxColor = colors.surfaceContainerHighest.withValues(alpha: 0.55);

    return ListView(
      padding: const EdgeInsets.all(AppDimensions.spaceMD),
      children: [
        Container(
          height: 52,
          decoration: BoxDecoration(
            color: boxColor,
            borderRadius: BorderRadius.circular(AppDimensions.radiusMD),
          ),
        ),
        const SizedBox(height: AppDimensions.spaceMD),
        Container(
          height: 48,
          decoration: BoxDecoration(
            color: boxColor,
            borderRadius: BorderRadius.circular(AppDimensions.radiusXL),
          ),
        ),
        const SizedBox(height: AppDimensions.spaceMD),
        Container(
          height: 150,
          decoration: BoxDecoration(
            color: boxColor,
            borderRadius: BorderRadius.circular(AppDimensions.radiusMD),
          ),
        ),
        const SizedBox(height: AppDimensions.spaceLG),
        Row(
          children: List.generate(
            4,
            (i) => Expanded(
              child: Container(
                height: 76,
                margin: EdgeInsets.only(right: i < 3 ? AppDimensions.spaceSM : 0),
                decoration: BoxDecoration(
                  color: boxColor,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMD),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppDimensions.spaceLG),
        ...List.generate(
          3,
          (_) => Container(
            height: 200,
            margin: const EdgeInsets.only(bottom: AppDimensions.spaceMD),
            decoration: BoxDecoration(
              color: boxColor,
              borderRadius: BorderRadius.circular(AppDimensions.radiusMD),
            ),
          ),
        ),
      ],
    );
  }
}
