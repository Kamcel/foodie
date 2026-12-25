import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foodie/core/router/routes.dart';
import 'package:foodie/core/theme/app_dimensions.dart';
import 'package:foodie/core/widgets/app_snackbar.dart';
import 'package:foodie/core/widgets/custom_app_bar.dart';
import 'package:foodie/features/auth/presentation/providers/auth_notifier.dart';
import 'package:foodie/features/cart/presentation/providers/cart_notifier.dart';
import 'package:foodie_core/foodie_core.dart' show FoodieSupabase;
import 'package:go_router/go_router.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _orderPushEnabled = true;
  bool _promoPushEnabled = true;
  bool _isDeleting = false;

  Future<void> _confirmDeleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Account?'),
        content: const Text(
          'Your personal details, saved addresses, and notification tokens will '
          'be permanently removed. Past order receipts are retained for financial '
          'compliance without personal identifiers.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete Account'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isDeleting = true);
    try {
      if (FoodieSupabase.isInitialized && FoodieSupabase.isAuthenticated) {
        await FoodieSupabase.client.rpc('anonymize_my_account');
      }
      ref.read(cartProvider.notifier).clearCart();
      await ref.read(authProvider.notifier).logout();

      if (!mounted) return;
      context.go(Routes.login);
    } catch (e) {
      if (!mounted) return;
      AppSnackbar.show(
        context,
        message: 'Could not delete account: $e',
        type: SnackbarType.error,
      );
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  void _showLegalDialog(String title, String body) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(body)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: const CustomAppBar(title: 'Settings', showBack: true),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppDimensions.spaceMD),
          children: [
            Text('Notifications', style: textTheme.titleMedium),
            SwitchListTile(
              title: const Text('Order Status Updates'),
              subtitle: const Text('Live alerts when food is accepted, ready, or arriving'),
              value: _orderPushEnabled,
              onChanged: (v) => setState(() => _orderPushEnabled = v),
            ),
            SwitchListTile(
              title: const Text('Promotions & Offers'),
              subtitle: const Text('Discounts across Onitsha, Lagos & Abuja'),
              value: _promoPushEnabled,
              onChanged: (v) => setState(() => _promoPushEnabled = v),
            ),
            const Divider(height: AppDimensions.spaceLG),
            Text('Support & Legal', style: textTheme.titleMedium),
            ListTile(
              leading: const Icon(Icons.support_agent_outlined),
              title: const Text('Customer Support'),
              subtitle: const Text('support@foodie.ng • Available 8am - 10pm WAT'),
              onTap: () => _showLegalDialog(
                'Customer Support',
                'Need help with an active or past order?\n\n'
                    'Email: support@foodie.ng\n'
                    'Hours: 8:00 AM – 10:00 PM WAT (Mon–Sun)',
              ),
            ),
            ListTile(
              leading: const Icon(Icons.description_outlined),
              title: const Text('Terms of Service'),
              onTap: () => _showLegalDialog(
                'Terms of Service',
                'Foodie connects customers with independent restaurants and '
                    'delivery couriers across Nigeria. All prices are in NGN. '
                    'Paid orders that are rejected or cancelled before preparation '
                    'are automatically queued for refund.',
              ),
            ),
            ListTile(
              leading: const Icon(Icons.privacy_tip_outlined),
              title: const Text('Privacy Policy'),
              onTap: () => _showLegalDialog(
                'Privacy Policy',
                'We collect your delivery address, contact number, and order '
                    'history solely to fulfill deliveries. Your exact street '
                    'address is shared with a courier only after they claim '
                    'your order. You may delete and anonymize your account at any time.',
              ),
            ),
            const Divider(height: AppDimensions.spaceLG),
            ListTile(
              leading: Icon(Icons.logout, color: colors.primary),
              title: const Text('Log Out'),
              onTap: () async {
                await ref.read(authProvider.notifier).logout();
                if (context.mounted) context.go(Routes.login);
              },
            ),
            ListTile(
              leading: _isDeleting
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(Icons.delete_forever, color: colors.error),
              title: Text(
                'Delete Account',
                style: TextStyle(color: colors.error, fontWeight: FontWeight.w600),
              ),
              onTap: _isDeleting ? null : _confirmDeleteAccount,
            ),
          ],
        ),
      ),
    );
  }
}
