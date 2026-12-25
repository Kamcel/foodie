import 'package:foodie_core/foodie_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RiderSession {
  final String userId;
  final String fullName;
  final String vehicleType;
  final String vehiclePlate;
  final bool isOnline;
  final String? currentOrderId;
  final int codBalanceKobo;

  const RiderSession({
    required this.userId,
    required this.fullName,
    required this.vehicleType,
    required this.vehiclePlate,
    required this.isOnline,
    this.currentOrderId,
    required this.codBalanceKobo,
  });

  RiderSession copyWith({
    bool? isOnline,
    String? currentOrderId,
    bool clearCurrentOrder = false,
    int? codBalanceKobo,
  }) {
    return RiderSession(
      userId: userId,
      fullName: fullName,
      vehicleType: vehicleType,
      vehiclePlate: vehiclePlate,
      isOnline: isOnline ?? this.isOnline,
      currentOrderId:
          clearCurrentOrder ? null : (currentOrderId ?? this.currentOrderId),
      codBalanceKobo: codBalanceKobo ?? this.codBalanceKobo,
    );
  }
}

class RiderAuthService {
  Future<RiderSession> signInRider({
    required String email,
    required String password,
  }) async {
    if (!FoodieSupabase.isInitialized) {
      throw Exception(
        'Supabase is not configured. Pass SUPABASE_URL and SUPABASE_ANON_KEY via --dart-define.',
      );
    }

    final res = await FoodieSupabase.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    final user = res.user;
    if (user == null) {
      throw Exception('Sign in failed');
    }
    return loadVerifiedSession(user.id);
  }

  Future<RiderSession> loadVerifiedSession(String userId) async {
    final profile = await FoodieSupabase.client
        .from('profiles')
        .select('role, approval_status, full_name, is_active')
        .eq('id', userId)
        .single();

    final role = profile['role']?.toString();
    final approval = profile['approval_status']?.toString();
    final isActive = profile['is_active'] as bool? ?? false;

    if (role != 'rider') {
      await FoodieSupabase.auth.signOut();
      throw Exception('Access denied: account is not a rider account.');
    }
    if (approval != 'approved' || !isActive) {
      await FoodieSupabase.auth.signOut();
      throw Exception(
        'Your courier account is pending admin verification or inactive.',
      );
    }

    final rider = await FoodieSupabase.client
        .from('riders')
        .select()
        .eq('id', userId)
        .single();

    if (rider['is_active'] != true) {
      await FoodieSupabase.auth.signOut();
      throw Exception('Your courier profile is currently suspended.');
    }

    return RiderSession(
      userId: userId,
      fullName: profile['full_name']?.toString() ?? 'Courier',
      vehicleType: rider['vehicle_type']?.toString() ?? 'Bike',
      vehiclePlate: rider['vehicle_plate']?.toString() ?? '',
      isOnline: rider['is_online'] as bool? ?? false,
      currentOrderId: rider['current_order_id']?.toString(),
      codBalanceKobo: (rider['cod_balance_kobo'] as num?)?.toInt() ?? 0,
    );
  }

  Future<void> setOnlineStatus(String userId, bool isOnline) async {
    await FoodieSupabase.client
        .from('riders')
        .update({'is_online': isOnline})
        .eq('id', userId);
  }

  Future<void> signOut() async {
    if (FoodieSupabase.isInitialized) {
      try {
        await FoodieSupabase.auth.signOut();
      } on AuthException catch (_) {}
    }
  }
}
