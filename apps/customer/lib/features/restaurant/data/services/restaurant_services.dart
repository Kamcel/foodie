import 'package:dio/dio.dart';
import 'package:foodie/core/exceptions/app_exception.dart';
import 'package:foodie/core/network/api_service.dart';
import 'package:foodie/features/restaurant/data/mock_restaurants.dart';
import 'package:foodie/features/restaurant/data/models/restaurant.dart';
import 'package:foodie/features/restaurant/data/models/restaurant_address.dart';
import 'package:foodie/features/restaurant/data/restaurant_enum.dart';
import 'package:foodie_core/foodie_core.dart';

class PromoBanner {
  final String id;
  final String title;
  final String subtitle;
  final String imageUrl;
  final String actionType;
  final String actionValue;

  const PromoBanner({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.imageUrl,
    required this.actionType,
    required this.actionValue,
  });

  factory PromoBanner.fromJson(Map<String, dynamic> json) {
    return PromoBanner(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      subtitle: json['subtitle']?.toString() ?? '',
      imageUrl: json['image_url']?.toString() ?? '',
      actionType: json['action_type']?.toString() ?? '',
      actionValue: json['action_value']?.toString() ?? '',
    );
  }
}

class RestaurantService {
  final Dio _dio = ApiService.instance.dio;
  static const String _path = '/restaurants';

  /// Fetches nearby restaurants via Supabase `nearby_restaurants` PostGIS RPC
  /// when Supabase is initialized; falls back to [mockRestaurants] offline.
  Future<List<Restaurant>> getNearby({
    required double lat,
    required double lng,
    int limit = 20,
    int offset = 0,
  }) async {
    if (!FoodieSupabase.isInitialized) {
      return mockRestaurants;
    }

    try {
      final rows = await FoodieSupabase.client.rpc(
        'nearby_restaurants',
        params: {
          'p_lat': lat,
          'p_lng': lng,
          'p_limit': limit,
          'p_offset': offset,
        },
      ) as List<dynamic>;

      return rows
          .map((row) => _mapSupabaseRow(row as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return mockRestaurants;
    }
  }

  Future<List<PromoBanner>> getActivePromotions() async {
    if (!FoodieSupabase.isInitialized) {
      return const [
        PromoBanner(
          id: 'promo-1',
          title: 'Get 10% off your first order!',
          subtitle: 'Use code WELCOME10 across Onitsha, Lagos & Abuja',
          imageUrl:
              'https://images.unsplash.com/photo-1504674900247-0877df9cc836?w=800',
          actionType: 'promo_code',
          actionValue: 'WELCOME10',
        ),
        PromoBanner(
          id: 'promo-2',
          title: 'Free delivery above ₦10,000',
          subtitle: 'Order hot meals from top kitchens near you',
          imageUrl:
              'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?w=800',
          actionType: 'filter',
          actionValue: 'free_delivery',
        ),
      ];
    }

    try {
      final rows = await FoodieSupabase.client
          .from('promotions')
          .select()
          .eq('is_active', true)
          .order('sort_order', ascending: true);

      return (rows as List<dynamic>)
          .map((r) => PromoBanner.fromJson(r as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Restaurant _mapSupabaseRow(Map<String, dynamic> row) {
    final cuisines = (row['cuisine_tags'] as List<dynamic>? ?? const [])
        .map((tag) => _parseCuisine(tag.toString()))
        .toList();
    final isOpen = row['is_open'] as bool? ?? true;
    final isBusy = row['is_busy'] as bool? ?? false;
    final prepMin = (row['avg_prep_time_min'] as num?)?.toDouble() ?? 25.0;

    return Restaurant(
      id: row['id'].toString(),
      name: row['name']?.toString() ?? '',
      slug: row['slug']?.toString() ?? '',
      description: row['description']?.toString() ?? '',
      imageUrl: row['banner_url']?.toString() ??
          row['logo_url']?.toString() ??
          'https://images.unsplash.com/photo-1504674900247-0877df9cc836?w=400',
      logoUrl: row['logo_url']?.toString(),
      cuisines: cuisines,
      priceRange: _parsePriceRange(row['price_tier']?.toString()),
      status: !isOpen
          ? RestaurantStatus.closed
          : isBusy
              ? RestaurantStatus.busy
              : RestaurantStatus.active,
      address: const RestaurantAddress(
        street: '',
        city: '',
        state: '',
        zipCode: '',
        country: 'Nigeria',
      ),
      deliveryRadiusKm: (row['distance_km'] as num?)?.toDouble() ?? 5.0,
      isOpenNow: isOpen,
      deliveryFeeKobo: 50000,
      deliveryTimeMin: prepMin,
      deliveryTimeMax: prepMin + 15,
      rating: (row['avg_rating'] as num?)?.toDouble() ?? 0.0,
      reviewCount: (row['rating_count'] as num?)?.toInt() ?? 0,
      phoneNumber: '',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  CuisineType _parseCuisine(String raw) {
    final normalized = raw.toLowerCase();
    for (final c in CuisineType.values) {
      if (c.name.toLowerCase() == normalized ||
          c.displayName.toLowerCase() == normalized) {
        return c;
      }
    }
    return CuisineType.nigerian;
  }

  PriceRange _parsePriceRange(String? tier) => switch (tier) {
        '₦' => PriceRange.budget,
        '₦₦₦' => PriceRange.expensive,
        '₦₦₦₦' => PriceRange.luxury,
        _ => PriceRange.moderate,
      };

  // ── GET ALL ─────────────────────────────────────────────
  Future<List<Restaurant>> getAll({
    int page = 1,
    int limit = 20,
    Map<String, dynamic>? filters,
  }) async {
    try {
      final response = await _dio.get(
        _path,
        queryParameters: {'page': page, 'limit': limit, ...?filters},
      );
      final List data = response.data['data'] ?? response.data;
      return data
          .map((e) => Restaurant.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  // ── GET ONE ─────────────────────────────────────────────
  Future<Restaurant> getOne(String id) async {
    try {
      final response = await _dio.get('$_path/$id');
      final data = response.data['data'] ?? response.data;
      return Restaurant.fromJson(data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  // ── CREATE ──────────────────────────────────────────────
  Future<Restaurant> create(Restaurant restaurant) async {
    try {
      final response = await _dio.post(_path, data: restaurant.toJson());
      final data = response.data['data'] ?? response.data;
      return Restaurant.fromJson(data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  // ── UPDATE ──────────────────────────────────────────────
  Future<Restaurant> update(String id, Restaurant restaurant) async {
    try {
      final response = await _dio.put('$_path/$id', data: restaurant.toJson());
      final data = response.data['data'] ?? response.data;
      return Restaurant.fromJson(data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  // ── DELETE ──────────────────────────────────────────────
  Future<void> delete(String id) async {
    try {
      await _dio.delete('$_path/$id');
    } on DioException catch (e) {
      throw _mapError(e);
    }
  }

  AppException _mapError(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return const AppException.connectionTimeout();
    }
    if (e.type == DioExceptionType.connectionError) {
      return const AppException.noInternet();
    }
    final data = e.response?.data;
    final msg = data is Map ? data['message']?.toString() : e.message;
    return switch (e.response?.statusCode) {
      400 => AppException.badRequest(msg ?? 'Bad request'),
      401 => const AppException.unauthorized(),
      403 => const AppException.forbidden(),
      404 => const AppException.notFound(),
      500 => const AppException.serverError(),
      _ => AppException.unknown(msg ?? 'Something went wrong'),
    };
  }
}
