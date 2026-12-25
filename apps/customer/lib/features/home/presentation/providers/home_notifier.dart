import 'package:foodie/features/home/data/models/home_state.dart';
import 'package:foodie/features/restaurant/data/mock_restaurants.dart';
import 'package:foodie/features/restaurant/data/models/restaurant.dart';
import 'package:foodie/features/restaurant/data/restaurant_enum.dart';
import 'package:foodie/features/restaurant/data/services/restaurant_services.dart';
import 'package:foodie/features/restaurant/data/storage/favorites_hive.dart';
import 'package:geolocator/geolocator.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'home_notifier.g.dart';

@riverpod
class HomeNotifier extends _$HomeNotifier {
  final FavoriteStorage _favoriteStorage = FavoriteStorage.instance;
  final RestaurantService _restaurantService = RestaurantService();

  Set<String> _favoriteIds = {};
  CuisineType? _selectedCuisine;
  List<Restaurant> _allRestaurants = [];
  List<PromoBanner> _promos = [];

  // Default to Onitsha GRA coordinates; user can switch to Lagos, Abuja, or GPS
  double _lat = 6.1456;
  double _lng = 6.7880;
  String _deliveryLabel = 'Onitsha, Anambra';
  int _offset = 0;
  static const int _pageSize = 20;
  bool _hasMore = true;
  bool _isLoadingMore = false;

  final List<CuisineType> _popularCuisines = [
    CuisineType.nigerian,
    CuisineType.african,
    CuisineType.fastFood,
    CuisineType.burger,
    CuisineType.pizza,
    CuisineType.chinese,
    CuisineType.italian,
    CuisineType.mexican,
    CuisineType.american,
  ];

  bool isFavorite(String restaurantId) => _favoriteIds.contains(restaurantId);
  CuisineType? get selectedCuisine => _selectedCuisine;
  String get deliveryLabel => _deliveryLabel;

  @override
  HomeState build() {
    _loadFavorites();
    return const HomeState.loading();
  }

  void _loadFavorites() {
    _favoriteIds = _favoriteStorage.favoriteIds;
  }

  Future<void> loadHome({bool useGps = false}) async {
    state = const HomeState.loading();
    _offset = 0;
    _hasMore = true;

    try {
      if (useGps) {
        await _tryResolveGpsWithFallback();
      }
      _loadFavorites();

      final results = await Future.wait([
        _restaurantService.getNearby(
          lat: _lat,
          lng: _lng,
          limit: _pageSize,
          offset: 0,
        ),
        _restaurantService.getActivePromotions(),
      ]);

      _allRestaurants = results[0] as List<Restaurant>;
      _promos = results[1] as List<PromoBanner>;
      _hasMore = _allRestaurants.length >= _pageSize;

      if (_allRestaurants.isEmpty) {
        state = HomeState.empty(deliveryLabel: _deliveryLabel);
        return;
      }

      _emitSuccess();
    } catch (e) {
      // Offline fallback to mockRestaurants if available
      if (mockRestaurants.isNotEmpty) {
        _allRestaurants = List.from(mockRestaurants);
        _emitSuccess();
      } else {
        state = HomeState.error(message: e.toString());
      }
    }
  }

  Future<void> loadMore() async {
    if (_isLoadingMore || !_hasMore) return;
    _isLoadingMore = true;
    _emitSuccess();

    try {
      _offset += _pageSize;
      final nextPage = await _restaurantService.getNearby(
        lat: _lat,
        lng: _lng,
        limit: _pageSize,
        offset: _offset,
      );
      if (nextPage.length < _pageSize) _hasMore = false;
      final existingIds = _allRestaurants.map((r) => r.id).toSet();
      _allRestaurants = [
        ..._allRestaurants,
        ...nextPage.where((r) => !existingIds.contains(r.id)),
      ];
    } catch (_) {
      _hasMore = false;
    } finally {
      _isLoadingMore = false;
      _emitSuccess();
    }
  }

  Future<void> setManualLocation({
    required String label,
    required double lat,
    required double lng,
  }) async {
    _deliveryLabel = label;
    _lat = lat;
    _lng = lng;
    await loadHome(useGps: false);
  }

  Future<void> _tryResolveGpsWithFallback() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        // Fallback cleanly to existing manual _deliveryLabel
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 6),
        ),
      );
      _lat = pos.latitude;
      _lng = pos.longitude;
      _deliveryLabel = 'Current Location';
    } catch (_) {
      // Keep manual fallback silently
    }
  }

  void selectCuisine(CuisineType? cuisine) {
    _selectedCuisine = _selectedCuisine == cuisine ? null : cuisine;
    _emitSuccess();
  }

  void favoriteRestaurant(String restaurantId) {
    if (_favoriteIds.contains(restaurantId)) {
      _favoriteIds.remove(restaurantId);
    } else {
      _favoriteIds.add(restaurantId);
    }
    _favoriteStorage.saveFavorites(_favoriteIds);
    _emitSuccess();
  }

  void _emitSuccess() {
    final base = _selectedCuisine == null
        ? _allRestaurants
        : _allRestaurants
            .where((r) => r.cuisines.contains(_selectedCuisine))
            .toList();

    final popularNearYou = base;
    final fastest = [...base]
      ..sort((a, b) => a.deliveryTimeMin.compareTo(b.deliveryTimeMin));
    final topRated = [...base]..sort((a, b) => b.rating.compareTo(a.rating));
    final newOnFoodie = [...base]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final favorites =
        _allRestaurants.where((r) => _favoriteIds.contains(r.id)).toList();

    state = HomeState.success(
      popularNearYou: popularNearYou,
      fastestDelivery: fastest,
      newOnFoodie: newOnFoodie,
      topRated: topRated,
      favoriteRestaurants: favorites,
      promos: _promos,
      popularCuisines: _popularCuisines,
      selectedCuisine: _selectedCuisine,
      deliveryLabel: _deliveryLabel,
      isLoadingMore: _isLoadingMore,
      hasMore: _hasMore,
    );
  }
}
