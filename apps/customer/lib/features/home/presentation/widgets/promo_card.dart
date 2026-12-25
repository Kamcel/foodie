import 'package:flutter/material.dart';
import 'package:foodie/core/theme/app_dimensions.dart';
import 'package:foodie/features/restaurant/data/services/restaurant_services.dart';

class PromoCard extends StatelessWidget {
  final PromoBanner? promo;
  final VoidCallback? onTap;

  const PromoCard({super.key, this.promo, this.onTap});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final title = promo?.title ?? 'Get 10% off your first order!';
    final subtitle = promo?.subtitle ?? 'Use code WELCOME10 at checkout';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.primary,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMD),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.spaceMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.titleLarge?.copyWith(
                color: colors.onPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppDimensions.spaceXXS),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(
                color: colors.onPrimary.withValues(alpha: 0.9),
              ),
            ),
            const SizedBox(height: AppDimensions.spaceSM),
            ElevatedButton(
              onPressed: onTap ?? () {},
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.onPrimary,
                foregroundColor: colors.primary,
                visualDensity: VisualDensity.compact,
              ),
              child: const Text('Claim offer'),
            ),
          ],
        ),
      ),
    );
  }
}
