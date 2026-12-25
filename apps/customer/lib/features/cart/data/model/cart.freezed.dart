// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'cart.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Cart {

 List<CartItem> get items; String? get restaurantId; String? get restaurantName; int get minimumOrderKobo; String? get promoCode; int get deliveryFeeKobo; int get taxFeeKobo;
/// Create a copy of Cart
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CartCopyWith<Cart> get copyWith => _$CartCopyWithImpl<Cart>(this as Cart, _$identity);

  /// Serializes this Cart to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Cart&&const DeepCollectionEquality().equals(other.items, items)&&(identical(other.restaurantId, restaurantId) || other.restaurantId == restaurantId)&&(identical(other.restaurantName, restaurantName) || other.restaurantName == restaurantName)&&(identical(other.minimumOrderKobo, minimumOrderKobo) || other.minimumOrderKobo == minimumOrderKobo)&&(identical(other.promoCode, promoCode) || other.promoCode == promoCode)&&(identical(other.deliveryFeeKobo, deliveryFeeKobo) || other.deliveryFeeKobo == deliveryFeeKobo)&&(identical(other.taxFeeKobo, taxFeeKobo) || other.taxFeeKobo == taxFeeKobo));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(items),restaurantId,restaurantName,minimumOrderKobo,promoCode,deliveryFeeKobo,taxFeeKobo);

@override
String toString() {
  return 'Cart(items: $items, restaurantId: $restaurantId, restaurantName: $restaurantName, minimumOrderKobo: $minimumOrderKobo, promoCode: $promoCode, deliveryFeeKobo: $deliveryFeeKobo, taxFeeKobo: $taxFeeKobo)';
}


}

/// @nodoc
abstract mixin class $CartCopyWith<$Res>  {
  factory $CartCopyWith(Cart value, $Res Function(Cart) _then) = _$CartCopyWithImpl;
@useResult
$Res call({
 List<CartItem> items, String? restaurantId, String? restaurantName, int minimumOrderKobo, String? promoCode, int deliveryFeeKobo, int taxFeeKobo
});




}
/// @nodoc
class _$CartCopyWithImpl<$Res>
    implements $CartCopyWith<$Res> {
  _$CartCopyWithImpl(this._self, this._then);

  final Cart _self;
  final $Res Function(Cart) _then;

/// Create a copy of Cart
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? items = null,Object? restaurantId = freezed,Object? restaurantName = freezed,Object? minimumOrderKobo = null,Object? promoCode = freezed,Object? deliveryFeeKobo = null,Object? taxFeeKobo = null,}) {
  return _then(_self.copyWith(
items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<CartItem>,restaurantId: freezed == restaurantId ? _self.restaurantId : restaurantId // ignore: cast_nullable_to_non_nullable
as String?,restaurantName: freezed == restaurantName ? _self.restaurantName : restaurantName // ignore: cast_nullable_to_non_nullable
as String?,minimumOrderKobo: null == minimumOrderKobo ? _self.minimumOrderKobo : minimumOrderKobo // ignore: cast_nullable_to_non_nullable
as int,promoCode: freezed == promoCode ? _self.promoCode : promoCode // ignore: cast_nullable_to_non_nullable
as String?,deliveryFeeKobo: null == deliveryFeeKobo ? _self.deliveryFeeKobo : deliveryFeeKobo // ignore: cast_nullable_to_non_nullable
as int,taxFeeKobo: null == taxFeeKobo ? _self.taxFeeKobo : taxFeeKobo // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [Cart].
extension CartPatterns on Cart {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Cart value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Cart() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Cart value)  $default,){
final _that = this;
switch (_that) {
case _Cart():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Cart value)?  $default,){
final _that = this;
switch (_that) {
case _Cart() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<CartItem> items,  String? restaurantId,  String? restaurantName,  int minimumOrderKobo,  String? promoCode,  int deliveryFeeKobo,  int taxFeeKobo)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Cart() when $default != null:
return $default(_that.items,_that.restaurantId,_that.restaurantName,_that.minimumOrderKobo,_that.promoCode,_that.deliveryFeeKobo,_that.taxFeeKobo);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<CartItem> items,  String? restaurantId,  String? restaurantName,  int minimumOrderKobo,  String? promoCode,  int deliveryFeeKobo,  int taxFeeKobo)  $default,) {final _that = this;
switch (_that) {
case _Cart():
return $default(_that.items,_that.restaurantId,_that.restaurantName,_that.minimumOrderKobo,_that.promoCode,_that.deliveryFeeKobo,_that.taxFeeKobo);case _:
  throw StateError('Unexpected subclass');

}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<CartItem> items,  String? restaurantId,  String? restaurantName,  int minimumOrderKobo,  String? promoCode,  int deliveryFeeKobo,  int taxFeeKobo)?  $default,) {final _that = this;
switch (_that) {
case _Cart() when $default != null:
return $default(_that.items,_that.restaurantId,_that.restaurantName,_that.minimumOrderKobo,_that.promoCode,_that.deliveryFeeKobo,_that.taxFeeKobo);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Cart extends Cart {
  const _Cart({final  List<CartItem> items = const [], this.restaurantId, this.restaurantName, this.minimumOrderKobo = 0, this.promoCode, this.deliveryFeeKobo = 0, this.taxFeeKobo = 0}): _items = items,super._();
  factory _Cart.fromJson(Map<String, dynamic> json) => _$CartFromJson(json);

 final  List<CartItem> _items;
@override@JsonKey() List<CartItem> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}

@override final  String? restaurantId;
@override final  String? restaurantName;
@override@JsonKey() final  int minimumOrderKobo;
@override final  String? promoCode;
@override@JsonKey() final  int deliveryFeeKobo;
@override@JsonKey() final  int taxFeeKobo;

/// Create a copy of Cart
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CartCopyWith<_Cart> get copyWith => __$CartCopyWithImpl<_Cart>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CartToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Cart&&const DeepCollectionEquality().equals(other._items, _items)&&(identical(other.restaurantId, restaurantId) || other.restaurantId == restaurantId)&&(identical(other.restaurantName, restaurantName) || other.restaurantName == restaurantName)&&(identical(other.minimumOrderKobo, minimumOrderKobo) || other.minimumOrderKobo == minimumOrderKobo)&&(identical(other.promoCode, promoCode) || other.promoCode == promoCode)&&(identical(other.deliveryFeeKobo, deliveryFeeKobo) || other.deliveryFeeKobo == deliveryFeeKobo)&&(identical(other.taxFeeKobo, taxFeeKobo) || other.taxFeeKobo == taxFeeKobo));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(_items),restaurantId,restaurantName,minimumOrderKobo,promoCode,deliveryFeeKobo,taxFeeKobo);

@override
String toString() {
  return 'Cart(items: $items, restaurantId: $restaurantId, restaurantName: $restaurantName, minimumOrderKobo: $minimumOrderKobo, promoCode: $promoCode, deliveryFeeKobo: $deliveryFeeKobo, taxFeeKobo: $taxFeeKobo)';
}


}

/// @nodoc
abstract mixin class _$CartCopyWith<$Res> implements $CartCopyWith<$Res> {
  factory _$CartCopyWith(_Cart value, $Res Function(_Cart) _then) = __$CartCopyWithImpl;
@override @useResult
$Res call({
 List<CartItem> items, String? restaurantId, String? restaurantName, int minimumOrderKobo, String? promoCode, int deliveryFeeKobo, int taxFeeKobo
});




}
/// @nodoc
class __$CartCopyWithImpl<$Res>
    implements _$CartCopyWith<$Res> {
  __$CartCopyWithImpl(this._self, this._then);

  final _Cart _self;
  final $Res Function(_Cart) _then;

/// Create a copy of Cart
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? items = null,Object? restaurantId = freezed,Object? restaurantName = freezed,Object? minimumOrderKobo = null,Object? promoCode = freezed,Object? deliveryFeeKobo = null,Object? taxFeeKobo = null,}) {
  return _then(_Cart(
items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<CartItem>,restaurantId: freezed == restaurantId ? _self.restaurantId : restaurantId // ignore: cast_nullable_to_non_nullable
as String?,restaurantName: freezed == restaurantName ? _self.restaurantName : restaurantName // ignore: cast_nullable_to_non_nullable
as String?,minimumOrderKobo: null == minimumOrderKobo ? _self.minimumOrderKobo : minimumOrderKobo // ignore: cast_nullable_to_non_nullable
as int,promoCode: freezed == promoCode ? _self.promoCode : promoCode // ignore: cast_nullable_to_non_nullable
as String?,deliveryFeeKobo: null == deliveryFeeKobo ? _self.deliveryFeeKobo : deliveryFeeKobo // ignore: cast_nullable_to_non_nullable
as int,taxFeeKobo: null == taxFeeKobo ? _self.taxFeeKobo : taxFeeKobo // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
