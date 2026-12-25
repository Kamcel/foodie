import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foodie_core/foodie_core.dart';
import 'package:foodie_rider/features/auth/presentation/providers/rider_auth_provider.dart';
import 'package:foodie_rider/features/deliveries/data/rider_delivery_models.dart';
import 'package:foodie_rider/features/deliveries/presentation/providers/rider_deliveries_provider.dart';
import 'package:url_launcher/url_launcher.dart';

class RiderHomeScreen extends ConsumerStatefulWidget {
  const RiderHomeScreen({super.key});

  @override
  ConsumerState<RiderHomeScreen> createState() => _RiderHomeScreenState();
}

class _RiderHomeScreenState extends ConsumerState<RiderHomeScreen> {
  Future<void> _openMaps(String query) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(query)}',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _callPhone(String phone) async {
    if (phone.isEmpty) return;
    await launchUrl(Uri.parse('tel:$phone'));
  }

  Future<void> _runAction(Future<void> Function() fn) async {
    try {
      await fn();
    } catch (e) {
      if (!mounted) return;
      AppSnackbar.show(
        context,
        message: e.toString().replaceFirst('Exception: ', ''),
        type: SnackbarType.error,
      );
    }
  }

  Future<void> _showPinDialog(ActiveDelivery delivery) async {
    final pinCtrl = TextEditingController();
    final pin = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Delivery PIN'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (delivery.isCod) ...[
              Text(
                'Collect Cash on Delivery: ${MoneyFormatter.formatKobo(delivery.totalKobo)}',
                style: TextStyle(
                  color: Theme.of(ctx).colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: AppDimensions.spaceSM),
            ],
            TextField(
              controller: pinCtrl,
              keyboardType: TextInputType.number,
              maxLength: 4,
              decoration: const InputDecoration(
                labelText: '4-Digit Customer PIN',
                hintText: 'e.g. 4829',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, pinCtrl.text.trim()),
            child: const Text('Complete Delivery'),
          ),
        ],
      ),
    );
    pinCtrl.dispose();
    if (pin == null || pin.length != 4 || !mounted) return;
    await _runAction(
      () => ref
          .read(riderDeliveriesProvider.notifier)
          .completeDelivery(delivery.orderId, pin),
    );
  }

  Future<void> _showFailureDialog(ActiveDelivery delivery) async {
    final reasonCtrl = TextEditingController(text: 'Customer unreachable');
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Report Delivery Issue'),
        content: TextField(
          controller: reasonCtrl,
          decoration: const InputDecoration(labelText: 'Reason'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, reasonCtrl.text.trim()),
            child: const Text('Flag for Admin'),
          ),
        ],
      ),
    );
    reasonCtrl.dispose();
    if (reason == null || reason.isEmpty || !mounted) return;
    await _runAction(
      () => ref
          .read(riderDeliveriesProvider.notifier)
          .reportDeliveryFailed(delivery.orderId, reason),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(riderAuthProvider);
    final session = auth.session;
    final deliveriesState = ref.watch(riderDeliveriesProvider);
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(session?.isOnline == true ? 'Online • Offers' : 'Offline'),
        actions: [
          if (session != null)
            Row(
              children: [
                Text(session.isOnline ? 'Online' : 'Offline'),
                Switch(
                  value: session.isOnline,
                  onChanged: (v) =>
                      ref.read(riderAuthProvider.notifier).toggleOnline(v),
                ),
              ],
            ),
        ],
      ),
      body: LseeContainer(
        status: deliveriesState.status,
        emptyTitle: session?.isOnline == true
            ? 'No delivery offers nearby right now'
            : 'Go online to receive delivery offers',
        emptySubtitle:
            'New ready and preparing orders will appear here automatically.',
        emptyIcon: Icons.delivery_dining_outlined,
        errorMessage: deliveriesState.errorMessage,
        onRetry: () => ref.read(riderDeliveriesProvider.notifier).refresh(),
        child: deliveriesState.activeDelivery != null
            ? _buildActiveDeliveryView(deliveriesState.activeDelivery!, colors)
            : RefreshIndicator(
                onRefresh: () =>
                    ref.read(riderDeliveriesProvider.notifier).refresh(),
                child: ListView.separated(
                  padding: const EdgeInsets.all(AppDimensions.spaceMD),
                  itemCount: deliveriesState.offers.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppDimensions.spaceSM),
                  itemBuilder: (_, i) {
                    final offer = deliveriesState.offers[i];
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppDimensions.spaceMD),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    offer.restaurantName,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                ),
                                MoneyText(
                                  kobo: offer.riderEarningKobo,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(
                                        color: colors.primary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text('Pickup: ${offer.restaurantAddress}'),
                            Text(
                              'Drop-off Area: ${offer.deliveryArea} • ${offer.estimatedDistanceKm.toStringAsFixed(1)} km',
                            ),
                            const SizedBox(height: AppDimensions.spaceSM),
                            AppButton(
                              label: 'Accept Delivery',
                              onPressed: session?.isOnline == true
                                  ? () => _runAction(
                                        () => ref
                                            .read(riderDeliveriesProvider
                                                .notifier)
                                            .claimOrder(offer.orderId),
                                      )
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
      ),
    );
  }

  Widget _buildActiveDeliveryView(
    ActiveDelivery delivery,
    ColorScheme colors,
  ) {
    return ListView(
      padding: const EdgeInsets.all(AppDimensions.spaceMD),
      children: [
        Card(
          color: colors.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(AppDimensions.spaceMD),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Active Delivery • ${delivery.orderNumber}',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text('Status: ${delivery.status.toUpperCase()}'),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Text('Your Earning: '),
                    MoneyText(
                      kobo: delivery.riderEarningKobo,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                if (delivery.isCod) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Text('COD to Collect: '),
                      MoneyText(
                        kobo: delivery.totalKobo,
                        style: TextStyle(
                          color: colors.error,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: AppDimensions.spaceMD),
        Card(
          child: ListTile(
            leading: const Icon(Icons.storefront),
            title: Text(delivery.restaurantName),
            subtitle: Text(delivery.restaurantAddress),
            trailing: IconButton(
              icon: const Icon(Icons.directions),
              onPressed: () => _openMaps(delivery.restaurantAddress),
            ),
          ),
        ),
        const SizedBox(height: AppDimensions.spaceSM),
        Card(
          child: ListTile(
            leading: const Icon(Icons.person_pin_circle),
            title: Text(delivery.recipientName),
            subtitle: Text(
              '${delivery.street}, ${delivery.city}'
              '${delivery.deliveryInstructions != null ? '\nNote: ${delivery.deliveryInstructions}' : ''}',
            ),
            trailing: Wrap(
              children: [
                IconButton(
                  icon: const Icon(Icons.phone),
                  onPressed: () => _callPhone(delivery.recipientPhone),
                ),
                IconButton(
                  icon: const Icon(Icons.directions),
                  onPressed: () =>
                      _openMaps('${delivery.street}, ${delivery.city}'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppDimensions.spaceLG),
        if (!delivery.isPickedUp) ...[
          AppButton(
            label: delivery.isReadyForPickup
                ? 'Confirm Pickup'
                : 'Waiting for Kitchen (${delivery.status})',
            isEnabled: delivery.isReadyForPickup,
            onPressed: delivery.isReadyForPickup
                ? () => _runAction(
                      () => ref
                          .read(riderDeliveriesProvider.notifier)
                          .confirmPickup(delivery.orderId),
                    )
                : null,
          ),
          const SizedBox(height: AppDimensions.spaceSM),
          OutlinedButton(
            onPressed: () => _runAction(
              () => ref
                  .read(riderDeliveriesProvider.notifier)
                  .unassignRider(delivery.orderId, 'Courier unassigned'),
            ),
            child: const Text('Release Delivery'),
          ),
        ] else ...[
          AppButton(
            label: 'Complete Delivery (Enter 4-Digit PIN)',
            onPressed: () => _showPinDialog(delivery),
          ),
          const SizedBox(height: AppDimensions.spaceSM),
          OutlinedButton(
            onPressed: () => _showFailureDialog(delivery),
            child: const Text('Customer Unreachable / Report Issue'),
          ),
        ],
      ],
    );
  }
}
