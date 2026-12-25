import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foodie_core/foodie_core.dart';
import 'package:foodie_restaurant/features/auth/presentation/providers/staff_auth_provider.dart';
import 'package:foodie_restaurant/features/orders/data/kitchen_order_models.dart';
import 'package:foodie_restaurant/features/orders/data/kitchen_order_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class KitchenOrdersState {
  final LseeStatus status;
  final List<KitchenOrder> orders;
  final String? errorMessage;

  const KitchenOrdersState({
    this.status = LseeStatus.loading,
    this.orders = const [],
    this.errorMessage,
  });

  List<KitchenOrder> get newOrders => orders.where((o) => o.isNew).toList();
  List<KitchenOrder> get preparingOrders =>
      orders.where((o) => o.isPreparing).toList();
  List<KitchenOrder> get readyOrders => orders.where((o) => o.isReady).toList();
  List<KitchenOrder> get pastOrders => orders.where((o) => o.isPast).toList();

  int get todayDeliveredCount {
    final now = DateTime.now();
    return orders
        .where(
          (o) =>
              o.status == 'delivered' &&
              o.createdAt.toLocal().year == now.year &&
              o.createdAt.toLocal().month == now.month &&
              o.createdAt.toLocal().day == now.day,
        )
        .length;
  }

  int get todayRevenueKobo {
    final now = DateTime.now();
    return orders
        .where(
          (o) =>
              o.status == 'delivered' &&
              o.createdAt.toLocal().year == now.year &&
              o.createdAt.toLocal().month == now.month &&
              o.createdAt.toLocal().day == now.day,
        )
        .fold(0, (sum, o) => sum + o.restaurantNetKobo);
  }
}

class KitchenOrdersNotifier extends Notifier<KitchenOrdersState> {
  final _repo = KitchenOrderRepository();
  RealtimeChannel? _channel;
  String? _subscribedRestaurantId;

  @override
  KitchenOrdersState build() {
    final restaurantId = ref.watch(
      staffAuthProvider.select((s) => s.selectedRestaurantId),
    );
    ref.onDispose(() {
      _channel?.unsubscribe();
    });
    if (restaurantId != null) {
      Future.microtask(() => loadAndSubscribe(restaurantId));
    }
    return const KitchenOrdersState(status: LseeStatus.loading);
  }

  Future<void> loadAndSubscribe(String restaurantId) async {
    await refresh(restaurantId);
    if (_subscribedRestaurantId != restaurantId) {
      _channel?.unsubscribe();
      _subscribedRestaurantId = restaurantId;
      if (FoodieSupabase.isInitialized) {
        _channel = _repo.subscribeToOrders(
          restaurantId: restaurantId,
          onOrderChange: (newStatus) {
            if (newStatus == 'placed') {
              HapticFeedback.heavyImpact();
              SystemSound.play(SystemSoundType.alert);
            }
            refresh(restaurantId);
          },
        );
      }
    }
  }

  Future<void> refresh([String? restaurantId]) async {
    final id = restaurantId ?? ref.read(staffAuthProvider).selectedRestaurantId;
    if (id == null) return;

    try {
      final orders = await _repo.fetchOrders(id);
      state = KitchenOrdersState(
        status: orders.isEmpty ? LseeStatus.empty : LseeStatus.success,
        orders: orders,
      );
    } catch (e) {
      state = KitchenOrdersState(
        status: LseeStatus.error,
        errorMessage: e.toString(),
      );
    }
  }

  Future<void> acceptOrder(String orderId, int prepTimeMin) async {
    await _repo.acceptOrder(orderId, prepTimeMin);
    await refresh();
  }

  Future<void> rejectOrder(String orderId, String reason) async {
    await _repo.rejectOrder(orderId, reason);
    await refresh();
  }

  Future<void> markPreparing(String orderId) async {
    await _repo.markPreparing(orderId);
    await refresh();
  }

  Future<void> markReady(String orderId) async {
    await _repo.markReady(orderId);
    await refresh();
  }
}

final kitchenOrdersProvider =
    NotifierProvider<KitchenOrdersNotifier, KitchenOrdersState>(
  KitchenOrdersNotifier.new,
);
