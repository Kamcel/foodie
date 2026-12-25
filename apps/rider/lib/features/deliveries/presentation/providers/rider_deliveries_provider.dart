import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foodie_core/foodie_core.dart';
import 'package:foodie_rider/features/auth/presentation/providers/rider_auth_provider.dart';
import 'package:foodie_rider/features/deliveries/data/rider_delivery_models.dart';
import 'package:foodie_rider/features/deliveries/data/rider_delivery_repository.dart';
import 'package:foodie_rider/features/deliveries/data/rider_location_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RiderDeliveriesState {
  final LseeStatus status;
  final List<DeliveryOffer> offers;
  final ActiveDelivery? activeDelivery;
  final String? errorMessage;

  const RiderDeliveriesState({
    this.status = LseeStatus.loading,
    this.offers = const [],
    this.activeDelivery,
    this.errorMessage,
  });
}

class RiderDeliveriesNotifier extends Notifier<RiderDeliveriesState> {
  final _repo = RiderDeliveryRepository();
  final _locationService = RiderLocationService();
  RealtimeChannel? _channel;

  @override
  RiderDeliveriesState build() {
    final riderId = ref.watch(
      riderAuthProvider.select((s) => s.session?.userId),
    );
    ref.onDispose(() {
      _channel?.unsubscribe();
      _locationService.stop();
    });

    if (riderId != null) {
      Future.microtask(() => loadAndSubscribe(riderId));
    }
    return const RiderDeliveriesState(status: LseeStatus.loading);
  }

  Future<void> loadAndSubscribe(String riderId) async {
    await refresh(riderId);
    if (_channel == null && FoodieSupabase.isInitialized) {
      _channel = _repo.subscribeToOfferPool(() => refresh(riderId));
    }
  }

  Future<void> refresh([String? riderId]) async {
    final id = riderId ?? ref.read(riderAuthProvider).session?.userId;
    if (id == null) return;

    try {
      final active = await _repo.fetchActiveDelivery(id);
      if (active != null) {
        await _locationService.startForOrder(
          riderId: id,
          orderId: active.orderId,
        );
        state = RiderDeliveriesState(
          status: LseeStatus.success,
          activeDelivery: active,
        );
        return;
      }

      await _locationService.stop();
      final offers = await _repo.fetchAvailableOffers();
      state = RiderDeliveriesState(
        status: offers.isEmpty ? LseeStatus.empty : LseeStatus.success,
        offers: offers,
      );
    } catch (e) {
      state = RiderDeliveriesState(
        status: LseeStatus.error,
        errorMessage: e.toString(),
      );
    }
  }

  Future<void> claimOrder(String orderId) async {
    await _repo.claimOrder(orderId);
    await refresh();
  }

  Future<void> unassignRider(String orderId, String reason) async {
    await _repo.unassignRider(orderId, reason);
    await refresh();
  }

  Future<void> confirmPickup(String orderId) async {
    await _repo.confirmPickup(orderId);
    await refresh();
  }

  Future<void> completeDelivery(String orderId, String pin) async {
    await _repo.completeDelivery(orderId, pin);
    await _locationService.stop();
    await ref.read(riderAuthProvider.notifier).refreshSession();
    await refresh();
  }

  Future<void> reportDeliveryFailed(String orderId, String reason) async {
    await _repo.reportDeliveryFailed(orderId, reason);
    await _locationService.stop();
    await ref.read(riderAuthProvider.notifier).refreshSession();
    await refresh();
  }
}

final riderDeliveriesProvider =
    NotifierProvider<RiderDeliveriesNotifier, RiderDeliveriesState>(
  RiderDeliveriesNotifier.new,
);
