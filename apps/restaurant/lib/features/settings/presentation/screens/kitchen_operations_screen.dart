import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foodie_core/foodie_core.dart';
import 'package:foodie_restaurant/features/auth/presentation/providers/staff_auth_provider.dart';
import 'package:foodie_restaurant/features/orders/presentation/providers/kitchen_orders_provider.dart';

class KitchenOperationsScreen extends ConsumerStatefulWidget {
  const KitchenOperationsScreen({super.key});

  @override
  ConsumerState<KitchenOperationsScreen> createState() =>
      _KitchenOperationsScreenState();
}

class _KitchenOperationsScreenState
    extends ConsumerState<KitchenOperationsScreen> {
  List<Map<String, dynamic>> _payouts = const [];

  @override
  void initState() {
    super.initState();
    _loadPayouts();
  }

  Future<void> _loadPayouts() async {
    if (!FoodieSupabase.isInitialized || !FoodieSupabase.isAuthenticated) return;
    final uid = FoodieSupabase.currentUserId;
    if (uid == null) return;
    try {
      final rows = await FoodieSupabase.client
          .from('payouts')
          .select()
          .eq('recipient_id', uid)
          .order('created_at', ascending: false)
          .limit(20);
      if (mounted) {
        setState(() {
          _payouts = (rows as List<dynamic>).whereType<Map<String, dynamic>>().toList();
        });
      }
    } catch (_) {}
  }

  Future<void> _updateRestaurantFlag(
    String restaurantId,
    Map<String, dynamic> patch,
  ) async {
    try {
      await FoodieSupabase.client
          .from('restaurants')
          .update(patch)
          .eq('id', restaurantId);
      ref.read(staffAuthProvider.notifier).updateCurrentRestaurantFlags(
            isOpen: patch['is_open'] as bool?,
            isBusy: patch['is_busy'] as bool?,
            acceptsCod: patch['accepts_cod'] as bool?,
          );
    } catch (e) {
      if (!mounted) return;
      AppSnackbar.show(context, message: e.toString(), type: SnackbarType.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(staffAuthProvider);
    final ordersState = ref.watch(kitchenOrdersProvider);
    final restaurant = auth.currentRestaurant;
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    if (restaurant == null) {
      return const Scaffold(body: Center(child: Text('No restaurant selected')));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Kitchen Summary & Settings')),
      body: ListView(
        padding: const EdgeInsets.all(AppDimensions.spaceMD),
        children: [
          // ── Daily Summary ──────────────────────────────────────────────
          Card(
            color: colors.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(AppDimensions.spaceMD),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Today's Delivered", style: textTheme.labelMedium),
                        Text(
                          '${ordersState.todayDeliveredCount} orders',
                          style: textTheme.headlineMedium,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text("Today's Net Revenue", style: textTheme.labelMedium),
                        MoneyText(
                          kobo: ordersState.todayRevenueKobo,
                          style: textTheme.headlineMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.spaceMD),

          // ── Restaurant Switcher ────────────────────────────────────────
          if ((auth.session?.restaurants.length ?? 0) > 1) ...[
            Text('Switch Restaurant', style: textTheme.titleMedium),
            const SizedBox(height: AppDimensions.spaceXS),
            DropdownButtonFormField<String>(
              initialValue: restaurant.id,
              items: auth.session!.restaurants
                  .map((r) => DropdownMenuItem(value: r.id, child: Text(r.name)))
                  .toList(),
              onChanged: (id) {
                if (id != null) {
                  ref.read(staffAuthProvider.notifier).switchRestaurant(id);
                }
              },
            ),
            const SizedBox(height: AppDimensions.spaceMD),
          ],

          // ── Operational Toggles ────────────────────────────────────────
          Text('Operational Controls', style: textTheme.titleMedium),
          SwitchListTile(
            title: const Text('Restaurant Open'),
            subtitle: const Text('Accepting new customer orders'),
            value: restaurant.isOpen,
            onChanged: (v) =>
                _updateRestaurantFlag(restaurant.id, {'is_open': v}),
          ),
          SwitchListTile(
            title: const Text('Busy Mode'),
            subtitle: const Text('Signals higher prep time in discovery'),
            value: restaurant.isBusy,
            onChanged: (v) =>
                _updateRestaurantFlag(restaurant.id, {'is_busy': v}),
          ),
          SwitchListTile(
            title: const Text('Accept Cash on Delivery'),
            value: restaurant.acceptsCod,
            onChanged: (v) =>
                _updateRestaurantFlag(restaurant.id, {'accepts_cod': v}),
          ),
          const Divider(height: AppDimensions.spaceLG),

          // ── Read-Only Payouts ──────────────────────────────────────────
          Text('Recent Payouts', style: textTheme.titleMedium),
          const SizedBox(height: AppDimensions.spaceXS),
          if (_payouts.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppDimensions.spaceSM),
              child: Text('No payouts recorded yet.'),
            )
          else
            ..._payouts.map(
              (p) => ListTile(
                title: MoneyText(
                  kobo: (p['amount_kobo'] as num?)?.toInt() ?? 0,
                ),
                subtitle: Text('Ref: ${p['reference']} • ${p['status']}'),
              ),
            ),
          const Divider(height: AppDimensions.spaceLG),

          // ── Order History ──────────────────────────────────────────────
          Text('Order History (${ordersState.pastOrders.length})',
              style: textTheme.titleMedium),
          ...ordersState.pastOrders.take(15).map(
                (o) => ListTile(
                  title: Text(o.orderNumber),
                  subtitle: Text(
                    '${o.status.toUpperCase()} • ${DateFormatter.formatLocalDateTime(o.createdAt)}',
                  ),
                  trailing: MoneyText(kobo: o.restaurantNetKobo),
                ),
              ),
          const SizedBox(height: AppDimensions.spaceLG),
          OutlinedButton.icon(
            onPressed: () => ref.read(staffAuthProvider.notifier).logout(),
            icon: const Icon(Icons.logout),
            label: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }
}
