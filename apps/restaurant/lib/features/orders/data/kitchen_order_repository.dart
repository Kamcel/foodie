import 'package:foodie_core/foodie_core.dart';
import 'package:foodie_restaurant/features/orders/data/kitchen_order_models.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class KitchenOrderRepository {
  Future<List<KitchenOrder>> fetchOrders(String restaurantId) async {
    if (!FoodieSupabase.isInitialized) return const [];

    final rows = await FoodieSupabase.client
        .from('orders')
        .select(
          'id, order_number, restaurant_id, rider_id, status, '
          'subtotal_kobo, restaurant_net_kobo, payment_method, payment_status, '
          'restaurant_prep_time_min, cancellation_reason, created_at, '
          'order_items(id, name_snapshot, quantity, total_price_kobo)',
        )
        .eq('restaurant_id', restaurantId)
        .order('created_at', ascending: false)
        .limit(100);

    return (rows as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(KitchenOrder.fromJson)
        .toList();
  }

  RealtimeChannel subscribeToOrders({
    required String restaurantId,
    required void Function(String? newStatus) onOrderChange,
  }) {
    return FoodieSupabase.client
        .channel('kitchen-orders:$restaurantId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'orders',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'restaurant_id',
            value: restaurantId,
          ),
          callback: (payload) {
            final newStatus = payload.newRecord['status']?.toString();
            onOrderChange(newStatus);
          },
        )
        .subscribe();
  }

  Future<void> acceptOrder(String orderId, int prepTimeMin) async {
    await FoodieSupabase.client.rpc(
      'restaurant_accept_order',
      params: {'p_order_id': orderId, 'p_prep_time_min': prepTimeMin},
    );
  }

  Future<void> rejectOrder(String orderId, String reason) async {
    await FoodieSupabase.client.rpc(
      'restaurant_reject_order',
      params: {'p_order_id': orderId, 'p_reason': reason},
    );
  }

  Future<void> markPreparing(String orderId) async {
    await FoodieSupabase.client.rpc(
      'restaurant_mark_preparing',
      params: {'p_order_id': orderId},
    );
  }

  Future<void> markReady(String orderId) async {
    await FoodieSupabase.client.rpc(
      'restaurant_mark_ready',
      params: {'p_order_id': orderId},
    );
  }
}
