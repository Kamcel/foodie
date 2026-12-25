import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foodie_core/foodie_core.dart';
import 'package:foodie_restaurant/features/auth/presentation/providers/staff_auth_provider.dart';
import 'package:foodie_restaurant/features/orders/data/kitchen_order_models.dart';
import 'package:foodie_restaurant/features/orders/presentation/providers/kitchen_orders_provider.dart';

class LiveOrdersBoardScreen extends ConsumerStatefulWidget {
  const LiveOrdersBoardScreen({super.key});

  @override
  ConsumerState<LiveOrdersBoardScreen> createState() =>
      _LiveOrdersBoardScreenState();
}

class _LiveOrdersBoardScreenState extends ConsumerState<LiveOrdersBoardScreen>
    with WidgetsBindingObserver {
  StreamSubscription<List<ConnectivityResult>>? _connSub;
  bool _isOffline = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _connSub = Connectivity().onConnectivityChanged.listen((results) {
      final offline = results.every((r) => r == ConnectivityResult.none);
      if (mounted && offline != _isOffline) {
        setState(() => _isOffline = offline);
        if (!offline) {
          ref.read(kitchenOrdersProvider.notifier).refresh();
        }
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(kitchenOrdersProvider.notifier).refresh();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _connSub?.cancel();
    super.dispose();
  }

  Future<void> _showAcceptDialog(KitchenOrder order) async {
    int selectedMinutes = 25;
    final confirmed = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Accept ${order.orderNumber}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Select estimated prep time:'),
              const SizedBox(height: AppDimensions.spaceSM),
              Wrap(
                spacing: 8,
                children: [15, 25, 35, 45].map((m) {
                  return FoodieChip(
                    label: '$m min',
                    isSelected: selectedMinutes == m,
                    onSelected: (_) =>
                        setDialogState(() => selectedMinutes = m),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, selectedMinutes),
              child: const Text('Accept Order'),
            ),
          ],
        ),
      ),
    );
    if (confirmed == null || !mounted) return;
    await _runAction(
      () => ref
          .read(kitchenOrdersProvider.notifier)
          .acceptOrder(order.id, confirmed),
    );
  }

  Future<void> _showRejectDialog(KitchenOrder order) async {
    final controller = TextEditingController(text: 'Item out of stock');
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Reject ${order.orderNumber}?'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Reason (shown to customer)',
          ),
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
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (reason == null || reason.isEmpty || !mounted) return;
    await _runAction(
      () =>
          ref.read(kitchenOrdersProvider.notifier).rejectOrder(order.id, reason),
    );
  }

  Future<void> _runAction(Future<void> Function() fn) async {
    try {
      await fn();
    } catch (e) {
      if (!mounted) return;
      AppSnackbar.show(context, message: e.toString(), type: SnackbarType.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(staffAuthProvider);
    final ordersState = ref.watch(kitchenOrdersProvider);
    final colors = Theme.of(context).colorScheme;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(auth.currentRestaurant?.name ?? 'Live Orders'),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () =>
                  ref.read(kitchenOrdersProvider.notifier).refresh(),
            ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: 'New (${ordersState.newOrders.length})'),
              Tab(text: 'Preparing (${ordersState.preparingOrders.length})'),
              Tab(text: 'Ready (${ordersState.readyOrders.length})'),
            ],
          ),
        ),
        body: Column(
          children: [
            if (_isOffline)
              MaterialBanner(
                backgroundColor: colors.errorContainer,
                content: Text(
                  'Offline: reconnecting to live kitchen orders...',
                  style: TextStyle(color: colors.onErrorContainer),
                ),
                actions: [
                  TextButton(
                    onPressed: () =>
                        ref.read(kitchenOrdersProvider.notifier).refresh(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            Expanded(
              child: LseeContainer(
                status: ordersState.status,
                emptyTitle: 'No orders yet',
                emptySubtitle:
                    'New incoming orders will chime and appear here in real time.',
                emptyIcon: Icons.receipt_long_outlined,
                errorMessage: ordersState.errorMessage,
                onRetry: () =>
                    ref.read(kitchenOrdersProvider.notifier).refresh(),
                child: TabBarView(
                  children: [
                    _OrderList(
                      orders: ordersState.newOrders,
                      emptyText: 'No new incoming orders',
                      builder: (o) => _KitchenOrderCard(
                        order: o,
                        primaryLabel: 'Accept',
                        onPrimary: () => _showAcceptDialog(o),
                        secondaryLabel: 'Reject',
                        onSecondary: () => _showRejectDialog(o),
                      ),
                    ),
                    _OrderList(
                      orders: ordersState.preparingOrders,
                      emptyText: 'No orders currently preparing',
                      builder: (o) => _KitchenOrderCard(
                        order: o,
                        primaryLabel: o.status == 'accepted'
                            ? 'Start Preparing'
                            : 'Mark Ready',
                        onPrimary: () => _runAction(() {
                          final notifier =
                              ref.read(kitchenOrdersProvider.notifier);
                          return o.status == 'accepted'
                              ? notifier.markPreparing(o.id)
                              : notifier.markReady(o.id);
                        }),
                      ),
                    ),
                    _OrderList(
                      orders: ordersState.readyOrders,
                      emptyText: 'No orders waiting for pickup',
                      builder: (o) => _KitchenOrderCard(
                        order: o,
                        statusBadge: o.riderId != null
                            ? 'Courier Assigned'
                            : 'Awaiting Courier',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderList extends StatelessWidget {
  final List<KitchenOrder> orders;
  final String emptyText;
  final Widget Function(KitchenOrder) builder;

  const _OrderList({
    required this.orders,
    required this.emptyText,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return Center(child: Text(emptyText));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(AppDimensions.spaceMD),
      itemCount: orders.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.spaceSM),
      itemBuilder: (_, i) => builder(orders[i]),
    );
  }
}

class _KitchenOrderCard extends StatelessWidget {
  final KitchenOrder order;
  final String? primaryLabel;
  final VoidCallback? onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final String? statusBadge;

  const _KitchenOrderCard({
    required this.order,
    this.primaryLabel,
    this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
    this.statusBadge,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.spaceMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  order.orderNumber,
                  style: textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                MoneyText(
                  kobo: order.restaurantNetKobo,
                  style: textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${DateFormatter.formatLocalTime(order.createdAt)} • ${order.paymentMethod.toUpperCase()}',
              style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
            ),
            const Divider(height: AppDimensions.spaceMD),
            ...order.items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${item.quantity}x ${item.nameSnapshot}'),
                    MoneyText(kobo: item.totalPriceKobo),
                  ],
                ),
              ),
            ),
            if (statusBadge != null) ...[
              const SizedBox(height: AppDimensions.spaceSM),
              Chip(label: Text(statusBadge!)),
            ],
            if (primaryLabel != null || secondaryLabel != null) ...[
              const SizedBox(height: AppDimensions.spaceSM),
              Row(
                children: [
                  if (secondaryLabel != null) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: onSecondary,
                        child: Text(secondaryLabel!),
                      ),
                    ),
                    const SizedBox(width: AppDimensions.spaceSM),
                  ],
                  if (primaryLabel != null)
                    Expanded(
                      child: ElevatedButton(
                        onPressed: onPrimary,
                        child: Text(primaryLabel!),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
