// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'home_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$HomeState {





@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is HomeState);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'HomeState()';
}


}

/// @nodoc
class $HomeStateCopyWith<$Res>  {
$HomeStateCopyWith(HomeState _, $Res Function(HomeState) __);
}


/// Adds pattern-matching-related methods to [HomeState].
extension HomeStatePatterns on HomeState {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( _Loading value)?  loading,TResult Function( _Success value)?  success,TResult Function( _Empty value)?  empty,TResult Function( _Error value)?  error,required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Loading() when loading != null:
return loading(_that);case _Success() when success != null:
return success(_that);case _Empty() when empty != null:
return empty(_that);case _Error() when error != null:
return error(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( _Loading value)  loading,required TResult Function( _Success value)  success,required TResult Function( _Empty value)  empty,required TResult Function( _Error value)  error,}){
final _that = this;
switch (_that) {
case _Loading():
return loading(_that);case _Success():
return success(_that);case _Empty():
return empty(_that);case _Error():
return error(_that);}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( _Loading value)?  loading,TResult? Function( _Success value)?  success,TResult? Function( _Empty value)?  empty,TResult? Function( _Error value)?  error,}){
final _that = this;
switch (_that) {
case _Loading() when loading != null:
return loading(_that);case _Success() when success != null:
return success(_that);case _Empty() when empty != null:
return empty(_that);case _Error() when error != null:
return error(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  loading,TResult Function( List<Restaurant> popularNearYou,  List<Restaurant> fastestDelivery,  List<Restaurant> newOnFoodie,  List<Restaurant> topRated,  List<Restaurant> favoriteRestaurants,  List<PromoBanner> promos,  List<CuisineType> popularCuisines,  CuisineType? selectedCuisine,  String deliveryLabel,  bool isLoadingMore,  bool hasMore)?  success,TResult Function( String deliveryLabel)?  empty,TResult Function( String message)?  error,required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Loading() when loading != null:
return loading();case _Success() when success != null:
return success(_that.popularNearYou,_that.fastestDelivery,_that.newOnFoodie,_that.topRated,_that.favoriteRestaurants,_that.promos,_that.popularCuisines,_that.selectedCuisine,_that.deliveryLabel,_that.isLoadingMore,_that.hasMore);case _Empty() when empty != null:
return empty(_that.deliveryLabel);case _Error() when error != null:
return error(_that.message);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  loading,required TResult Function( List<Restaurant> popularNearYou,  List<Restaurant> fastestDelivery,  List<Restaurant> newOnFoodie,  List<Restaurant> topRated,  List<Restaurant> favoriteRestaurants,  List<PromoBanner> promos,  List<CuisineType> popularCuisines,  CuisineType? selectedCuisine,  String deliveryLabel,  bool isLoadingMore,  bool hasMore)  success,required TResult Function( String deliveryLabel)  empty,required TResult Function( String message)  error,}) {final _that = this;
switch (_that) {
case _Loading():
return loading();case _Success():
return success(_that.popularNearYou,_that.fastestDelivery,_that.newOnFoodie,_that.topRated,_that.favoriteRestaurants,_that.promos,_that.popularCuisines,_that.selectedCuisine,_that.deliveryLabel,_that.isLoadingMore,_that.hasMore);case _Empty():
return empty(_that.deliveryLabel);case _Error():
return error(_that.message);}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  loading,TResult? Function( List<Restaurant> popularNearYou,  List<Restaurant> fastestDelivery,  List<Restaurant> newOnFoodie,  List<Restaurant> topRated,  List<Restaurant> favoriteRestaurants,  List<PromoBanner> promos,  List<CuisineType> popularCuisines,  CuisineType? selectedCuisine,  String deliveryLabel,  bool isLoadingMore,  bool hasMore)?  success,TResult? Function( String deliveryLabel)?  empty,TResult? Function( String message)?  error,}) {final _that = this;
switch (_that) {
case _Loading() when loading != null:
return loading();case _Success() when success != null:
return success(_that.popularNearYou,_that.fastestDelivery,_that.newOnFoodie,_that.topRated,_that.favoriteRestaurants,_that.promos,_that.popularCuisines,_that.selectedCuisine,_that.deliveryLabel,_that.isLoadingMore,_that.hasMore);case _Empty() when empty != null:
return empty(_that.deliveryLabel);case _Error() when error != null:
return error(_that.message);case _:
  return null;

}
}

}

/// @nodoc


class _Loading implements HomeState {
  const _Loading();
  






@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Loading);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'HomeState.loading()';
}


}




/// @nodoc


class _Success implements HomeState {
  const _Success({required final  List<Restaurant> popularNearYou, required final  List<Restaurant> fastestDelivery, required final  List<Restaurant> newOnFoodie, required final  List<Restaurant> topRated, required final  List<Restaurant> favoriteRestaurants, required final  List<PromoBanner> promos, required final  List<CuisineType> popularCuisines, required this.selectedCuisine, required this.deliveryLabel, this.isLoadingMore = false, this.hasMore = true}): _popularNearYou = popularNearYou,_fastestDelivery = fastestDelivery,_newOnFoodie = newOnFoodie,_topRated = topRated,_favoriteRestaurants = favoriteRestaurants,_promos = promos,_popularCuisines = popularCuisines;
  

 final  List<Restaurant> _popularNearYou;
 List<Restaurant> get popularNearYou {
  if (_popularNearYou is EqualUnmodifiableListView) return _popularNearYou;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_popularNearYou);
}

 final  List<Restaurant> _fastestDelivery;
 List<Restaurant> get fastestDelivery {
  if (_fastestDelivery is EqualUnmodifiableListView) return _fastestDelivery;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_fastestDelivery);
}

 final  List<Restaurant> _newOnFoodie;
 List<Restaurant> get newOnFoodie {
  if (_newOnFoodie is EqualUnmodifiableListView) return _newOnFoodie;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_newOnFoodie);
}

 final  List<Restaurant> _topRated;
 List<Restaurant> get topRated {
  if (_topRated is EqualUnmodifiableListView) return _topRated;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_topRated);
}

 final  List<Restaurant> _favoriteRestaurants;
 List<Restaurant> get favoriteRestaurants {
  if (_favoriteRestaurants is EqualUnmodifiableListView) return _favoriteRestaurants;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_favoriteRestaurants);
}

 final  List<PromoBanner> _promos;
 List<PromoBanner> get promos {
  if (_promos is EqualUnmodifiableListView) return _promos;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_promos);
}

 final  List<CuisineType> _popularCuisines;
 List<CuisineType> get popularCuisines {
  if (_popularCuisines is EqualUnmodifiableListView) return _popularCuisines;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_popularCuisines);
}

 final  CuisineType? selectedCuisine;
 final  String deliveryLabel;
@JsonKey() final  bool isLoadingMore;
@JsonKey() final  bool hasMore;

/// Create a copy of HomeState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SuccessCopyWith<_Success> get copyWith => __$SuccessCopyWithImpl<_Success>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Success&&const DeepCollectionEquality().equals(other._popularNearYou, _popularNearYou)&&const DeepCollectionEquality().equals(other._fastestDelivery, _fastestDelivery)&&const DeepCollectionEquality().equals(other._newOnFoodie, _newOnFoodie)&&const DeepCollectionEquality().equals(other._topRated, _topRated)&&const DeepCollectionEquality().equals(other._favoriteRestaurants, _favoriteRestaurants)&&const DeepCollectionEquality().equals(other._promos, _promos)&&const DeepCollectionEquality().equals(other._popularCuisines, _popularCuisines)&&(identical(other.selectedCuisine, selectedCuisine) || other.selectedCuisine == selectedCuisine)&&(identical(other.deliveryLabel, deliveryLabel) || other.deliveryLabel == deliveryLabel)&&(identical(other.isLoadingMore, isLoadingMore) || other.isLoadingMore == isLoadingMore)&&(identical(other.hasMore, hasMore) || other.hasMore == hasMore));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(_popularNearYou),const DeepCollectionEquality().hash(_fastestDelivery),const DeepCollectionEquality().hash(_newOnFoodie),const DeepCollectionEquality().hash(_topRated),const DeepCollectionEquality().hash(_favoriteRestaurants),const DeepCollectionEquality().hash(_promos),const DeepCollectionEquality().hash(_popularCuisines),selectedCuisine,deliveryLabel,isLoadingMore,hasMore);

@override
String toString() {
  return 'HomeState.success(popularNearYou: $popularNearYou, fastestDelivery: $fastestDelivery, newOnFoodie: $newOnFoodie, topRated: $topRated, favoriteRestaurants: $favoriteRestaurants, promos: $promos, popularCuisines: $popularCuisines, selectedCuisine: $selectedCuisine, deliveryLabel: $deliveryLabel, isLoadingMore: $isLoadingMore, hasMore: $hasMore)';
}


}

/// @nodoc
abstract mixin class _$SuccessCopyWith<$Res> implements $HomeStateCopyWith<$Res> {
  factory _$SuccessCopyWith(_Success value, $Res Function(_Success) _then) = __$SuccessCopyWithImpl;
@useResult
$Res call({
 List<Restaurant> popularNearYou, List<Restaurant> fastestDelivery, List<Restaurant> newOnFoodie, List<Restaurant> topRated, List<Restaurant> favoriteRestaurants, List<PromoBanner> promos, List<CuisineType> popularCuisines, CuisineType? selectedCuisine, String deliveryLabel, bool isLoadingMore, bool hasMore
});




}
/// @nodoc
class __$SuccessCopyWithImpl<$Res>
    implements _$SuccessCopyWith<$Res> {
  __$SuccessCopyWithImpl(this._self, this._then);

  final _Success _self;
  final $Res Function(_Success) _then;

/// Create a copy of HomeState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? popularNearYou = null,Object? fastestDelivery = null,Object? newOnFoodie = null,Object? topRated = null,Object? favoriteRestaurants = null,Object? promos = null,Object? popularCuisines = null,Object? selectedCuisine = freezed,Object? deliveryLabel = null,Object? isLoadingMore = null,Object? hasMore = null,}) {
  return _then(_Success(
popularNearYou: null == popularNearYou ? _self._popularNearYou : popularNearYou // ignore: cast_nullable_to_non_nullable
as List<Restaurant>,fastestDelivery: null == fastestDelivery ? _self._fastestDelivery : fastestDelivery // ignore: cast_nullable_to_non_nullable
as List<Restaurant>,newOnFoodie: null == newOnFoodie ? _self._newOnFoodie : newOnFoodie // ignore: cast_nullable_to_non_nullable
as List<Restaurant>,topRated: null == topRated ? _self._topRated : topRated // ignore: cast_nullable_to_non_nullable
as List<Restaurant>,favoriteRestaurants: null == favoriteRestaurants ? _self._favoriteRestaurants : favoriteRestaurants // ignore: cast_nullable_to_non_nullable
as List<Restaurant>,promos: null == promos ? _self._promos : promos // ignore: cast_nullable_to_non_nullable
as List<PromoBanner>,popularCuisines: null == popularCuisines ? _self._popularCuisines : popularCuisines // ignore: cast_nullable_to_non_nullable
as List<CuisineType>,selectedCuisine: freezed == selectedCuisine ? _self.selectedCuisine : selectedCuisine // ignore: cast_nullable_to_non_nullable
as CuisineType?,deliveryLabel: null == deliveryLabel ? _self.deliveryLabel : deliveryLabel // ignore: cast_nullable_to_non_nullable
as String,isLoadingMore: null == isLoadingMore ? _self.isLoadingMore : isLoadingMore // ignore: cast_nullable_to_non_nullable
as bool,hasMore: null == hasMore ? _self.hasMore : hasMore // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc


class _Empty implements HomeState {
  const _Empty({required this.deliveryLabel});
  

 final  String deliveryLabel;

/// Create a copy of HomeState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EmptyCopyWith<_Empty> get copyWith => __$EmptyCopyWithImpl<_Empty>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Empty&&(identical(other.deliveryLabel, deliveryLabel) || other.deliveryLabel == deliveryLabel));
}


@override
int get hashCode => Object.hash(runtimeType,deliveryLabel);

@override
String toString() {
  return 'HomeState.empty(deliveryLabel: $deliveryLabel)';
}


}

/// @nodoc
abstract mixin class _$EmptyCopyWith<$Res> implements $HomeStateCopyWith<$Res> {
  factory _$EmptyCopyWith(_Empty value, $Res Function(_Empty) _then) = __$EmptyCopyWithImpl;
@useResult
$Res call({
 String deliveryLabel
});




}
/// @nodoc
class __$EmptyCopyWithImpl<$Res>
    implements _$EmptyCopyWith<$Res> {
  __$EmptyCopyWithImpl(this._self, this._then);

  final _Empty _self;
  final $Res Function(_Empty) _then;

/// Create a copy of HomeState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? deliveryLabel = null,}) {
  return _then(_Empty(
deliveryLabel: null == deliveryLabel ? _self.deliveryLabel : deliveryLabel // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class _Error implements HomeState {
  const _Error({required this.message});
  

 final  String message;

/// Create a copy of HomeState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ErrorCopyWith<_Error> get copyWith => __$ErrorCopyWithImpl<_Error>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Error&&(identical(other.message, message) || other.message == message));
}


@override
int get hashCode => Object.hash(runtimeType,message);

@override
String toString() {
  return 'HomeState.error(message: $message)';
}


}

/// @nodoc
abstract mixin class _$ErrorCopyWith<$Res> implements $HomeStateCopyWith<$Res> {
  factory _$ErrorCopyWith(_Error value, $Res Function(_Error) _then) = __$ErrorCopyWithImpl;
@useResult
$Res call({
 String message
});




}
/// @nodoc
class __$ErrorCopyWithImpl<$Res>
    implements _$ErrorCopyWith<$Res> {
  __$ErrorCopyWithImpl(this._self, this._then);

  final _Error _self;
  final $Res Function(_Error) _then;

/// Create a copy of HomeState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? message = null,}) {
  return _then(_Error(
message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
