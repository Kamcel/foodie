import 'package:flutter/material.dart';
import 'package:foodie/core/theme/app_colors.dart';
import 'package:foodie/core/theme/app_dimensions.dart';
import 'package:foodie/core/utils/money_formatter.dart';
import 'package:foodie/shared/widgets/topping_checkbox_tile.dart';

import 'package:foodie/core/widgets/app_radio_group.dart';

import 'package:foodie/core/widgets/radio_option.dart';
import 'package:foodie/features/dish/data/models/dish.dart';
import 'package:foodie/features/dish/data/models/dish_enums.dart';
import 'package:foodie/features/dish/presentation/widgets/add_to_cart_button.dart';
import 'package:foodie/features/dish/presentation/widgets/dish_hero_header.dart';
import 'package:foodie/features/dish/presentation/widgets/dish_section_header.dart';
import 'package:foodie/features/dish/presentation/widgets/name_and_description_section.dart';
import 'package:foodie/features/dish/presentation/widgets/note.dart';
import 'package:foodie/core/widgets/quantity_selector.dart';

class DishSuccess extends StatelessWidget {
  final Dish dish;
  /// Total price in kobo (base + customizations × quantity)
  final int totalPrice;
  final bool isOrderable;
  final int quantity;
  final PortionSize? selectedSize;
  final List<CustomizationOption> selectedToppings;
  final void Function(PortionSize) onSizeSelected;
  final void Function(CustomizationOption) onToppingToggled;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onAddToCart;
  final TextEditingController noteController;
  final void Function(String) onChanged;

  const DishSuccess({
    super.key,
    required this.dish,
    required this.totalPrice,
    required this.isOrderable,
    required this.quantity,
    required this.selectedSize,
    required this.selectedToppings,
    required this.onSizeSelected,
    required this.onToppingToggled,
    required this.onIncrement,
    required this.onDecrement,
    required this.onAddToCart,
    required this.noteController,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final sizeOptions = PortionSize.values.map((size) {
      return RadioOption(
        value: size,
        title: size.displayName,
        subtitle: size.extraChargeKobo > 0
            ? '+${MoneyFormatter.formatKobo(size.extraChargeKobo)}'
            : 'Included',
      );
    }).toList();

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          backgroundColor: colors.surface,
          expandedHeight: 300,
          automaticallyImplyLeading: false,
          flexibleSpace: FlexibleSpaceBar(
            background: DishHeroHeader(
              imageUrl: dish.imageUrl,
              height: 300,
              onBack: () => Navigator.pop(context),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(AppDimensions.spaceMD),
            child: NameAndDescriptionSection(
              dishName: dish.name,
              dishDescription: dish.description,
              priceKobo: dish.basePriceKobo,
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: AppDimensions.spaceMD),
            child: DishSectionHeader(
              title: 'Size',
              tagBgColor: colors.primary.withValues(alpha: 0.5),
              textColor: colors.primary,
              tagName: 'Required',
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: AppDimensions.spaceMD),
            child: AppRadioGroup<PortionSize>(
              options: sizeOptions,
              selectedValue: selectedSize,
              onChanged: (newSize) {
                if (newSize != null) onSizeSelected(newSize);
              },
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: AppDimensions.spaceMD),
            child: DishSectionHeader(
              title: 'Toppings',
              tagBgColor: AppColors.info.withValues(alpha: 0.5),
              textColor: colors.primary,
              tagName: 'Optional',
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: AppDimensions.spaceMD),
            child: Column(
              children: [
                ToppingCheckboxTile(
                  name: 'Extra Cheese',
                  priceKobo: 20000, // ₦200
                  isSelected:
                      selectedToppings.any((t) => t.name == 'Extra Cheese'),
                  onTap: () {
                    final topping = CustomizationOption(
                        id: 't1',
                        name: 'Extra Cheese',
                        additionalPriceKobo: 20000);
                    onToppingToggled(topping);
                  },
                ),
                ToppingCheckboxTile(
                  name: 'Bacon',
                  priceKobo: 30000, // ₦300
                  isSelected: selectedToppings.any((t) => t.name == 'Bacon'),
                  onTap: () {
                    final topping = CustomizationOption(
                        id: 't2', name: 'Bacon', additionalPriceKobo: 30000);
                    onToppingToggled(topping);
                  },
                ),
                ToppingCheckboxTile(
                  name: 'Avocado',
                  priceKobo: 25000, // ₦250
                  isSelected: selectedToppings.any((t) => t.name == 'Avocado'),
                  onTap: () {
                    final topping = CustomizationOption(
                        id: 't3',
                        name: 'Avocado',
                        additionalPriceKobo: 25000);
                    onToppingToggled(topping);
                  },
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Note(
            note: 'Add special instructions...',
            controller: noteController,
            onChanged: onChanged,
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(
                vertical: 4.0, horizontal: AppDimensions.spaceMD),
            child: Row(
              children: [
                Expanded(
                  child: QuantitySelector(
                    quantity: quantity,
                    onIncrement: onIncrement,
                    onDecrement: onDecrement,
                  ),
                ),
                SizedBox(width: AppDimensions.spaceXS),
                Expanded(
                  flex: 2,
                  child: AddToCartButton(
                    onPressed: onAddToCart,
                    priceKobo: totalPrice,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
