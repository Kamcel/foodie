import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:foodie_core/foodie_core.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Streams courier GPS coordinates ONLY while an active delivery is in progress.
/// Broadcasts live pings on private Realtime channel `tracking:<order_id>`
/// and persists to `rider_locations` at most once every 30 seconds.
class RiderLocationService {
  StreamSubscription<Position>? _positionSub;
  RealtimeChannel? _broadcastChannel;
  DateTime _lastDbPersist = DateTime.fromMillisecondsSinceEpoch(0);
  String? _activeOrderId;

  Future<void> startForOrder({
    required String riderId,
    required String orderId,
  }) async {
    if (_activeOrderId == orderId && _positionSub != null) return;
    await stop();

    _activeOrderId = orderId;

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      debugPrint('[RiderLocationService] Location permission denied.');
      return;
    }

    if (FoodieSupabase.isInitialized) {
      _broadcastChannel = FoodieSupabase.client.channel(
        'tracking:$orderId',
        opts: const RealtimeChannelConfig(private: true),
      )..subscribe();
    }

    final settings = defaultTargetPlatform == TargetPlatform.android
        ? AndroidSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 10,
            foregroundNotificationConfig: const ForegroundNotificationConfig(
              notificationTitle: 'Foodie Delivery Active',
              notificationText: 'Sharing live delivery location with customer',
              enableWakeLock: true,
            ),
          )
        : const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 10,
          );

    _positionSub = Geolocator.getPositionStream(locationSettings: settings)
        .listen((pos) => _handlePosition(riderId, pos));
  }

  Future<void> _handlePosition(String riderId, Position pos) async {
    if (!FoodieSupabase.isInitialized) return;

    // 1. Live Broadcast ping (no DB write)
    _broadcastChannel?.sendBroadcastMessage(
      event: 'location',
      payload: {
        'lat': pos.latitude,
        'lng': pos.longitude,
        'heading': pos.heading,
        'ts': DateTime.now().toUtc().toIso8601String(),
      },
    );

    // 2. Throttled DB persistence (~30s)
    final now = DateTime.now();
    if (now.difference(_lastDbPersist) >= const Duration(seconds: 30)) {
      _lastDbPersist = now;
      try {
        await FoodieSupabase.client.from('rider_locations').upsert({
          'rider_id': riderId,
          'location': 'POINT(${pos.longitude} ${pos.latitude})',
          'heading': pos.heading,
          'updated_at': now.toUtc().toIso8601String(),
        });
      } catch (e) {
        debugPrint('[RiderLocationService] Failed to persist location: $e');
      }
    }
  }

  Future<void> stop() async {
    await _positionSub?.cancel();
    _positionSub = null;
    await _broadcastChannel?.unsubscribe();
    _broadcastChannel = null;
    _activeOrderId = null;
  }
}
