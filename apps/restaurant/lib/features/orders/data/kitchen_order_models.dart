class KitchenOrderItem {
  final String id;
  final String nameSnapshot;
  final int quantity;
  final int totalPriceKobo;

  const KitchenOrderItem({
    required this.id,
    required this.nameSnapshot,
    required this.quantity,
    required this.totalPriceKobo,
  });

  factory KitchenOrderItem.fromJson(Map<String, dynamic> json) {
    return KitchenOrderItem(
      id: json['id'].toString(),
      nameSnapshot: json['name_snapshot']?.toString() ?? '',
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      totalPriceKobo: (json['total_price_kobo'] as num?)?.toInt() ?? 0,
    );
  }
}

class KitchenOrder {
  final String id;
  final String orderNumber;
  final String restaurantId;
  final String? riderId;
  final String status;
  final int subtotalKobo;
  final int restaurantNetKobo;
  final String paymentMethod;
  final String paymentStatus;
  final int? prepTimeMin;
  final String? cancellationReason;
  final DateTime createdAt;
  final List<KitchenOrderItem> items;

  const KitchenOrder({
    required this.id,
    required this.orderNumber,
    required this.restaurantId,
    this.riderId,
    required this.status,
    required this.subtotalKobo,
    required this.restaurantNetKobo,
    required this.paymentMethod,
    required this.paymentStatus,
    this.prepTimeMin,
    this.cancellationReason,
    required this.createdAt,
    this.items = const [],
  });

  bool get isNew => status == 'placed';
  bool get isPreparing => status == 'accepted' || status == 'preparing';
  bool get isReady => status == 'ready_for_pickup';
  bool get isPast =>
      status == 'delivered' ||
      status == 'rejected' ||
      status == 'cancelled' ||
      status == 'no_rider_found';

  factory KitchenOrder.fromJson(Map<String, dynamic> json) {
    final rawItems = json['order_items'] as List<dynamic>? ?? const [];
    return KitchenOrder(
      id: json['id'].toString(),
      orderNumber: json['order_number']?.toString() ?? '',
      restaurantId: json['restaurant_id']?.toString() ?? '',
      riderId: json['rider_id']?.toString(),
      status: json['status']?.toString() ?? 'placed',
      subtotalKobo: (json['subtotal_kobo'] as num?)?.toInt() ?? 0,
      restaurantNetKobo: (json['restaurant_net_kobo'] as num?)?.toInt() ?? 0,
      paymentMethod: json['payment_method']?.toString() ?? 'paystack',
      paymentStatus: json['payment_status']?.toString() ?? 'unpaid',
      prepTimeMin: (json['restaurant_prep_time_min'] as num?)?.toInt(),
      cancellationReason: json['cancellation_reason']?.toString(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now().toUtc(),
      items: rawItems
          .whereType<Map<String, dynamic>>()
          .map(KitchenOrderItem.fromJson)
          .toList(),
    );
  }
}
