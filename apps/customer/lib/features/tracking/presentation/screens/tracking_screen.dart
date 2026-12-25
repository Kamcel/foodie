import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:foodie/core/theme/app_dimensions.dart';
import 'package:foodie/features/orders/data/models/order.dart';
import 'package:foodie_core/foodie_core.dart' show FoodieSupabase;
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class TrackingScreen extends StatefulWidget {
  final Order order;

  const TrackingScreen({super.key, required this.order});

  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> {
  final LatLng _restaurantLocation = const LatLng(6.1456, 6.7880);
  final LatLng _deliveryLocation = const LatLng(6.1550, 6.7990);
  LatLng? _riderLocation;
  String? _deliveryPin;
  RealtimeChannel? _channel;

  @override
  void initState() {
    super.initState();
    _initRealtimeAndPin();
  }

  Future<void> _initRealtimeAndPin() async {
    if (!FoodieSupabase.isInitialized) return;

    // 1. Fetch customer delivery PIN safely via SECURITY DEFINER RPC
    try {
      final pin = await FoodieSupabase.client.rpc(
        'get_customer_order_pin',
        params: {'p_order_id': widget.order.id},
      );
      if (mounted && pin != null) {
        setState(() => _deliveryPin = pin.toString());
      }
    } catch (_) {}

    // 2. Subscribe to private Broadcast channel tracking:<order_id>
    _channel = FoodieSupabase.client.channel(
      'tracking:${widget.order.id}',
      opts: const RealtimeChannelConfig(private: true),
    );
    _channel!
        .onBroadcast(
          event: 'location',
          callback: (payload) {
            final lat = (payload['lat'] as num?)?.toDouble();
            final lng = (payload['lng'] as num?)?.toDouble();
            if (lat != null && lng != null && mounted) {
              setState(() => _riderLocation = LatLng(lat, lng));
            }
          },
        )
        .subscribe();
  }

  @override
  void dispose() {
    _channel?.unsubscribe();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('Track Order - ${widget.order.id}'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Stack(
        children: [
          FlutterMap(
            options: MapOptions(
              initialCenter: _riderLocation ?? _restaurantLocation,
              initialZoom: 14.0,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.kamcel.foodie',
              ),
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: [_restaurantLocation, _deliveryLocation],
                    strokeWidth: 5.0,
                    color: colors.primary,
                  ),
                ],
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _restaurantLocation,
                    width: 40,
                    height: 40,
                    child: Container(
                      decoration: BoxDecoration(
                        color: colors.primaryContainer,
                        shape: BoxShape.circle,
                        border: Border.all(color: colors.primary, width: 2),
                      ),
                      child: Icon(Icons.restaurant,
                          color: colors.primary, size: 20),
                    ),
                  ),
                  Marker(
                    point: _deliveryLocation,
                    width: 40,
                    height: 40,
                    child: Container(
                      decoration: BoxDecoration(
                        color: colors.errorContainer,
                        shape: BoxShape.circle,
                        border: Border.all(color: colors.error, width: 2),
                      ),
                      child:
                          Icon(Icons.pin_drop, color: colors.error, size: 20),
                    ),
                  ),
                  if (_riderLocation != null)
                    Marker(
                      point: _riderLocation!,
                      width: 44,
                      height: 44,
                      child: Container(
                        decoration: BoxDecoration(
                          color: colors.primary,
                          shape: BoxShape.circle,
                          border:
                              Border.all(color: colors.onPrimary, width: 2),
                        ),
                        child: Icon(Icons.directions_bike,
                            color: colors.onPrimary, size: 22),
                      ),
                    ),
                ],
              ),
            ],
          ),
          Positioned(
            bottom: AppDimensions.spaceLG,
            left: AppDimensions.spaceMD,
            right: AppDimensions.spaceMD,
            child: Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDimensions.radiusLG),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.spaceMD),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: colors.surfaceContainerHighest,
                          child:
                              Icon(Icons.directions_bike, color: colors.primary),
                        ),
                        const SizedBox(width: AppDimensions.spaceMD),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                widget.order.riderName ?? 'Rider Assigned',
                                style: textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              Text(
                                'On the way with your order',
                                style: textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: colors.primaryContainer,
                            borderRadius:
                                BorderRadius.circular(AppDimensions.radiusSM),
                          ),
                          child: Text(
                            widget.order.estimatedDeliveryTime ??
                                'Calculating...',
                            style: textTheme.bodyMedium?.copyWith(
                              color: colors.onPrimaryContainer,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_deliveryPin != null) ...[
                      const Divider(height: AppDimensions.spaceMD),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Delivery Confirmation PIN',
                            style: textTheme.bodyMedium,
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: colors.primary,
                              borderRadius: BorderRadius.circular(
                                  AppDimensions.radiusSM),
                            ),
                            child: Text(
                              _deliveryPin!,
                              style: textTheme.titleMedium?.copyWith(
                                color: colors.onPrimary,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
