/// Offer from `available_delivery_offers_view` (no customer address/phone).
class DeliveryOffer {
  final String orderId;
  final String orderNumber;
  final String status;
  final String restaurantName;
  final String restaurantAddress;
  final double estimatedDistanceKm;
  final String deliveryArea;
  final int riderEarningKobo;

  const DeliveryOffer({
    required this.orderId,
    required this.orderNumber,
    required this.status,
    required this.restaurantName,
    required this.restaurantAddress,
    required this.estimatedDistanceKm,
    required this.deliveryArea,
    required this.riderEarningKobo,
  });

  factory DeliveryOffer.fromJson(Map<String, dynamic> json) {
    return DeliveryOffer(
      orderId: json['order_id'].toString(),
      orderNumber: json['order_number']?.toString() ?? '',
      status: json['status']?.toString() ?? 'accepted',
      restaurantName: json['restaurant_name']?.toString() ?? '',
      restaurantAddress: json['restaurant_address']?.toString() ?? '',
      estimatedDistanceKm:
          (json['estimated_distance_km'] as num?)?.toDouble() ?? 0.0,
      deliveryArea: json['delivery_area']?.toString() ?? '',
      riderEarningKobo: (json['rider_earning_kobo'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Active claimed delivery with full destination unlocked by RLS after claim_order.
class ActiveDelivery {
  final String orderId;
  final String orderNumber;
  final String status;
  final String paymentMethod;
  final int totalKobo;
  final int riderEarningKobo;
  final String restaurantName;
  final String restaurantAddress;
  final String recipientName;
  final String recipientPhone;
  final String street;
  final String city;
  final String? deliveryInstructions;

  const ActiveDelivery({
    required this.orderId,
    required this.orderNumber,
    required this.status,
    required this.paymentMethod,
    required this.totalKobo,
    required this.riderEarningKobo,
    required this.restaurantName,
    required this.restaurantAddress,
    required this.recipientName,
    required this.recipientPhone,
    required this.street,
    required this.city,
    this.deliveryInstructions,
  });

  bool get isReadyForPickup => status == 'ready_for_pickup';
  bool get isPickedUp => status == 'picked_up';
  bool get isCod => paymentMethod == 'cod';

  factory ActiveDelivery.fromJson(Map<String, dynamic> json) {
    final rest = json['restaurants'] as Map<String, dynamic>? ?? const {};
    final details =
        json['order_delivery_details'] as Map<String, dynamic>? ?? const {};
    return ActiveDelivery(
      orderId: json['id'].toString(),
      orderNumber: json['order_number']?.toString() ?? '',
      status: json['status']?.toString() ?? 'accepted',
      paymentMethod: json['payment_method']?.toString() ?? 'paystack',
      totalKobo: (json['total_kobo'] as num?)?.toInt() ?? 0,
      riderEarningKobo: (json['rider_earning_kobo'] as num?)?.toInt() ?? 0,
      restaurantName: rest['name']?.toString() ?? '',
      restaurantAddress: rest['address']?.toString() ?? '',
      recipientName: details['recipient_name']?.toString() ?? 'Customer',
      recipientPhone: details['recipient_phone']?.toString() ?? '',
      street: details['street']?.toString() ?? '',
      city: details['city']?.toString() ?? '',
      deliveryInstructions: details['delivery_instructions']?.toString(),
    );
  }
}
