import 'package:flutter_test/flutter_test.dart';
import 'package:foodie/features/cart/data/model/cart.dart';
import 'package:foodie/features/cart/data/model/cart_item.dart';

void main() {
  group('Cart kobo math & promo rules', () {
    test('calculates subtotal, delivery fee, tax, discount and total in kobo',
        () {
      const cart = Cart(
        restaurantId: 'rest-1',
        restaurantName: 'Ofe Nsala Kitchen',
        promoCode: 'WELCOME10',
        items: [
          CartItem(
            id: '1',
            dishId: 'dish-1',
            restaurantId: 'rest-1',
            dishName: 'Ofe Nsala & Pounded Yam',
            description: 'Catfish white soup',
            imageUrl: '',
            basePriceKobo: 550000, // ₦5,500
            quantity: 2, // ₦11,000 subtotal
          ),
        ],
      );

      expect(cart.subtotalKobo, 1100000);
      expect(cart.calculatedDeliveryFeeKobo, 0); // Free above ₦10,000
      expect(cart.discountKobo, 110000); // 10% of ₦11,000 = ₦1,100
      expect(cart.calculatedTaxKobo, 88000); // 8% = ₦880
      expect(cart.totalKobo, 1100000 + 0 + 88000 - 110000);
    });
  });
}
