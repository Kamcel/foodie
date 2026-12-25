import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foodie_core/foodie_core.dart';
import 'package:foodie_restaurant/features/auth/data/staff_auth_service.dart';

class StaffAuthState {
  final bool isLoading;
  final StaffSession? session;
  final String? selectedRestaurantId;
  final String? errorMessage;

  const StaffAuthState({
    this.isLoading = false,
    this.session,
    this.selectedRestaurantId,
    this.errorMessage,
  });

  bool get isAuthenticated => session != null && selectedRestaurantId != null;

  AssignedRestaurant? get currentRestaurant {
    if (session == null || selectedRestaurantId == null) return null;
    for (final r in session!.restaurants) {
      if (r.id == selectedRestaurantId) return r;
    }
    return session!.restaurants.firstOrNull;
  }

  StaffAuthState copyWith({
    bool? isLoading,
    StaffSession? session,
    String? selectedRestaurantId,
    String? errorMessage,
    bool clearError = false,
  }) {
    return StaffAuthState(
      isLoading: isLoading ?? this.isLoading,
      session: session ?? this.session,
      selectedRestaurantId: selectedRestaurantId ?? this.selectedRestaurantId,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class StaffAuthNotifier extends Notifier<StaffAuthState> {
  final _service = StaffAuthService();

  @override
  StaffAuthState build() {
    Future.microtask(_restoreSession);
    return const StaffAuthState();
  }

  Future<void> _restoreSession() async {
    if (!FoodieSupabase.isInitialized || !FoodieSupabase.isAuthenticated) return;
    final uid = FoodieSupabase.currentUserId;
    if (uid == null) return;

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final session = await _service.loadVerifiedSession(uid);
      state = StaffAuthState(
        session: session,
        selectedRestaurantId: session.restaurants.first.id,
      );
    } catch (e) {
      state = StaffAuthState(errorMessage: e.toString());
    }
  }

  Future<void> login(String email, String password) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final session = await _service.signInStaff(
        email: email,
        password: password,
      );
      state = StaffAuthState(
        session: session,
        selectedRestaurantId: session.restaurants.first.id,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  void switchRestaurant(String restaurantId) {
    state = state.copyWith(selectedRestaurantId: restaurantId);
  }

  void updateCurrentRestaurantFlags({
    bool? isOpen,
    bool? isBusy,
    bool? acceptsCod,
  }) {
    final session = state.session;
    final selectedId = state.selectedRestaurantId;
    if (session == null || selectedId == null) return;

    final updated = session.restaurants.map((r) {
      if (r.id == selectedId) {
        return r.copyWith(
          isOpen: isOpen,
          isBusy: isBusy,
          acceptsCod: acceptsCod,
        );
      }
      return r;
    }).toList();

    state = state.copyWith(
      session: StaffSession(
        userId: session.userId,
        fullName: session.fullName,
        restaurants: updated,
      ),
    );
  }

  Future<void> logout() async {
    await _service.signOut();
    state = const StaffAuthState();
  }
}

final staffAuthProvider =
    NotifierProvider<StaffAuthNotifier, StaffAuthState>(StaffAuthNotifier.new);
