import 'package:flutter/foundation.dart';
import 'package:foodie/features/cart/data/model/cart.dart';
import 'package:foodie/features/cart/data/model/cart_item.dart';
import 'package:foodie/features/cart/data/storage/cart_storage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'cart_notifier.g.dart';

@riverpod
class CartNotifier extends _$CartNotifier {
  final _storage = CartStorage.instance;

  @override
  Cart build() {
    return _storage.loadCart();
  }

  bool wouldReplaceRestaurant(String incomingRestaurantId) {
    if (state.items.isEmpty || incomingRestaurantId.isEmpty) return false;
    final currentRestId = state.restaurantId ?? state.items.first.restaurantId;
    return currentRestId.isNotEmpty && currentRestId != incomingRestaurantId;
  }

  void replaceCartWithItem(CartItem item) {
    state = Cart(
      items: [item],
      restaurantId: item.restaurantId,
      restaurantName: item.restaurantName,
    );
    _storage.saveCart(state).catchError((e) {
      debugPrint('CartNotifier.replaceCartWithItem: ERROR saving cart - $e');
    });
  }

  void addItem(CartItem item) {
    debugPrint(
        'CartNotifier.addItem: incoming ${item.dishName} qty:${item.quantity}');
    final existingIndex = state.items.indexWhere((element) =>
        element.dishId == item.dishId &&
        element.selectedSize == item.selectedSize);

    List<CartItem> updatedItems;

    if (existingIndex != -1) {
      updatedItems = state.items.map((element) {
        if (element.dishId == item.dishId &&
            element.selectedSize == item.selectedSize) {
          return element.copyWith(quantity: element.quantity + item.quantity);
        }
        return element;
      }).toList();
    } else {
      updatedItems = [...state.items, item];
    }

    state = state.copyWith(
      items: updatedItems,
      restaurantId: item.restaurantId.isNotEmpty
          ? item.restaurantId
          : state.restaurantId,
      restaurantName: item.restaurantName.isNotEmpty
          ? item.restaurantName
          : state.restaurantName,
    );
    _storage.saveCart(state).then((_) {
      debugPrint('CartNotifier.addItem: cart saved to storage');
    }).catchError((e) {
      debugPrint('CartNotifier.addItem: ERROR saving cart - $e');
    });
  }

  void removeItem(String itemId) {
    final updatedItems =
        state.items.where((item) => item.id != itemId).toList();
    state = updatedItems.isEmpty
        ? const Cart(items: [])
        : state.copyWith(items: updatedItems);
    _storage.saveCart(state).catchError((e) {
      debugPrint('CartNotifier.removeItem: ERROR saving cart - $e');
    });
  }

  void incrementItem(String itemId) {
    final updatedItems = state.items.map((item) {
      if (item.id == itemId) {
        return item.copyWith(quantity: item.quantity + 1);
      }
      return item;
    }).toList();

    state = state.copyWith(items: updatedItems);
    _storage.saveCart(state).catchError((e) {
      debugPrint('CartNotifier.incrementItem: ERROR saving cart - $e');
    });
  }

  void decrementItem(String itemId) {
    final targetItem = state.items.firstWhere((item) => item.id == itemId);

    if (targetItem.quantity <= 1) {
      removeItem(itemId);
      return;
    }

    final updatedItems = state.items.map((item) {
      if (item.id == itemId) {
        return item.copyWith(quantity: item.quantity - 1);
      }
      return item;
    }).toList();

    state = state.copyWith(items: updatedItems);
    _storage.saveCart(state).catchError((e) {
      debugPrint('CartNotifier.decrementItem: ERROR saving cart - $e');
    });
  }

  void applyPromoCode(String code) {
    final cleanCode = code.trim().toUpperCase();
    if (cleanCode == 'SAVE10' || cleanCode == 'WELCOME10') {
      state = state.copyWith(promoCode: cleanCode);
      _storage.saveCart(state).catchError((e) {
        debugPrint('CartNotifier.applyPromoCode: ERROR saving cart - $e');
      });
    }
  }

  void clearCart() {
    state = const Cart(items: []);
    _storage.saveCart(state).catchError((e) {
      debugPrint('CartNotifier.clearCart: ERROR saving cart - $e');
    });
  }
}
