import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/storage/token_storage.dart';

class DashboardService {
  DashboardService._();

  static Future<Map<String, dynamic>> getStudentSummary() async {
    final response = await ApiClient.dio.get<Map<String, dynamic>>(
    '/dashboards/student/summary',
    );
    final body = response.data ?? <String, dynamic>{};
    final data = body['data'];
    if (body['success'] != true || data is! Map) {
      throw const FormatException('Invalid student dashboard response.');
    }
    return Map<String, dynamic>.from(data);
  }

  /// Safe wrapper used by Dashboard & Wallet screens (handles offline mode gracefully).
  static Future<Map<String, dynamic>?> fetchSummarySafely() async {
    try {
      if (await TokenStorage.isOfflineSession()) return null;
      final token = await TokenStorage.getAccessToken();
      if (token == null || token.isEmpty) return null;
      return await getStudentSummary();
    } catch (_) {
      return null;
    }
  }

  static String errorMessage(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['message'] is String) {
        return data['message'] as String;
      }
      if (error.response == null) {
        return 'Server-er sathe connection hocche na. API URL ebong backend check korun.';
      }
      return 'Dashboard load hoyni (HTTP ${error.response?.statusCode ?? 'unknown'}).';
    }
    return 'Dashboard data load kora jayni.';
  }
}