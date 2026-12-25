import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foodie_core/foodie_core.dart';
import 'package:foodie_restaurant/features/menu/data/kitchen_menu_repository.dart';
import 'package:foodie_restaurant/features/menu/presentation/providers/kitchen_menu_provider.dart';
import 'package:image_picker/image_picker.dart';

class MenuManagementScreen extends ConsumerWidget {
  const MenuManagementScreen({super.key});

  Future<void> _showAddCategoryDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Menu Category'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: 'Category Name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.isEmpty) return;
    await ref.read(kitchenMenuProvider.notifier).createCategory(name);
  }

  Future<void> _showItemSheet(
    BuildContext context,
    WidgetRef ref,
    List<KitchenCategory> categories, {
    KitchenMenuItem? existing,
  }) async {
    if (categories.isEmpty) {
      AppSnackbar.show(
        context,
        message: 'Create a category first before adding menu items.',
        type: SnackbarType.info,
      );
      return;
    }

    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final priceCtrl = TextEditingController(
      text: existing != null
          ? MoneyFormatter.koboToNaira(existing.basePriceKobo).toStringAsFixed(0)
          : '',
    );
    String selectedCategoryId = existing?.categoryId ?? categories.first.id;
    Uint8List? pickedBytes;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: AppDimensions.spaceMD,
            right: AppDimensions.spaceMD,
            top: AppDimensions.spaceMD,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + AppDimensions.spaceMD,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  existing == null ? 'Add Menu Item' : 'Edit Menu Item',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: AppDimensions.spaceMD),
                DropdownButtonFormField<String>(
                  initialValue: selectedCategoryId,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: categories
                      .map((c) => DropdownMenuItem(
                            value: c.id,
                            child: Text(c.name),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setSheetState(() => selectedCategoryId = v);
                    }
                  },
                ),
                const SizedBox(height: AppDimensions.spaceSM),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Dish Name'),
                ),
                const SizedBox(height: AppDimensions.spaceSM),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
                const SizedBox(height: AppDimensions.spaceSM),
                TextField(
                  controller: priceCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Price (NGN ₦)'),
                ),
                const SizedBox(height: AppDimensions.spaceSM),
                OutlinedButton.icon(
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: Text(
                    pickedBytes != null ? 'Photo Selected' : 'Upload Dish Photo',
                  ),
                  onPressed: () async {
                    final picker = ImagePicker();
                    final file = await picker.pickImage(
                      source: ImageSource.gallery,
                      maxWidth: 1024,
                      imageQuality: 75,
                    );
                    if (file != null) {
                      final bytes = await file.readAsBytes();
                      setSheetState(() => pickedBytes = bytes);
                    }
                  },
                ),
                const SizedBox(height: AppDimensions.spaceMD),
                ElevatedButton(
                  onPressed: () async {
                    final naira = double.tryParse(priceCtrl.text.trim()) ?? 0;
                    if (nameCtrl.text.trim().isEmpty || naira <= 0) return;
                    Navigator.pop(ctx);
                    await ref.read(kitchenMenuProvider.notifier).saveItem(
                          id: existing?.id,
                          categoryId: selectedCategoryId,
                          name: nameCtrl.text.trim(),
                          description: descCtrl.text.trim(),
                          basePriceKobo: MoneyFormatter.nairaToKobo(naira),
                          imageBytes: pickedBytes,
                        );
                  },
                  child: const Text('Save Item'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    nameCtrl.dispose();
    descCtrl.dispose();
    priceCtrl.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final menuState = ref.watch(kitchenMenuProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Menu Management'),
        actions: [
          IconButton(
            icon: const Icon(Icons.create_new_folder_outlined),
            tooltip: 'New Category',
            onPressed: () => _showAddCategoryDialog(context, ref),
          ),
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'New Item',
            onPressed: () => _showItemSheet(context, ref, menuState.categories),
          ),
        ],
      ),
      body: LseeContainer(
        status: menuState.status,
        emptyTitle: 'No menu items yet',
        emptySubtitle: 'Tap + to add categories and dishes.',
        emptyActionLabel: 'Add Category',
        onEmptyAction: () => _showAddCategoryDialog(context, ref),
        errorMessage: menuState.errorMessage,
        onRetry: () => ref.read(kitchenMenuProvider.notifier).loadMenu(),
        child: RefreshIndicator(
          onRefresh: () => ref.read(kitchenMenuProvider.notifier).loadMenu(),
          child: ListView.separated(
            padding: const EdgeInsets.all(AppDimensions.spaceMD),
            itemCount: menuState.items.length,
            separatorBuilder: (_, _) =>
                const SizedBox(height: AppDimensions.spaceSM),
            itemBuilder: (_, index) {
              final item = menuState.items[index];
              return Card(
                child: ListTile(
                  title: Text(item.name),
                  subtitle: MoneyText(kobo: item.basePriceKobo),
                  trailing: Switch(
                    value: item.isAvailable,
                    onChanged: (val) => ref
                        .read(kitchenMenuProvider.notifier)
                        .toggleAvailability(item.id, val),
                  ),
                  onTap: () => _showItemSheet(
                    context,
                    ref,
                    menuState.categories,
                    existing: item,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
