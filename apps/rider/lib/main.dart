import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foodie_core/foodie_core.dart';
import 'package:foodie_rider/features/auth/presentation/providers/rider_auth_provider.dart';
import 'package:foodie_rider/features/auth/presentation/screens/rider_login_screen.dart';
import 'package:foodie_rider/features/deliveries/presentation/screens/rider_home_screen.dart';
import 'package:foodie_rider/features/earnings/presentation/screens/rider_earnings_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FoodieSupabase.initialize();
  runApp(const ProviderScope(child: FoodieRiderApp()));
}

class FoodieRiderApp extends ConsumerWidget {
  const FoodieRiderApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(riderAuthProvider);

    return MaterialApp(
      title: 'Foodie Rider',
      theme: lightTheme,
      darkTheme: darkTheme,
      debugShowCheckedModeBanner: false,
      home: auth.isAuthenticated
          ? const _RiderShell()
          : const RiderLoginScreen(),
    );
  }
}

class _RiderShell extends StatefulWidget {
  const _RiderShell();

  @override
  State<_RiderShell> createState() => _RiderShellState();
}

class _RiderShellState extends State<_RiderShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    const pages = [
      RiderHomeScreen(),
      RiderEarningsScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.delivery_dining_outlined),
            selectedIcon: Icon(Icons.delivery_dining),
            label: 'Deliveries',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet),
            label: 'Earnings',
          ),
        ],
      ),
    );
  }
}
