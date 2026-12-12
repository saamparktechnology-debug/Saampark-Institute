import 'package:dio/dio.dart';

import '../constants/app_constants.dart';

/// Read-only Public Website & Store API client based on
/// Saampark Institute Public Website API Guide:
/// Base URL: https://apiedu.saampark.com/api/v1/public
class PublicStoreApi {
  PublicStoreApi._();

  static String get publicOrigin {
    final base = AppConstants.baseUrl;
    final idx = base.indexOf('/api/');
    if (idx > 0) return base.substring(0, idx);
    return 'https://apiedu.saampark.com';
  }

  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl: '$publicOrigin/api/v1/public',
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 25),
      headers: const {'Accept': 'application/json'},
      responseType: ResponseType.json,
    ),
  );

  /// Prefix relative cover paths (e.g. /api/v1/courses/covers/...) with origin.
  static String? resolveImageUrl(dynamic rawUrl) {
    if (rawUrl == null) return null;
    final url = rawUrl.toString().trim();
    if (url.isEmpty) return null;
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return url;
    }
    final normalized = url.startsWith('/') ? url : '/$url';
    return '$publicOrigin$normalized';
  }

  static List<Map<String, dynamic>> _asList(dynamic raw) {
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return const [];
  }

  static Map<String, dynamic> _asMap(dynamic raw) {
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return const {};
  }

  /// GET /api/v1/public/overview
  static Future<Map<String, dynamic>> fetchOverview() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('/overview');
      return _asMap(res.data?['data']);
    } catch (_) {
      return const {};
    }
  }

  /// GET /api/v1/public/categories
  static Future<List<Map<String, dynamic>>> fetchCategories() async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('/categories');
      return _asList(res.data?['data']);
    } catch (_) {
      return const [];
    }
  }

  /// GET /api/v1/public/courses
  static Future<Map<String, dynamic>> fetchCourses({
    String? category,
    String? level,
    String? language,
    String? search,
    bool? hasInstallments,
    String sort = 'newest',
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final query = <String, dynamic>{
        'sort': sort,
        'page': page,
        'limit': limit,
      };
      if (category != null && category.isNotEmpty) query['category'] = category;
      if (level != null && level.isNotEmpty) query['level'] = level;
      if (language != null && language.isNotEmpty) query['language'] = language;
      if (search != null && search.trim().isNotEmpty) {
        query['search'] = search.trim();
      }
      if (hasInstallments == true) query['hasInstallments'] = 'true';

      final res = await _dio.get<Map<String, dynamic>>(
        '/courses',
        queryParameters: query,
      );
      return {
        'items': _asList(res.data?['data']),
        'meta': _asMap(res.data?['meta']),
      };
    } catch (_) {
      return {'items': <Map<String, dynamic>>[], 'meta': <String, dynamic>{}};
    }
  }

  /// GET /api/v1/public/courses/:slugOrId
  static Future<Map<String, dynamic>> fetchCourseDetail(String slugOrId) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>('/courses/$slugOrId');
      return _asMap(res.data?['data']);
    } catch (_) {
      return const {};
    }
  }

  /// GET /api/v1/public/courses/:slugOrId/payment-methods
  static Future<Map<String, dynamic>> fetchCoursePaymentMethods(
    String slugOrId,
  ) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/courses/$slugOrId/payment-methods',
      );
      return _asMap(res.data?['data']);
    } catch (_) {
      return const {};
    }
  }

  /// GET /api/v1/public/teachers
  static Future<List<Map<String, dynamic>>> fetchTeachers({
    String? search,
    String? specialization,
    int page = 1,
    int limit = 12,
  }) async {
    try {
      final query = <String, dynamic>{'page': page, 'limit': limit};
      if (search != null && search.trim().isNotEmpty) {
        query['search'] = search.trim();
      }
      if (specialization != null && specialization.trim().isNotEmpty) {
        query['specialization'] = specialization.trim();
      }
      final res = await _dio.get<Map<String, dynamic>>(
        '/teachers',
        queryParameters: query,
      );
      return _asList(res.data?['data']);
    } catch (_) {
      return const [];
    }
  }

  /// GET /api/v1/public/live-schedule
  static Future<List<Map<String, dynamic>>> fetchLiveSchedule({
    String? courseId,
    int limit = 10,
  }) async {
    try {
      final query = <String, dynamic>{'limit': limit};
      if (courseId != null && courseId.isNotEmpty) query['courseId'] = courseId;
      final res = await _dio.get<Map<String, dynamic>>(
        '/live-schedule',
        queryParameters: query,
      );
      return _asList(res.data?['data']);
    } catch (_) {
      return const [];
    }
  }

  /// GET /api/v1/public/announcements
  static Future<List<Map<String, dynamic>>> fetchAnnouncements({
    int page = 1,
    int limit = 10,
  }) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/announcements',
        queryParameters: {'page': page, 'limit': limit},
      );
      return _asList(res.data?['data']);
    } catch (_) {
      return const [];
    }
  }

  /// GET /api/v1/public/courses/:slugOrId/curriculum
  static Future<Map<String, dynamic>> fetchCourseCurriculum(
    String slugOrId,
  ) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/courses/$slugOrId/curriculum',
      );
      return _asMap(res.data?['data']);
    } catch (_) {
      return const {};
    }
  }

  /// GET /api/v1/public/teachers/:teacherIdOrCode
  static Future<Map<String, dynamic>> fetchTeacherProfile(
    String teacherIdOrCode,
  ) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        '/teachers/$teacherIdOrCode',
      );
      return _asMap(res.data?['data']);
    } catch (_) {
      return const {};
    }
  }

  /// GET /api/v1/public/certificates/verify/:certificateNumber
  static Future<Map<String, dynamic>> verifyPublicCertificate(
    String certificateNumber,
  ) async {
    try {
      final encoded = Uri.encodeComponent(certificateNumber.trim());
      final res = await _dio.get<Map<String, dynamic>>(
        '/certificates/verify/$encoded',
      );
      return _asMap(res.data?['data']);
    } catch (_) {
      return const {};
    }
  }
}
