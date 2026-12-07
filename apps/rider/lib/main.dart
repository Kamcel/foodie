import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foodie_core/foodie_core.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FoodieSupabase.initialize();
  runApp(const ProviderScope(child: FoodieRiderApp()));
}

class FoodieRiderApp extends StatelessWidget {
  const FoodieRiderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Foodie Rider',
      theme: lightTheme,
      darkTheme: darkTheme,
      home: const Scaffold(
        body: Center(
          child: Text('Foodie Rider'),
        ),
      ),
    );
  }
}
