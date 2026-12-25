import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foodie/features/cart/data/model/cart_item.dart';
import 'package:foodie/features/cart/presentation/providers/cart_notifier.dart';
import 'package:go_router/go_router.dart';
import 'package:foodie/core/router/routes.dart';
import 'package:foodie/features/dish/data/models/dish.dart';
import 'package:foodie/features/dish/data/models/dish_list_state.dart';
import 'package:foodie/features/dish/presentation/providers/dish_notifier.dart';
import 'package:foodie/features/dish/presentation/widgets/dish_empty.dart';
import 'package:foodie/features/dish/presentation/widgets/dish_error.dart';
import 'package:foodie/features/dish/presentation/widgets/dish_loading.dart';
import 'package:foodie/features/dish/presentation/widgets/dish_success.dart';

class DishDetailScreen extends ConsumerStatefulWidget {
  final Dish dish;
  const DishDetailScreen({super.key, required this.dish});

  @override
  ConsumerState<DishDetailScreen> createState() => _DishDetailScreenState();
}

class _DishDetailScreenState extends ConsumerState<DishDetailScreen> {
  final _noteController = TextEditingController();
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(dishProvider.notifier).initializeDish(widget.dish);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(dishProvider);
    final notifier = ref.read(dishProvider.notifier);
    return Scaffold(
      body: SafeArea(
        child: state.map(
          loading: (_) => const DishLoading(),
          empty: (_) => const DishEmpty(),
          error: (e) => DishError(
            message: e.message,
            onRetry: () => ref.read(dishProvider.notifier).loadDishes(),
          ),
          success: (s) => DishSuccess(
            dish: s.dish,
            totalPrice: notifier.totalPrice,
            isOrderable: notifier.isOrderable,
            quantity: s.quantity,
            selectedSize: s.selectedSize,
            selectedToppings: s.selectedToppings,
            onSizeSelected: (size) => notifier.sizeSelection(size),
            onToppingToggled: (topping) => notifier.toppingSelection(topping),
            onIncrement: () => notifier.incrementQuantity(),
            onDecrement: () => notifier.decrementQuantity(),
            onAddToCart: () async {
              final cartNotifier = ref.read(cartProvider.notifier);
              final incomingItem = CartItem(
                id: '${s.dish.id}_${DateTime.now().millisecondsSinceEpoch}',
                dishId: s.dish.id,
                restaurantId: s.dish.restaurantId,
                dishName: s.dish.name,
                description: s.dish.description,
                imageUrl: s.dish.imageUrl,
                basePriceKobo: notifier.totalPrice ~/ s.quantity,
                quantity: s.quantity,
                note: s.note,
              );

              if (cartNotifier.wouldReplaceRestaurant(s.dish.restaurantId)) {
                final shouldReplace = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Replace cart items?'),
                    content: const Text(
                      'Your cart contains dishes from another restaurant. '
                      'Adding this dish will clear your existing cart.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Cancel'),
                      ),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Replace Cart'),
                      ),
                    ],
                  ),
                );
                if (shouldReplace != true || !context.mounted) return;
                cartNotifier.replaceCartWithItem(incomingItem);
              } else {
                notifier.addTocart(incomingItem);
              }

              if (context.mounted) {
                context.pushNamed(Routes.cartName);
              }
            },
            noteController: _noteController,
            onChanged: (text) => notifier.setNote(text),
          ),
        ),
      ),
    );
  }
}
