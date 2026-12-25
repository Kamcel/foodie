import 'package:foodie/features/restaurant/data/models/restaurant.dart';
import 'package:foodie/features/restaurant/data/restaurant_enum.dart';
import 'package:foodie/features/restaurant/data/services/restaurant_services.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'home_state.freezed.dart';

// LSEE -- Loading, Success, Empty, Error
@freezed
sealed class HomeState with _$HomeState {
  const factory HomeState.loading() = _Loading;
  const factory HomeState.success({
    required List<Restaurant> popularNearYou,
    required List<Restaurant> fastestDelivery,
    required List<Restaurant> newOnFoodie,
    required List<Restaurant> topRated,
    required List<Restaurant> favoriteRestaurants,
    required List<PromoBanner> promos,
    required List<CuisineType> popularCuisines,
    required CuisineType? selectedCuisine,
    required String deliveryLabel,
    @Default(false) bool isLoadingMore,
    @Default(true) bool hasMore,
  }) = _Success;
  const factory HomeState.empty({
    required String deliveryLabel,
  }) = _Empty;
  const factory HomeState.error({required String message}) = _Error;
}
