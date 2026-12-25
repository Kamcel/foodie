import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foodie_core/foodie_core.dart';
import 'package:foodie_rider/features/auth/presentation/providers/rider_auth_provider.dart';

class RiderEarningsScreen extends ConsumerStatefulWidget {
  const RiderEarningsScreen({super.key});

  @override
  ConsumerState<RiderEarningsScreen> createState() =>
      _RiderEarningsScreenState();
}

class _RiderEarningsScreenState extends ConsumerState<RiderEarningsScreen> {
  LseeStatus _status = LseeStatus.loading;
  List<Map<String, dynamic>> _earnings = const [];
  List<Map<String, dynamic>> _cashLedger = const [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final uid = ref.read(riderAuthProvider).session?.userId;
    if (uid == null || !FoodieSupabase.isInitialized) {
      if (mounted) setState(() => _status = LseeStatus.empty);
      return;
    }

    setState(() => _status = LseeStatus.loading);
    try {
      final results = await Future.wait([
        FoodieSupabase.client
            .from('rider_earnings')
            .select()
            .eq('rider_id', uid)
            .order('created_at', ascending: false)
            .limit(50),
        FoodieSupabase.client
            .from('rider_cash_ledger')
            .select()
            .eq('rider_id', uid)
            .order('created_at', ascending: false)
            .limit(30),
      ]);

      if (!mounted) return;
      final earnings = (results[0] as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .toList();
      final ledger = (results[1] as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .toList();
      setState(() {
        _earnings = earnings;
        _cashLedger = ledger;
        _status = LseeStatus.success;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _status = LseeStatus.error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(riderAuthProvider).session;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final now = DateTime.now();
    int todayKobo = 0;
    int weekKobo = 0;
    for (final row in _earnings) {
      final amount = (row['total_earned_kobo'] as num?)?.toInt() ?? 0;
      final dt = DateTime.tryParse(row['created_at']?.toString() ?? '')
              ?.toLocal() ??
          now;
      if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
        todayKobo += amount;
      }
      if (now.difference(dt).inDays < 7) {
        weekKobo += amount;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Earnings & Cash Ledger'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadData),
        ],
      ),
      body: LseeContainer(
        status: _status,
        errorMessage: _error,
        onRetry: _loadData,
        child: ListView(
          padding: const EdgeInsets.all(AppDimensions.spaceMD),
          children: [
            Card(
              color: colors.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.spaceMD),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Today', style: textTheme.labelMedium),
                          MoneyText(
                            kobo: todayKobo,
                            style: textTheme.headlineMedium,
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('This Week', style: textTheme.labelMedium),
                          MoneyText(
                            kobo: weekKobo,
                            style: textTheme.headlineMedium,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.spaceMD),
            Card(
              color: colors.errorContainer.withValues(alpha: 0.4),
              child: ListTile(
                leading: Icon(Icons.payments_outlined, color: colors.error),
                title: const Text('Outstanding COD Cash Balance'),
                subtitle: const Text(
                  'Remit collected COD cash when balance reaches ₦50,000.',
                ),
                trailing: MoneyText(
                  kobo: session?.codBalanceKobo ?? 0,
                  style: textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.spaceLG),
            Text('Recent Deliveries (${_earnings.length})',
                style: textTheme.titleMedium),
            ..._earnings.take(15).map(
                  (e) => ListTile(
                    title: MoneyText(
                      kobo: (e['total_earned_kobo'] as num?)?.toInt() ?? 0,
                    ),
                    subtitle: Text(
                      DateFormatter.formatLocalDateTime(
                        DateTime.tryParse(e['created_at']?.toString() ?? '') ??
                            DateTime.now(),
                      ),
                    ),
                  ),
                ),
            if (_cashLedger.isNotEmpty) ...[
              const Divider(height: AppDimensions.spaceLG),
              Text('COD Cash Ledger', style: textTheme.titleMedium),
              ..._cashLedger.take(10).map(
                    (c) => ListTile(
                      title: Text(c['entry_type']?.toString() ?? ''),
                      subtitle: Text(c['notes']?.toString() ?? ''),
                      trailing: MoneyText(
                        kobo: (c['balance_after_kobo'] as num?)?.toInt() ?? 0,
                      ),
                    ),
                  ),
            ],
            const SizedBox(height: AppDimensions.spaceLG),
            OutlinedButton.icon(
              onPressed: () => ref.read(riderAuthProvider.notifier).logout(),
              icon: const Icon(Icons.logout),
              label: const Text('Sign Out'),
            ),
          ],
        ),
      ),
    );
  }
}
