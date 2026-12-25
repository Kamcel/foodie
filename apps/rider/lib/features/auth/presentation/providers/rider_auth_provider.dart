import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foodie_core/foodie_core.dart';
import 'package:foodie_rider/features/auth/data/rider_auth_service.dart';

class RiderAuthState {
  final bool isLoading;
  final RiderSession? session;
  final String? errorMessage;

  const RiderAuthState({
    this.isLoading = false,
    this.session,
    this.errorMessage,
  });

  bool get isAuthenticated => session != null;

  RiderAuthState copyWith({
    bool? isLoading,
    RiderSession? session,
    String? errorMessage,
    bool clearError = false,
  }) {
    return RiderAuthState(
      isLoading: isLoading ?? this.isLoading,
      session: session ?? this.session,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class RiderAuthNotifier extends Notifier<RiderAuthState> {
  final _service = RiderAuthService();

  @override
  RiderAuthState build() {
    Future.microtask(_restoreSession);
    return const RiderAuthState();
  }

  Future<void> _restoreSession() async {
    if (!FoodieSupabase.isInitialized || !FoodieSupabase.isAuthenticated) return;
    final uid = FoodieSupabase.currentUserId;
    if (uid == null) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final session = await _service.loadVerifiedSession(uid);
      state = RiderAuthState(session: session);
    } catch (e) {
      state = RiderAuthState(errorMessage: e.toString());
    }
  }

  Future<void> login(String email, String password) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final session = await _service.signInRider(
        email: email,
        password: password,
      );
      state = RiderAuthState(session: session);
    } catch (e) {
      state = RiderAuthState(
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> toggleOnline(bool isOnline) async {
    final session = state.session;
    if (session == null) return;
    await _service.setOnlineStatus(session.userId, isOnline);
    state = state.copyWith(session: session.copyWith(isOnline: isOnline));
  }

  Future<void> refreshSession() async {
    final session = state.session;
    if (session == null) return;
    final updated = await _service.loadVerifiedSession(session.userId);
    state = state.copyWith(session: updated);
  }

  Future<void> logout() async {
    await _service.signOut();
    state = const RiderAuthState();
  }
}

final riderAuthProvider =
    NotifierProvider<RiderAuthNotifier, RiderAuthState>(RiderAuthNotifier.new);
