import 'package:dio/dio.dart';

import '../network/api_client.dart';
import 'public_store_api.dart';

/// Complete backend API contract client mapped to Saampark Institute Express/Prisma routes (`/api/v1/...`).
class SaamparkBackendApi {
  SaamparkBackendApi._();

  static Dio get _dio => ApiClient.dio;

  static Map<String, dynamic> _asMap(dynamic raw) {
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return const {};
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

  // --- Health & Public Store ---
  static Future<Map<String, dynamic>> healthCheck() async {
    final res = await _dio.get<Map<String, dynamic>>('/health');
    return _asMap(res.data);
  }

  static Future<Map<String, dynamic>> fetchPublicCourses({
    String? category,
    String? level,
    String? language,
    String? search,
    bool? hasInstallments,
    String sort = 'popular',
    int page = 1,
    int limit = 20,
  }) =>
      PublicStoreApi.fetchCourses(
        category: category,
        level: level,
        language: language,
        search: search,
        hasInstallments: hasInstallments,
        sort: sort,
        page: page,
        limit: limit,
      );

  static Future<Map<String, dynamic>> fetchPublicCourseDetail(String slugOrId) =>
      PublicStoreApi.fetchCourseDetail(slugOrId);

  static Future<Map<String, dynamic>> fetchPublicCourseCurriculum(String slugOrId) =>
      PublicStoreApi.fetchCourseCurriculum(slugOrId);

  static Future<Map<String, dynamic>> fetchPublicPaymentMethods(String slugOrId) =>
      PublicStoreApi.fetchCoursePaymentMethods(slugOrId);

  // --- Auth & Session ---
  static Future<Map<String, dynamic>> login(Map<String, dynamic> payload) async {
    final res = await _dio.post<Map<String, dynamic>>('/auth/login', data: payload);
    return _asMap(res.data);
  }

  static Future<Map<String, dynamic>> registerStudent(Map<String, dynamic> payload) async {
    final res = await _dio.post<Map<String, dynamic>>('/auth/student/register', data: payload);
    return _asMap(res.data);
  }

  static Future<Map<String, dynamic>> loginWithOtp(Map<String, dynamic> payload) async {
    final res = await _dio.post<Map<String, dynamic>>('/auth/login-otp', data: payload);
    return _asMap(res.data);
  }

  static Future<Map<String, dynamic>> getCurrentUser() async {
    final res = await _dio.get<Map<String, dynamic>>('/auth/me');
    return _asMap(res.data?['data']);
  }

  // --- Dashboard & Performance ---
  static Future<Map<String, dynamic>> getStudentDashboardSummary() async {
    final res = await _dio.get<Map<String, dynamic>>('/dashboards/student/summary');
    return _asMap(res.data?['data']);
  }

  static Future<Map<String, dynamic>> getStudentPerformance() async {
    final res = await _dio.get<Map<String, dynamic>>('/dashboards/student/performance');
    return _asMap(res.data?['data']);
  }

  // --- Courses, Enrollments & Payments ---
  static Future<List<Map<String, dynamic>>> listCourses() async {
    final res = await _dio.get<Map<String, dynamic>>('/courses');
    return _asList(res.data?['data']);
  }

  static Future<Map<String, dynamic>> getCourseDetail(String courseId) async {
    final res = await _dio.get<Map<String, dynamic>>('/courses/$courseId');
    return _asMap(res.data?['data']);
  }

  static Future<Map<String, dynamic>> toggleLessonComplete(
    String courseId,
    String lessonId,
    Map<String, dynamic> payload,
  ) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/courses/$courseId/lessons/$lessonId/complete',
      data: payload,
    );
    return _asMap(res.data?['data']);
  }

  static Future<List<Map<String, dynamic>>> listEnrollments() async {
    final res = await _dio.get<Map<String, dynamic>>('/enrollments');
    return _asList(res.data?['data']);
  }

  static Future<Map<String, dynamic>> initiateEnrollment(Map<String, dynamic> payload) async {
    final res = await _dio.post<Map<String, dynamic>>('/enrollments', data: payload);
    return _asMap(res.data?['data']);
  }

  static Future<Map<String, dynamic>> createPaymentOrder(Map<String, dynamic> payload) async {
    final res = await _dio.post<Map<String, dynamic>>('/payments/orders', data: payload);
    return _asMap(res.data?['data']);
  }

  static Future<Map<String, dynamic>> verifyRazorpayCheckout(Map<String, dynamic> payload) async {
    final res = await _dio.post<Map<String, dynamic>>('/payments/verify-checkout', data: payload);
    return _asMap(res.data?['data']);
  }

  // --- Learning Modules: Materials, Live Classes, Recordings, Attendance, Assignments, Exams, Doubts, Notifications, Wallet ---
  static Future<List<Map<String, dynamic>>> listMaterials() async {
    final res = await _dio.get<Map<String, dynamic>>('/materials');
    return _asList(res.data?['data']);
  }

  static Future<List<Map<String, dynamic>>> listLiveClasses() async {
    final res = await _dio.get<Map<String, dynamic>>('/live-classes');
    return _asList(res.data?['data']);
  }

  static Future<Map<String, dynamic>> issueLiveClassJoinToken(String liveClassId) async {
    final res = await _dio.post<Map<String, dynamic>>('/live-classes/$liveClassId/join-token');
    return _asMap(res.data?['data']);
  }

  static Future<List<Map<String, dynamic>>> listRecordings() async {
    final res = await _dio.get<Map<String, dynamic>>('/recordings');
    return _asList(res.data?['data']);
  }

  static Future<Map<String, dynamic>> streamRecording(String recordingId) async {
    final res = await _dio.get<Map<String, dynamic>>('/recordings/$recordingId/stream');
    return _asMap(res.data?['data']);
  }

  static Future<Map<String, dynamic>> downloadRecording(String recordingId) async {
    final res = await _dio.get<Map<String, dynamic>>('/recordings/$recordingId/download');
    return _asMap(res.data?['data']);
  }

  static Future<Map<String, dynamic>> saveRecordingWatchProgress(
    String recordingId, {
    required int lastPositionSeconds,
    required int watchedSeconds,
    bool? completed,
  }) async {
    final body = <String, dynamic>{
      'lastPositionSeconds': lastPositionSeconds,
      'watchedSeconds': watchedSeconds,
    };
    if (completed != null) body['completed'] = completed;
    final res = await _dio.post<Map<String, dynamic>>(
      '/recordings/$recordingId/progress',
      data: body,
    );
    return _asMap(res.data?['data']);
  }


  static Future<List<Map<String, dynamic>>> listAttendanceSessions() async {
    final res = await _dio.get<Map<String, dynamic>>('/attendance/sessions');
    return _asList(res.data?['data']);
  }

  static Future<Map<String, dynamic>> submitAttendanceCode(
    String sessionId,
    Map<String, dynamic> payload,
  ) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/attendance/sessions/$sessionId/submit-code',
      data: payload,
    );
    return _asMap(res.data?['data']);
  }

  static Future<List<Map<String, dynamic>>> listAssignments() async {
    final res = await _dio.get<Map<String, dynamic>>('/assignments');
    return _asList(res.data?['data']);
  }

  static Future<List<Map<String, dynamic>>> listExams() async {
    final res = await _dio.get<Map<String, dynamic>>('/exams');
    return _asList(res.data?['data']);
  }

  static Future<List<Map<String, dynamic>>> listDoubts() async {
    final res = await _dio.get<Map<String, dynamic>>('/doubts');
    return _asList(res.data?['data']);
  }

  static Future<Map<String, dynamic>> createAiConversation(Map<String, dynamic> payload) async {
    final res = await _dio.post<Map<String, dynamic>>('/ai-doubts/conversations', data: payload);
    return _asMap(res.data?['data']);
  }

  static Future<List<Map<String, dynamic>>> listNotifications() async {
    final res = await _dio.get<Map<String, dynamic>>('/notifications');
    return _asList(res.data?['data']);
  }

  static Future<void> markAllNotificationsRead() async {
    await _dio.patch<Map<String, dynamic>>('/notifications/read-all');
  }

  static Future<Map<String, dynamic>> getMyWallet() async {
    final res = await _dio.get<Map<String, dynamic>>('/wallets/me');
    return _asMap(res.data?['data']);
  }

  static Future<List<Map<String, dynamic>>> listReferrals() async {
    final res = await _dio.get<Map<String, dynamic>>('/referrals');
    return _asList(res.data?['data']);
  }
}
