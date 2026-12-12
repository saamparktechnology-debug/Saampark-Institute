import 'package:dio/dio.dart';

import '../constants/app_constants.dart';
import '../storage/token_storage.dart';

class ApiClient {
  ApiClient._();

  static final Dio _dio = _createDio();
  static Future<String?>? _refreshInFlight;

  static Dio get dio => _dio;

  /// Extracts `argon_refresh_token` from backend `Set-Cookie` response headers.
  static String? extractRefreshTokenFromHeaders(Headers headers) {
    final cookies = headers['set-cookie'];
    if (cookies == null || cookies.isEmpty) return null;
    for (final raw in cookies) {
      final parts = raw.split(';');
      for (final part in parts) {
        final trimmed = part.trim();
        if (trimmed.startsWith('argon_refresh_token=')) {
          final val = trimmed.substring('argon_refresh_token='.length).trim();
          if (val.isNotEmpty) return val;
        }
      }
    }
    return null;
  }

  static Future<String?> _refreshAccessToken() async {
    if (_refreshInFlight != null) return _refreshInFlight;

    Future<String?> run() async {
      try {
        final savedRefresh = await TokenStorage.getRefreshToken();
        if (savedRefresh == null || savedRefresh.trim().isEmpty) return null;

        final refreshDio = Dio(
          BaseOptions(
            baseUrl: AppConstants.baseUrl,
            connectTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(seconds: 20),
            headers: const {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            responseType: ResponseType.json,
          ),
        );

        final res = await refreshDio.post<Map<String, dynamic>>(
          '/auth/refresh',
          data: {'refreshToken': savedRefresh},
        );
        final data = res.data?['data'];
        final newAccess = data is Map ? data['accessToken'] : null;
        final newRefresh =
            (data is Map && data['refreshToken'] is String)
                ? data['refreshToken'] as String
                : extractRefreshTokenFromHeaders(res.headers);

        if (newAccess is String && newAccess.trim().isNotEmpty) {
          await TokenStorage.saveTokens(
            accessToken: newAccess.trim(),
            refreshToken: newRefresh ?? savedRefresh,
          );
          return newAccess.trim();
        }
        return null;
      } catch (_) {
        return null;
      } finally {
        _refreshInFlight = null;
      }
    }

    _refreshInFlight = run();
    return _refreshInFlight;
  }

  static Dio _createDio() {
    final client = Dio(
      BaseOptions(
        baseUrl: AppConstants.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 30),
        headers: const {
          'Accept': 'application/json',
        },
        responseType: ResponseType.json,
      ),
    );

    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          if (options.data is FormData) {
            options.headers.remove('Content-Type');
          } else {
            options.headers['Content-Type'] ??= 'application/json';
          }

          final token = await TokenStorage.getAccessToken();
          if (token != null &&
              token.isNotEmpty &&
              token != TokenStorage.offlineTokenValue) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final path = error.requestOptions.path;
          final alreadyRetried = error.requestOptions.extra['_retried'] == true;
          final isAuthRoute = path.contains('/auth/login') ||
              path.contains('/auth/student/register') ||
              path.contains('/auth/refresh') ||
              path.contains('/auth/forgot-password');

          if (error.response?.statusCode == 401 &&
              !isAuthRoute &&
              !alreadyRetried) {
            final newToken = await _refreshAccessToken();
            if (newToken != null && newToken.isNotEmpty) {
              final retryOpts = error.requestOptions;
              retryOpts.extra['_retried'] = true;
              retryOpts.headers['Authorization'] = 'Bearer $newToken';
              try {
                final retryResponse = await client.fetch<dynamic>(retryOpts);
                return handler.resolve(retryResponse);
              } catch (_) {
                // Fall through to clear tokens and propagate error
              }
            }
            await TokenStorage.clearTokens();
          }
          handler.next(error);
        },
      ),
    );

    return client;
  }

  /// Extracts a clean user-facing error message from Dio/backend responses.
  static String extractErrorMessage(
    Object error, {
    String fallback = 'Something went wrong. Please try again.',
  }) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map) {
        final message = data['message'] ?? data['error'];
        if (message is String && message.trim().isNotEmpty) {
          return message.trim();
        }
      }
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout) {
        return 'Server timeout. Please check your internet or backend connection.';
      }
      if (error.type == DioExceptionType.connectionError) {
        return 'Cannot connect to server. Please verify backend is running.';
      }
    }
    return fallback;
  }
}
