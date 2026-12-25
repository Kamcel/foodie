import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foodie_core/foodie_core.dart';
import 'package:foodie_restaurant/features/auth/presentation/providers/staff_auth_provider.dart';
import 'package:foodie_restaurant/features/menu/data/kitchen_menu_repository.dart';

class KitchenMenuState {
  final LseeStatus status;
  final List<KitchenCategory> categories;
  final List<KitchenMenuItem> items;
  final String? errorMessage;

  const KitchenMenuState({
    this.status = LseeStatus.loading,
    this.categories = const [],
    this.items = const [],
    this.errorMessage,
  });
}

class KitchenMenuNotifier extends Notifier<KitchenMenuState> {
  final _repo = KitchenMenuRepository();

  @override
  KitchenMenuState build() {
    final restaurantId = ref.watch(
      staffAuthProvider.select((s) => s.selectedRestaurantId),
    );
    if (restaurantId != null) {
      Future.microtask(() => loadMenu(restaurantId));
    }
    return const KitchenMenuState(status: LseeStatus.loading);
  }

  Future<void> loadMenu([String? restaurantId]) async {
    final id = restaurantId ?? ref.read(staffAuthProvider).selectedRestaurantId;
    if (id == null) return;
    state = const KitchenMenuState(status: LseeStatus.loading);
    try {
      final (cats, items) = await _repo.fetchMenu(id);
      state = KitchenMenuState(
        status: (cats.isEmpty && items.isEmpty)
            ? LseeStatus.empty
            : LseeStatus.success,
        categories: cats,
        items: items,
      );
    } catch (e) {
      state = KitchenMenuState(
        status: LseeStatus.error,
        errorMessage: e.toString(),
      );
    }
  }

  Future<void> toggleAvailability(String itemId, bool isAvailable) async {
    await _repo.toggleAvailability(itemId, isAvailable);
    await loadMenu();
  }

  Future<void> createCategory(String name) async {
    final id = ref.read(staffAuthProvider).selectedRestaurantId;
    if (id == null) return;
    await _repo.createCategory(id, name);
    await loadMenu();
  }

  Future<void> saveItem({
    String? id,
    required String categoryId,
    required String name,
    required String description,
    required int basePriceKobo,
    Uint8List? imageBytes,
    String imageExt = 'jpg',
  }) async {
    final restaurantId = ref.read(staffAuthProvider).selectedRestaurantId;
    if (restaurantId == null) return;

    String? imageUrl;
    if (imageBytes != null) {
      imageUrl = await _repo.uploadMenuImage(
        restaurantId: restaurantId,
        bytes: imageBytes,
        fileExt: imageExt,
      );
    }

    await _repo.upsertMenuItem(
      id: id,
      restaurantId: restaurantId,
      categoryId: categoryId,
      name: name,
      description: description,
      basePriceKobo: basePriceKobo,
      imageUrl: imageUrl,
    );
    await loadMenu();
  }
}

final kitchenMenuProvider =
    NotifierProvider<KitchenMenuNotifier, KitchenMenuState>(
  KitchenMenuNotifier.new,
);
