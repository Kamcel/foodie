import 'package:foodie_core/foodie_core.dart';
import 'package:foodie_rider/features/deliveries/data/rider_delivery_models.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RiderDeliveryRepository {
  Future<List<DeliveryOffer>> fetchAvailableOffers() async {
    if (!FoodieSupabase.isInitialized) return const [];
    final rows = await FoodieSupabase.client
        .from('available_delivery_offers_view')
        .select()
        .order('ready_at', ascending: true);

    return (rows as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(DeliveryOffer.fromJson)
        .toList();
  }

  Future<ActiveDelivery?> fetchActiveDelivery(String riderId) async {
    if (!FoodieSupabase.isInitialized) return null;
    final row = await FoodieSupabase.client
        .from('orders')
        .select(
          'id, order_number, status, payment_method, total_kobo, rider_earning_kobo, '
          'restaurants(name, address), '
          'order_delivery_details(recipient_name, recipient_phone, street, city, delivery_instructions)',
        )
        .eq('rider_id', riderId)
        .inFilter('status', ['accepted', 'preparing', 'ready_for_pickup', 'picked_up'])
        .maybeSingle();

    if (row == null) return null;
    return ActiveDelivery.fromJson(row);
  }

  RealtimeChannel subscribeToOfferPool(void Function() onUpdate) {
    return FoodieSupabase.client
        .channel('rider-orders-pool')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'orders',
          callback: (_) => onUpdate(),
        )
        .subscribe();
  }

  Future<void> claimOrder(String orderId) async {
    await FoodieSupabase.client.rpc(
      'claim_order',
      params: {'p_order_id': orderId},
    );
  }

  Future<void> unassignRider(String orderId, String reason) async {
    await FoodieSupabase.client.rpc(
      'unassign_rider',
      params: {'p_order_id': orderId, 'p_reason': reason},
    );
  }

  Future<void> confirmPickup(String orderId) async {
    await FoodieSupabase.client.rpc(
      'confirm_pickup',
      params: {'p_order_id': orderId},
    );
  }

  Future<void> completeDelivery(String orderId, String pin) async {
    await FoodieSupabase.client.rpc(
      'complete_delivery',
      params: {'p_order_id': orderId, 'p_pin': pin},
    );
  }

  Future<void> reportDeliveryFailed(String orderId, String reason) async {
    await FoodieSupabase.client.rpc(
      'report_delivery_failed',
      params: {'p_order_id': orderId, 'p_reason': reason},
    );
  }
}
