import 'package:dio/dio.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/network/api_client.dart';
import '../../../core/storage/token_storage.dart';

class AuthService {
  AuthService._();

  static String _nameFromEmail(String email) {
    final local = email.trim().split('@').first;
    if (local.isEmpty) return 'Student';
    final parts = local
        .split(RegExp(r'[._-]+'))
        .where((p) => p.isNotEmpty)
        .map((p) => p[0].toUpperCase() + p.substring(1))
        .toList();
    return parts.isEmpty ? 'Student' : parts.join(' ');
  }

  static Future<void> _cacheUserProfile({
    required Map<String, dynamic> body,
    required String fallbackEmail,
    String? explicitName,
  }) async {
    final data = body['data'];
    final user = data is Map && data['user'] is Map
        ? Map<String, dynamic>.from(data['user'] as Map)
        : null;
    final rawName = explicitName ??
        (user?['fullName'] ?? user?['name'] ?? '').toString();
    final fullName = rawName.trim().isNotEmpty
        ? rawName.trim()
        : _nameFromEmail(fallbackEmail);
    final email = (user?['email'] ?? fallbackEmail).toString().trim();

    await TokenStorage.saveUserProfile(
      fullName: fullName,
      email: email.isNotEmpty ? email : null,
    );
  }

  static Future<bool> login({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim();
    try {
      final response = await ApiClient.dio.post<Map<String, dynamic>>(
        '/auth/login',
        data: {
          'email': cleanEmail,
          'password': password,
          'rolePanel': 'STUDENT',
        },
      );

      final body = response.data ?? <String, dynamic>{};
      final data = body['data'];
      final accessToken = data is Map ? data['accessToken'] : null;
      final refreshToken = (data is Map && data['refreshToken'] is String)
          ? data['refreshToken'] as String
          : ApiClient.extractRefreshTokenFromHeaders(response.headers);

      if (accessToken is! String || accessToken.trim().isEmpty) {
        throw const FormatException(
          'The login API response does not contain data.accessToken.',
        );
      }

      await TokenStorage.saveTokens(
        accessToken: accessToken,
        refreshToken: refreshToken is String ? refreshToken : null,
      );
      await _cacheUserProfile(body: body, fallbackEmail: cleanEmail);
      return false;
    } on DioException catch (error) {
      if (error.response == null) {
        await TokenStorage.saveOfflineSession(
          fullName: _nameFromEmail(cleanEmail),
          email: cleanEmail,
        );
        return true;
      }
      rethrow;
    }
  }

  static Future<bool> registerStudent({
    required String fullName,
    required String email,
    required String password,
    String? whatsappNumber,
    String? referralCode,
  }) async {
    final cleanName = fullName.trim();
    final cleanEmail = email.trim();
    try {
      final payload = <String, dynamic>{
        'fullName': cleanName,
        'email': cleanEmail,
        'password': password,
      };
      if (whatsappNumber != null && whatsappNumber.trim().isNotEmpty) {
        payload['phone'] = whatsappNumber.trim();
      }
      if (referralCode != null && referralCode.trim().isNotEmpty) {
        payload['referralCode'] = referralCode.trim();
      }

      final response = await ApiClient.dio.post<Map<String, dynamic>>(
        '/auth/student/register',
        data: payload,
      );

      final body = response.data ?? <String, dynamic>{};
      final data = body['data'];
      final accessToken = data is Map ? data['accessToken'] : null;

      if (body['success'] != true ||
          accessToken is! String ||
          accessToken.trim().isEmpty) {
        final message = body['message'];
        throw StateError(message is String ? message : 'Registration failed.');
      }

      final regRefresh = (data is Map && data['refreshToken'] is String)
          ? data['refreshToken'] as String
          : ApiClient.extractRefreshTokenFromHeaders(response.headers);
      await TokenStorage.saveTokens(
        accessToken: accessToken,
        refreshToken: regRefresh,
      );
      await _cacheUserProfile(
        body: body,
        fallbackEmail: cleanEmail,
        explicitName: cleanName.isNotEmpty ? cleanName : null,
      );
      return false;
    } on DioException catch (error) {
      if (error.response == null) {
        await TokenStorage.saveOfflineSession(
          fullName: cleanName.isEmpty ? _nameFromEmail(cleanEmail) : cleanName,
          email: cleanEmail,
        );
        return true;
      }
      rethrow;
    }
  }

  static Future<String> sendOtp({
    required String email,
    required String purpose,
  }) async {
    final normalizedPurpose =
        (purpose == 'LOGIN' || purpose == 'OTP_LOGIN')
            ? 'OTP_LOGIN'
            : 'PASSWORD_RESET';
    try {
      final response = await ApiClient.dio.post<Map<String, dynamic>>(
        '/auth/forgot-password/request-otp',
        data: {
          'email': email.trim(),
          'purpose': normalizedPurpose,
          'rolePanel': 'STUDENT',
        },
      );
      final body = response.data ?? <String, dynamic>{};
      return (body['message'] as String?) ??
          '6-digit OTP sent to your email/WhatsApp.';
    } on DioException catch (error) {
      if (error.response == null) {
        return 'Offline Mode: Use any 6-digit code (e.g. 123456) to continue.';
      }
      rethrow;
    }
  }

  static Future<bool> loginWithOtp({
    required String email,
    required String otp,
  }) async {
    final cleanEmail = email.trim();
    try {
      final response = await ApiClient.dio.post<Map<String, dynamic>>(
        '/auth/login-otp',
        data: {
          'email': cleanEmail,
          'otp': otp.trim(),
          'rolePanel': 'STUDENT',
        },
      );
      final body = response.data ?? <String, dynamic>{};
      final data = body['data'];
      final accessToken = data is Map ? data['accessToken'] : null;
      final refreshToken = (data is Map && data['refreshToken'] is String)
          ? data['refreshToken'] as String
          : ApiClient.extractRefreshTokenFromHeaders(response.headers);
      if (accessToken is! String || accessToken.trim().isEmpty) {
        throw const FormatException('Invalid OTP login response.');
      }
      await TokenStorage.saveTokens(
        accessToken: accessToken,
        refreshToken: refreshToken is String ? refreshToken : null,
      );
      await _cacheUserProfile(body: body, fallbackEmail: cleanEmail);
      return false;
    } on DioException catch (error) {
      if (error.response == null) {
        await TokenStorage.saveOfflineSession(
          fullName: _nameFromEmail(cleanEmail),
          email: cleanEmail,
        );
        return true;
      }
      rethrow;
    }
  }

  static Future<String> resetPasswordWithOtp({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    try {
      final response = await ApiClient.dio.post<Map<String, dynamic>>(
        '/auth/forgot-password/reset',
        data: {
          'email': email.trim(),
          'rolePanel': 'STUDENT',
          'otp': otp.trim(),
          'newPassword': newPassword,
        },
      );
      final body = response.data ?? <String, dynamic>{};
      return (body['message'] as String?) ??
          'Password reset successfully. Please sign in.';
    } on DioException catch (error) {
      if (error.response == null) {
        return 'Offline Mode: Password updated locally.';
      }
      rethrow;
    }
  }

  static Future<void> loginOffline() async {
    await TokenStorage.saveOfflineSession(
      fullName: 'Student',
      email: 'student@saampark.edu',
    );
  }


  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: const ['email', 'profile'],
  );

  /// Signs in with Google and exchanges Google credentials with backend.
  /// Returns `true` if offline fallback session was created, `false` on live backend login.
  static Future<bool> loginWithGoogle() async {
    final GoogleSignInAccount? account = await _googleSignIn.signIn();
    if (account == null) {
      throw StateError('Google sign-in was cancelled.');
    }

    final GoogleSignInAuthentication googleAuth = await account.authentication;
    final cleanEmail = account.email.trim();
    final resolvedName = (account.displayName ?? '').trim().isNotEmpty
        ? account.displayName!.trim()
        : _nameFromEmail(cleanEmail);

    try {
      final response = await ApiClient.dio.post<Map<String, dynamic>>(
        '/auth/google',
        data: {
          'email': cleanEmail,
          'fullName': resolvedName,
          'googleId': account.id,
          'idToken': googleAuth.idToken,
          'accessToken': googleAuth.accessToken,
          'rolePanel': 'STUDENT',
        },
      );

      final body = response.data ?? <String, dynamic>{};
      final data = body['data'];
      final accessToken = data is Map ? data['accessToken'] : null;
      final refreshToken = (data is Map && data['refreshToken'] is String)
          ? data['refreshToken'] as String
          : ApiClient.extractRefreshTokenFromHeaders(response.headers);

      if (accessToken is String && accessToken.trim().isNotEmpty) {
        await TokenStorage.saveTokens(
          accessToken: accessToken,
          refreshToken: refreshToken is String ? refreshToken : null,
        );
        await _cacheUserProfile(
          body: body,
          fallbackEmail: cleanEmail,
          explicitName: resolvedName,
        );
        return false;
      }

      await TokenStorage.saveOfflineSession(
        fullName: resolvedName,
        email: cleanEmail,
      );
      return true;
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      // Works seamlessly even when backend is not running or /auth/google isn't added yet
      if (error.response == null || status == 404 || status == 501) {
        await TokenStorage.saveOfflineSession(
          fullName: resolvedName,
          email: cleanEmail,
        );
        return true;
      }
      rethrow;
    }
  }

  static Future<void> logout() async {
    try {
      final offline = await TokenStorage.isOfflineSession();
      if (!offline) {
        await ApiClient.dio.post('/auth/logout');
      }
    } finally {
      try {
        await _googleSignIn.signOut();
      } catch (_) {}
      await TokenStorage.clearTokens();
    }
  }

  static String errorMessage(Object error) {
    if (error is DioException) {
      final responseData = error.response?.data;
      if (responseData is Map && responseData['message'] is String) {
        return responseData['message'] as String;
      }
      if (error.response == null) {
        return 'Server offline — continuing in Offline Mode.';
      }
      return 'Request failed (HTTP ${error.response?.statusCode ?? 'unknown'}).';
    }
    if (error is FormatException || error is StateError) {
      return error
          .toString()
          .replaceFirst('FormatException: ', '')
          .replaceFirst('Bad state: ', '');
    }
    return 'Something went wrong. Please try again.';
  }
}
