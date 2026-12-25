import 'package:foodie_core/foodie_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AssignedRestaurant {
  final String id;
  final String name;
  final String address;
  final String city;
  final bool isOpen;
  final bool isBusy;
  final bool acceptsCod;

  const AssignedRestaurant({
    required this.id,
    required this.name,
    required this.address,
    required this.city,
    required this.isOpen,
    required this.isBusy,
    required this.acceptsCod,
  });

  AssignedRestaurant copyWith({
    bool? isOpen,
    bool? isBusy,
    bool? acceptsCod,
  }) {
    return AssignedRestaurant(
      id: id,
      name: name,
      address: address,
      city: city,
      isOpen: isOpen ?? this.isOpen,
      isBusy: isBusy ?? this.isBusy,
      acceptsCod: acceptsCod ?? this.acceptsCod,
    );
  }

  factory AssignedRestaurant.fromJson(Map<String, dynamic> json) {
    return AssignedRestaurant(
      id: json['id'].toString(),
      name: json['name']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
      city: json['city']?.toString() ?? '',
      isOpen: json['is_open'] as bool? ?? true,
      isBusy: json['is_busy'] as bool? ?? false,
      acceptsCod: json['accepts_cod'] as bool? ?? true,
    );
  }
}

class StaffSession {
  final String userId;
  final String fullName;
  final List<AssignedRestaurant> restaurants;

  const StaffSession({
    required this.userId,
    required this.fullName,
    required this.restaurants,
  });
}

class StaffAuthService {
  Future<StaffSession> signInStaff({
    required String email,
    required String password,
  }) async {
    if (!FoodieSupabase.isInitialized) {
      throw Exception(
        'Supabase is not configured. Pass SUPABASE_URL and SUPABASE_ANON_KEY via --dart-define.',
      );
    }

    final authRes = await FoodieSupabase.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    final user = authRes.user;
    if (user == null) {
      throw Exception('Sign in failed');
    }

    return loadVerifiedSession(user.id);
  }

  Future<StaffSession> loadVerifiedSession(String userId) async {
    final profile = await FoodieSupabase.client
        .from('profiles')
        .select('role, approval_status, full_name, is_active')
        .eq('id', userId)
        .single();

    final role = profile['role']?.toString();
    final approval = profile['approval_status']?.toString();
    final isActive = profile['is_active'] as bool? ?? false;

    if (role != 'restaurant_staff') {
      await FoodieSupabase.auth.signOut();
      throw Exception('Access denied: account is not a restaurant staff account.');
    }
    if (approval != 'approved' || !isActive) {
      await FoodieSupabase.auth.signOut();
      throw Exception(
        'Your restaurant staff account is pending admin approval or inactive.',
      );
    }

    final staffRows = await FoodieSupabase.client
        .from('restaurant_staff')
        .select('restaurants(id, name, address, city, is_open, is_busy, accepts_cod)')
        .eq('user_id', userId);

    final restaurants = (staffRows as List<dynamic>)
        .map((row) => (row as Map<String, dynamic>)['restaurants'])
        .whereType<Map<String, dynamic>>()
        .map(AssignedRestaurant.fromJson)
        .toList();

    if (restaurants.isEmpty) {
      await FoodieSupabase.auth.signOut();
      throw Exception('No restaurant assigned to this staff account yet.');
    }

    return StaffSession(
      userId: userId,
      fullName: profile['full_name']?.toString() ?? 'Kitchen Staff',
      restaurants: restaurants,
    );
  }

  Future<void> signOut() async {
    if (FoodieSupabase.isInitialized) {
      try {
        await FoodieSupabase.auth.signOut();
      } on AuthException catch (_) {}
    }
  }
}
