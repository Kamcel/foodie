import 'package:flutter_test/flutter_test.dart';
import 'package:foodie_restaurant/features/orders/data/kitchen_order_models.dart';

void main() {
  test('KitchenOrder parses kobo amounts and status helpers', () {
    final order = KitchenOrder.fromJson({
      'id': 'ord-1',
      'order_number': 'FD-1001',
      'restaurant_id': 'rest-1',
      'status': 'placed',
      'subtotal_kobo': 550000,
      'restaurant_net_kobo': 467500,
      'payment_method': 'paystack',
      'payment_status': 'paid',
      'created_at': '2026-12-14T18:00:00Z',
      'order_items': [
        {
          'id': 'item-1',
          'name_snapshot': 'Ofe Nsala & Pounded Yam',
          'quantity': 1,
          'total_price_kobo': 550000,
        },
      ],
    });

    expect(order.isNew, isTrue);
    expect(order.isPreparing, isFalse);
    expect(order.restaurantNetKobo, 467500);
    expect(order.items.single.nameSnapshot, 'Ofe Nsala & Pounded Yam');
  });
}
