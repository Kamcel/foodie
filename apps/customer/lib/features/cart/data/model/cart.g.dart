// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cart.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Cart _$CartFromJson(Map<String, dynamic> json) => _Cart(
  items:
      (json['items'] as List<dynamic>?)
          ?.map((e) => CartItem.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  restaurantId: json['restaurantId'] as String?,
  restaurantName: json['restaurantName'] as String?,
  minimumOrderKobo: (json['minimumOrderKobo'] as num?)?.toInt() ?? 0,
  promoCode: json['promoCode'] as String?,
  deliveryFeeKobo: (json['deliveryFeeKobo'] as num?)?.toInt() ?? 0,
  taxFeeKobo: (json['taxFeeKobo'] as num?)?.toInt() ?? 0,
);

Map<String, dynamic> _$CartToJson(_Cart instance) => <String, dynamic>{
  'items': instance.items,
  'restaurantId': instance.restaurantId,
  'restaurantName': instance.restaurantName,
  'minimumOrderKobo': instance.minimumOrderKobo,
  'promoCode': instance.promoCode,
  'deliveryFeeKobo': instance.deliveryFeeKobo,
  'taxFeeKobo': instance.taxFeeKobo,
};
