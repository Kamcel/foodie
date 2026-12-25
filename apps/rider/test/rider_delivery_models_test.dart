import 'package:flutter_test/flutter_test.dart';
import 'package:foodie_rider/features/deliveries/data/rider_delivery_models.dart';

void main() {
  test('DeliveryOffer parses view JSON with integer kobo earning', () {
    final offer = DeliveryOffer.fromJson({
      'order_id': 'ord-1',
      'order_number': 'FD-2001',
      'status': 'ready_for_pickup',
      'restaurant_name': 'Ofe Nsala Kitchen',
      'restaurant_address': '14 Awka Road, Onitsha',
      'estimated_distance_km': 2.4,
      'delivery_area': 'Onitsha',
      'rider_earning_kobo': 68800,
    });

    expect(offer.orderNumber, 'FD-2001');
    expect(offer.riderEarningKobo, 68800);
    expect(offer.deliveryArea, 'Onitsha');
  });

  test('ActiveDelivery parses COD and status flags', () {
    final active = ActiveDelivery.fromJson({
      'id': 'ord-1',
      'order_number': 'FD-2001',
      'status': 'picked_up',
      'payment_method': 'cod',
      'total_kobo': 620000,
      'rider_earning_kobo': 68800,
      'restaurants': {'name': 'Ofe Nsala Kitchen', 'address': '14 Awka Rd'},
      'order_delivery_details': {
        'recipient_name': 'Chidi',
        'recipient_phone': '+2348030001111',
        'street': '5 Ridge Rd',
        'city': 'Onitsha',
      },
    });

    expect(active.isPickedUp, isTrue);
    expect(active.isCod, isTrue);
    expect(active.totalKobo, 620000);
  });
}
