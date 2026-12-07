import 'package:flutter/material.dart';
import 'package:foodie_core/src/theme/app_dimensions.dart';

/// Standardized LSEE (Loading, Success, Empty, Error) state wrapper.
/// Every data-driven screen in Customer, Restaurant, and Rider apps uses this
/// or a domain-specific LSEE widget following the same contract.
enum LseeStatus { loading, success, empty, error }

class LseeContainer extends StatelessWidget {
  final LseeStatus status;
  final Widget child;
  final Widget? loadingWidget;
  final String emptyTitle;
  final String? emptySubtitle;
  final IconData emptyIcon;
  final String? emptyActionLabel;
  final VoidCallback? onEmptyAction;
  final String? errorMessage;
  final VoidCallback? onRetry;

  const LseeContainer({
    super.key,
    required this.status,
    required this.child,
    this.loadingWidget,
    this.emptyTitle = 'Nothing here yet',
    this.emptySubtitle,
    this.emptyIcon = Icons.inbox_outlined,
    this.emptyActionLabel,
    this.onEmptyAction,
    this.errorMessage,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return switch (status) {
      LseeStatus.loading => loadingWidget ?? const _DefaultSkeleton(),
      LseeStatus.success => child,
      LseeStatus.empty => _DefaultEmpty(
          icon: emptyIcon,
          title: emptyTitle,
          subtitle: emptySubtitle,
          actionLabel: emptyActionLabel,
          onAction: onEmptyAction,
        ),
      LseeStatus.error => _DefaultError(
          message: errorMessage ?? 'Something went wrong. Please try again.',
          onRetry: onRetry,
        ),
    };
  }
}

class _DefaultSkeleton extends StatelessWidget {
  const _DefaultSkeleton();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListView.separated(
      padding: const EdgeInsets.all(AppDimensions.spaceMD),
      itemCount: 4,
      separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.spaceSM),
      itemBuilder: (_, _) => Container(
        height: 88,
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(AppDimensions.radiusMD),
        ),
      ),
    );
  }
}

class _DefaultEmpty extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _DefaultEmpty({
    required this.icon,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.spaceLG),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: colors.onSurfaceVariant),
            const SizedBox(height: AppDimensions.spaceMD),
            Text(title,
                style: textTheme.titleMedium, textAlign: TextAlign.center),
            if (subtitle != null) ...[
              const SizedBox(height: AppDimensions.spaceXS),
              Text(
                subtitle!,
                style: textTheme.bodyMedium
                    ?.copyWith(color: colors.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppDimensions.spaceMD),
              ElevatedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

class _DefaultError extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const _DefaultError({required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.spaceLG),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 56, color: colors.error),
            const SizedBox(height: AppDimensions.spaceMD),
            Text(
              message,
              style: textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: AppDimensions.spaceMD),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
