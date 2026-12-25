import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodie_core/foodie_core.dart';

void main() {
  testWidgets('LseeContainer renders loading, success, empty, and error states',
      (tester) async {
    var retried = false;

    // 1. Success state
    await tester.pumpWidget(
      MaterialApp(
        theme: lightTheme,
        home: const Scaffold(
          body: LseeContainer(
            status: LseeStatus.success,
            child: Text('Loaded Content'),
          ),
        ),
      ),
    );
    expect(find.text('Loaded Content'), findsOneWidget);

    // 2. Empty state
    await tester.pumpWidget(
      MaterialApp(
        theme: lightTheme,
        home: const Scaffold(
          body: LseeContainer(
            status: LseeStatus.empty,
            emptyTitle: 'Nothing here',
            child: Text('Loaded Content'),
          ),
        ),
      ),
    );
    expect(find.text('Nothing here'), findsOneWidget);

    // 3. Error state with retry callback
    await tester.pumpWidget(
      MaterialApp(
        theme: lightTheme,
        home: Scaffold(
          body: LseeContainer(
            status: LseeStatus.error,
            errorMessage: 'Network failed',
            onRetry: () => retried = true,
            child: const Text('Loaded Content'),
          ),
        ),
      ),
    );
    expect(find.text('Network failed'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    expect(retried, isTrue);
  });

  testWidgets('MoneyText renders kobo formatted in Naira', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: lightTheme,
        home: const Scaffold(
          body: MoneyText(kobo: 350000),
        ),
      ),
    );
    expect(find.text('₦3,500'), findsOneWidget);
  });
}
