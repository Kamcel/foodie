import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foodie_core/foodie_core.dart';
import 'package:foodie_restaurant/features/auth/presentation/providers/staff_auth_provider.dart';
import 'package:foodie_restaurant/features/auth/presentation/screens/staff_login_screen.dart';
import 'package:foodie_restaurant/features/menu/presentation/screens/menu_management_screen.dart';
import 'package:foodie_restaurant/features/orders/presentation/screens/live_orders_board_screen.dart';
import 'package:foodie_restaurant/features/settings/presentation/screens/kitchen_operations_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FoodieSupabase.initialize();
  runApp(const ProviderScope(child: FoodieRestaurantApp()));
}

class FoodieRestaurantApp extends ConsumerWidget {
  const FoodieRestaurantApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(staffAuthProvider);

    return MaterialApp(
      title: 'Foodie Kitchen',
      theme: lightTheme,
      darkTheme: darkTheme,
      debugShowCheckedModeBanner: false,
      home: auth.isAuthenticated
          ? const _KitchenShell()
          : const StaffLoginScreen(),
    );
  }
}

class _KitchenShell extends StatefulWidget {
  const _KitchenShell();

  @override
  State<_KitchenShell> createState() => _KitchenShellState();
}

class _KitchenShellState extends State<_KitchenShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    const pages = [
      LiveOrdersBoardScreen(),
      MenuManagementScreen(),
      KitchenOperationsScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Orders',
          ),
          NavigationDestination(
            icon: Icon(Icons.restaurant_menu_outlined),
            selectedIcon: Icon(Icons.restaurant_menu),
            label: 'Menu',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights),
            label: 'Summary',
          ),
        ],
      ),
    );
  }
}
