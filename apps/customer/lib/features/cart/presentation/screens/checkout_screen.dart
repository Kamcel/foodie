import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foodie/core/router/routes.dart';
import 'package:foodie/core/theme/app_dimensions.dart';
import 'package:foodie/core/utils/money_formatter.dart';
import 'package:foodie/core/widgets/app_button.dart';
import 'package:foodie/core/widgets/app_snackbar.dart';
import 'package:foodie/core/widgets/custom_app_bar.dart';
import 'package:foodie/features/cart/presentation/providers/cart_notifier.dart';
import 'package:foodie/features/orders/data/models/order.dart';
import 'package:foodie/features/orders/data/models/order_status.dart';
import 'package:foodie/features/orders/presentation/providers/order_notifier.dart';
import 'package:foodie_core/foodie_core.dart' show FoodieSupabase;
import 'package:go_router/go_router.dart';

enum CheckoutPaymentMethod { paystack, cod }

class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({super.key});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _addressController =
      TextEditingController(text: '14 Awka Road, GRA, Onitsha');
  CheckoutPaymentMethod _paymentMethod = CheckoutPaymentMethod.paystack;
  bool _isSubmitting = false;

  static const int _platformFeeKobo = 20000; // ₦200
  static const int _codNewCustomerCapKobo = 1000000; // ₦10,000

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _placeOrder() async {
    final cart = ref.read(cartProvider);
    if (cart.items.isEmpty) return;
    if (_addressController.text.trim().isEmpty) {
      AppSnackbar.show(
        context,
        message: 'Please enter a delivery address',
        type: SnackbarType.error,
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final grandTotalKobo = cart.totalKobo + _platformFeeKobo;
      String orderId = 'FD-${DateTime.now().millisecondsSinceEpoch}';

      if (FoodieSupabase.isInitialized && FoodieSupabase.isAuthenticated) {
        final res = await FoodieSupabase.client.functions.invoke(
          'place_order',
          body: {
            'restaurant_id': cart.restaurantId ?? cart.items.first.restaurantId,
            'payment_method':
                _paymentMethod == CheckoutPaymentMethod.paystack ? 'paystack' : 'cod',
            if (cart.promoCode != null) 'promo_code': cart.promoCode,
            'items': cart.items
                .map((i) => {'menu_item_id': i.dishId, 'quantity': i.quantity})
                .toList(),
          },
        );
        final data = res.data as Map<String, dynamic>?;
        if (data?['order_id'] != null) {
          orderId = data!['order_id'].toString();
        }
      }

      final newOrder = Order(
        id: orderId,
        restaurantName: cart.restaurantName?.isNotEmpty == true
            ? cart.restaurantName!
            : 'Foodie Partner Kitchen',
        restaurantImageUrl: cart.items.first.imageUrl,
        items: List.from(cart.items),
        status: OrderStatus.active,
        createdAt: DateTime.now().toUtc(),
        totalKobo: grandTotalKobo,
        riderName: 'Awaiting Courier',
        deliveryAddress: _addressController.text.trim(),
        estimatedDeliveryTime: '25-35 mins',
      );

      await ref
          .read(orderProvider.notifier)
          .checkoutCartToActiveOrder(newOrder);
      ref.read(cartProvider.notifier).clearCart();

      if (!mounted) return;
      context.go(Routes.orderScreen);
    } catch (e) {
      if (!mounted) return;
      AppSnackbar.show(
        context,
        message: 'Could not place order: $e',
        type: SnackbarType.error,
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final grandTotalKobo = cart.totalKobo + _platformFeeKobo;
    final codOverCap = grandTotalKobo > _codNewCustomerCapKobo;

    return Scaffold(
      appBar: const CustomAppBar(title: 'Checkout', showBack: true),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppDimensions.spaceMD),
          children: [
            Text('Delivery Address', style: textTheme.titleMedium),
            const SizedBox(height: AppDimensions.spaceXS),
            TextField(
              controller: _addressController,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: 'Street, area, landmark (e.g. Onitsha / Lagos / Abuja)',
                prefixIcon: const Icon(Icons.location_on_outlined),
                filled: true,
                fillColor: colors.surfaceContainer,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMD),
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.spaceLG),
            Text('Payment Method', style: textTheme.titleMedium),
            const SizedBox(height: AppDimensions.spaceXS),
            RadioGroup<CheckoutPaymentMethod>(
              groupValue: _paymentMethod,
              onChanged: (v) {
                if (v != null) setState(() => _paymentMethod = v);
              },
              child: Column(
                children: [
                  RadioListTile<CheckoutPaymentMethod>(
                    value: CheckoutPaymentMethod.paystack,
                    title: const Text('Paystack (Card / Bank Transfer)'),
                    subtitle: const Text('Instant verification & automatic refunds'),
                  ),
                  RadioListTile<CheckoutPaymentMethod>(
                    value: CheckoutPaymentMethod.cod,
                    title: const Text('Cash on Delivery'),
                    subtitle: Text(
                      codOverCap
                          ? 'First-time COD capped at ₦10,000'
                          : 'Pay courier upon arrival with 4-digit PIN',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.spaceLG),
            Container(
              padding: const EdgeInsets.all(AppDimensions.spaceMD),
              decoration: BoxDecoration(
                color: colors.surfaceContainer,
                borderRadius: BorderRadius.circular(AppDimensions.radiusMD),
              ),
              child: Column(
                children: [
                  _row('Subtotal', cart.formattedSubtotal),
                  const SizedBox(height: AppDimensions.spaceXS),
                  _row('Delivery Fee', cart.formattedDeliveryFee),
                  const SizedBox(height: AppDimensions.spaceXS),
                  _row('Platform Fee',
                      MoneyFormatter.formatKobo(_platformFeeKobo)),
                  const SizedBox(height: AppDimensions.spaceXS),
                  _row('VAT', cart.formattedTax),
                  if (cart.discountKobo > 0) ...[
                    const SizedBox(height: AppDimensions.spaceXS),
                    _row('Discount (${cart.promoCode})', '-${cart.formattedDiscount}'),
                  ],
                  const Divider(height: AppDimensions.spaceMD),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Total', style: textTheme.titleMedium),
                      Text(
                        MoneyFormatter.formatKobo(grandTotalKobo),
                        style: textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.spaceLG),
            AppButton(
              label:
                  'Place Order • ${MoneyFormatter.formatKobo(grandTotalKobo)}',
              isLoading: _isSubmitting,
              isEnabled: cart.items.isNotEmpty && !_isSubmitting,
              onPressed: _placeOrder,
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [Text(label), Text(value)],
    );
  }
}
