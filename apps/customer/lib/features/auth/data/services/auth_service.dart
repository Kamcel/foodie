import 'package:dio/dio.dart';
import 'package:foodie/core/exceptions/app_exception.dart';
import 'package:foodie/core/network/api_service.dart';
import 'package:foodie/features/auth/data/models/auth_request/forgot_password_request.dart';
import 'package:foodie/features/auth/data/models/auth_request/login_request.dart';
import 'package:foodie/features/auth/data/models/auth_request/otp_request.dart';
import 'package:foodie/features/auth/data/models/auth_request/register_request.dart';
import 'package:foodie/features/auth/data/models/auth_request/reset_password_request.dart';
import 'package:foodie/features/auth/data/models/auth_response/auth_response.dart';
import 'package:foodie/features/auth/data/models/auth_response/user.dart';
import 'package:foodie/features/auth/data/models/auth_social.dart';
import 'package:foodie_core/foodie_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

class AuthApiService {
  final Dio _dio = ApiService.instance.dio;

  // ── LOGIN ────────────────────────────────────────────────
  Future<AuthResponse> login(LoginRequest request) async {
    if (FoodieSupabase.isInitialized) {
      try {
        final res = await FoodieSupabase.auth.signInWithPassword(
          email: request.email,
          password: request.password,
        );
        return await _toAuthResponse(res.session, res.user);
      } on sb.AuthException catch (e) {
        throw AppException.badRequest(e.message);
      }
    }

    try {
      final response = await _dio.post(
        '/auth/login',
        data: request.toJson(),
      );
      return AuthResponse.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // ── REGISTER ────────────────────────────────────────────
  Future<AuthResponse> register(RegisterRequest request) async {
    if (FoodieSupabase.isInitialized) {
      try {
        final res = await FoodieSupabase.auth.signUp(
          email: request.email,
          password: request.password,
          data: {
            if (request.name != null) 'full_name': request.name,
          },
        );
        return await _toAuthResponse(res.session, res.user);
      } on sb.AuthException catch (e) {
        throw AppException.badRequest(e.message);
      }
    }

    try {
      final response = await _dio.post(
        '/auth/register',
        data: request.toJson(),
      );
      return AuthResponse.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // ── SOCIAL AUTH ────────────────────────────────────────────
  Future<AuthResponse> socialAuth(AuthSocial request) async {
    try {
      final response = await _dio.post(
        '/auth/social',
        data: request.toJson(),
      );
      return AuthResponse.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // ── LOGOUT ──────────────────────────────────────────────
  Future<void> logout() async {
    if (FoodieSupabase.isInitialized) {
      try {
        await FoodieSupabase.auth.signOut();
      } catch (_) {}
      return;
    }

    try {
      await _dio.post('/auth/logout');
    } on DioException catch (_) {
      // ignore logout errors -- we clear local tokens regardless
    }
  }

  // ── FORGOT PASSWORD ──────────────────────────────────────────────
  Future<void> forgotPassword(ForgotPasswordRequest request) async {
    if (FoodieSupabase.isInitialized) {
      try {
        await FoodieSupabase.auth.resetPasswordForEmail(request.email);
        return;
      } on sb.AuthException catch (e) {
        throw AppException.badRequest(e.message);
      }
    }

    try {
      await _dio.post(
        '/auth/forgot-password',
        data: request.toJson(),
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // ── RESET PASSWORD ──────────────────────────────────────────────
  Future<void> resetPassword(ResetPasswordRequest request) async {
    if (FoodieSupabase.isInitialized) {
      try {
        await FoodieSupabase.auth.updateUser(
          sb.UserAttributes(password: request.newPassword),
        );
        return;
      } on sb.AuthException catch (e) {
        throw AppException.badRequest(e.message);
      }
    }

    try {
      await _dio.post(
        '/auth/reset-password',
        data: request.toJson(),
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // ── REFRESH TOKEN ────────────────────────────────────────
  Future<AuthResponse> refreshToken(String refreshToken) async {
    if (FoodieSupabase.isInitialized) {
      try {
        final res = await FoodieSupabase.auth.refreshSession(refreshToken);
        return await _toAuthResponse(res.session, res.user);
      } on sb.AuthException {
        throw const AppException.unauthorized();
      }
    }

    try {
      final response = await _dio.post(
        '/auth/refresh',
        data: {'refresh_token': refreshToken},
      );
      final data = response.data['data'] ?? response.data;
      return AuthResponse.fromJson(data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // ── VERIFY OTP ────────────────────────────────────────
  Future<void> otpVerified(OtpRequest request) async {
    if (FoodieSupabase.isInitialized) {
      final email = FoodieSupabase.auth.currentUser?.email;
      if (email == null || email.isEmpty) {
        throw const AppException.badRequest('No pending email for OTP verification');
      }
      try {
        await FoodieSupabase.auth.verifyOTP(
          email: email,
          token: request.code,
          type: sb.OtpType.email,
        );
        return;
      } on sb.AuthException catch (e) {
        throw AppException.badRequest(e.message);
      }
    }

    try {
      await _dio.post('/auth/otp-verify', data: request.toJson());
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<AuthResponse> _toAuthResponse(
    sb.Session? session,
    sb.User? sbUser,
  ) async {
    if (sbUser == null) {
      throw const AppException.unauthorized();
    }

    Map<String, dynamic>? profile;
    try {
      profile = await FoodieSupabase.client
          .from('profiles')
          .select('full_name, phone, avatar_url, is_active')
          .eq('id', sbUser.id)
          .maybeSingle();
    } catch (_) {
      profile = null;
    }

    final email = sbUser.email ?? '';
    final fullName = (profile?['full_name'] as String?)?.trim();
    final user = User(
      id: sbUser.id,
      name: (fullName != null && fullName.isNotEmpty)
          ? fullName
          : email.split('@').first,
      email: email,
      phone: profile?['phone'] as String? ?? sbUser.phone,
      avatar: profile?['avatar_url'] as String?,
      isActive: profile?['is_active'] as bool? ?? true,
      createdAt: DateTime.tryParse(sbUser.createdAt) ?? DateTime.now(),
    );

    return AuthResponse(
      accessToken: session?.accessToken ?? '',
      refreshToken: session?.refreshToken ?? '',
      user: user,
    );
  }

  AppException _handleError(DioException e) {
    if (e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout) {
      return const AppException.noInternet();
    }

    final data = e.response?.data;
    final msg = data is Map ? data['message']?.toString() : e.message;

    return switch (e.response?.statusCode) {
      400 => AppException.badRequest(msg ?? 'Invalid Credential'),
      401 => const AppException.unauthorized(),
      403 => const AppException.forbidden(),
      404 => const AppException.notFound(),
      409 => AppException.conflict(msg ?? 'User already exist'),
      429 => const AppException.tooManyRequests(),
      500 => const AppException.serverError(),
      _ => AppException.unknown(msg ?? 'Something went wrong')
    };
  }
}
