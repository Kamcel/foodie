import 'dart:typed_data';
import 'package:foodie_core/foodie_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class KitchenCategory {
  final String id;
  final String name;
  final int sortOrder;
  final bool isActive;

  const KitchenCategory({
    required this.id,
    required this.name,
    required this.sortOrder,
    required this.isActive,
  });

  factory KitchenCategory.fromJson(Map<String, dynamic> json) {
    return KitchenCategory(
      id: json['id'].toString(),
      name: json['name']?.toString() ?? '',
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
      isActive: json['is_active'] as bool? ?? true,
    );
  }
}

class KitchenMenuItem {
  final String id;
  final String restaurantId;
  final String categoryId;
  final String name;
  final String description;
  final String? imageUrl;
  final int basePriceKobo;
  final bool isAvailable;

  const KitchenMenuItem({
    required this.id,
    required this.restaurantId,
    required this.categoryId,
    required this.name,
    required this.description,
    this.imageUrl,
    required this.basePriceKobo,
    required this.isAvailable,
  });

  factory KitchenMenuItem.fromJson(Map<String, dynamic> json) {
    return KitchenMenuItem(
      id: json['id'].toString(),
      restaurantId: json['restaurant_id'].toString(),
      categoryId: json['category_id'].toString(),
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      imageUrl: json['image_url']?.toString(),
      basePriceKobo: (json['base_price_kobo'] as num?)?.toInt() ?? 0,
      isAvailable: json['is_available'] as bool? ?? true,
    );
  }
}

class KitchenMenuRepository {
  Future<(List<KitchenCategory>, List<KitchenMenuItem>)> fetchMenu(
    String restaurantId,
  ) async {
    if (!FoodieSupabase.isInitialized) return (const <KitchenCategory>[], const <KitchenMenuItem>[]);

    final results = await Future.wait([
      FoodieSupabase.client
          .from('menu_categories')
          .select()
          .eq('restaurant_id', restaurantId)
          .order('sort_order', ascending: true),
      FoodieSupabase.client
          .from('menu_items')
          .select()
          .eq('restaurant_id', restaurantId)
          .order('sort_order', ascending: true),
    ]);

    final categories = (results[0] as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(KitchenCategory.fromJson)
        .toList();
    final items = (results[1] as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(KitchenMenuItem.fromJson)
        .toList();

    return (categories, items);
  }

  Future<void> toggleAvailability(String itemId, bool isAvailable) async {
    await FoodieSupabase.client
        .from('menu_items')
        .update({'is_available': isAvailable})
        .eq('id', itemId);
  }

  Future<void> createCategory(String restaurantId, String name) async {
    await FoodieSupabase.client.from('menu_categories').insert({
      'restaurant_id': restaurantId,
      'name': name.trim(),
    });
  }

  Future<void> upsertMenuItem({
    String? id,
    required String restaurantId,
    required String categoryId,
    required String name,
    required String description,
    required int basePriceKobo,
    String? imageUrl,
  }) async {
    final payload = {
      'restaurant_id': restaurantId,
      'category_id': categoryId,
      'name': name.trim(),
      'description': description.trim(),
      'base_price_kobo': basePriceKobo,
      'image_url': ?imageUrl,
    };

    if (id == null) {
      await FoodieSupabase.client.from('menu_items').insert(payload);
    } else {
      await FoodieSupabase.client.from('menu_items').update(payload).eq('id', id);
    }
  }

  Future<String> uploadMenuImage({
    required String restaurantId,
    required Uint8List bytes,
    required String fileExt,
  }) async {
    final path = '$restaurantId/${DateTime.now().millisecondsSinceEpoch}.$fileExt';
    await FoodieSupabase.client.storage.from('menu-images').uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(upsert: true),
        );
    return FoodieSupabase.client.storage.from('menu-images').getPublicUrl(path);
  }
}
