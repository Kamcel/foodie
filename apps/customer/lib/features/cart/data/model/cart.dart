import 'package:foodie/core/utils/money_formatter.dart';
import 'package:foodie/features/cart/data/model/cart_item.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'cart.freezed.dart';
part 'cart.g.dart';

@freezed
abstract class Cart with _$Cart {
  const Cart._(); // Required for computed SVTL properties

  const factory Cart({
    @Default([]) List<CartItem> items,
    String? restaurantId,
    String? restaurantName,
    @Default(0) int minimumOrderKobo,
    String? promoCode,
    @Default(0) int deliveryFeeKobo,
    @Default(0) int taxFeeKobo,
  }) = _Cart;

  factory Cart.fromJson(Map<String, dynamic> json) => _$CartFromJson(json);

  // ── SVTL DATA TRANSFORMATIONS ───────────────────────────
  /// Subtotal in kobo
  int get subtotalKobo =>
      items.fold(0, (sum, item) => sum + (item.basePriceKobo * item.quantity));

  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);

  /// Discount in kobo
  int get discountKobo {
    if (promoCode == 'SAVE10' || promoCode == 'WELCOME10') {
      return (subtotalKobo * 0.1).round(); // 10% discount
    }
    return 0;
  }

  bool get meetsMinimumOrder =>
      minimumOrderKobo == 0 || subtotalKobo >= minimumOrderKobo;

  /// Tax: 8% of subtotal in kobo
  int get calculatedTaxKobo => (subtotalKobo * 0.08).round();

  /// Delivery fee: free above ₦10,000 (1_000_000 kobo), else ₦1,500 (150_000 kobo)
  int get calculatedDeliveryFeeKobo =>
      subtotalKobo > 1000000 ? 0 : 150000;

  /// Grand total in kobo
  int get totalKobo =>
      subtotalKobo + calculatedDeliveryFeeKobo + calculatedTaxKobo -
      discountKobo;

  // ── Formatted display helpers ────────────────────────────
  String get formattedSubtotal => MoneyFormatter.formatKobo(subtotalKobo);
  String get formattedDeliveryFee =>
      MoneyFormatter.formatKobo(calculatedDeliveryFeeKobo);
  String get formattedTax => MoneyFormatter.formatKobo(calculatedTaxKobo);
  String get formattedDiscount => MoneyFormatter.formatKobo(discountKobo);
  String get formattedTotal => MoneyFormatter.formatKobo(totalKobo);
}
