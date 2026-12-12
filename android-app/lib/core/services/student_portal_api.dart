import 'package:dio/dio.dart';

import '../network/api_client.dart';
import '../storage/token_storage.dart';

class StudentPortalApi {
  StudentPortalApi._();

  static Future<bool> _isOffline() => TokenStorage.isOfflineSession();

  static List<Map<String, dynamic>> _asList(dynamic raw) {
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    if (raw is Map) {
      for (final key in [
        'items',
        'records',
        'notifications',
        'announcements',
        'referrals',
        'redemptions',
        'installments',
        'payments',
        'courses',
        'enrollments',
        'materials',
        'sessions',
        'data',
      ]) {
        if (raw[key] is List) {
          return (raw[key] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      }
      return [Map<String, dynamic>.from(raw)];
    }
    return const [];
  }

  static Future<bool> _hasActiveSession() async {
    try {
      if (await _isOffline()) return false;
      final token = await TokenStorage.getAccessToken();
      return token != null && token.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  static Future<List<Map<String, dynamic>>> fetchRouteData(String route) async {
    if (!await _hasActiveSession()) return const [];

    switch (route) {
      case '/courses':
      case '/course-details':
        final res = await ApiClient.dio.get<Map<String, dynamic>>('/courses');
        return _asList(res.data?['data']);

      case '/enrollments':
        final res =
            await ApiClient.dio.get<Map<String, dynamic>>('/enrollments');
        return _asList(res.data?['data']);

      case '/materials':
      case '/study-resources':
        final res = await ApiClient.dio.get<Map<String, dynamic>>('/materials');
        return _asList(res.data?['data']);

      case '/live-classes':
      case '/class-details':
        final res =
            await ApiClient.dio.get<Map<String, dynamic>>('/live-classes');
        return _asList(res.data?['data']);

      case '/recorded-classes':
        final res =
            await ApiClient.dio.get<Map<String, dynamic>>('/recordings');
        return _asList(res.data?['data']);

      case '/attendance':
        final res = await ApiClient.dio
            .get<Map<String, dynamic>>('/attendance/sessions');
        return _asList(res.data?['data']);

      case '/assignments':
        final res =
            await ApiClient.dio.get<Map<String, dynamic>>('/assignments');
        return _asList(res.data?['data']);

      case '/exams':
      case '/exam-results':
        final res = await ApiClient.dio.get<Map<String, dynamic>>('/exams');
        return _asList(res.data?['data']);

      case '/performance':
        final res = await ApiClient.dio
            .get<Map<String, dynamic>>('/exams/performance');
        return _asList(res.data?['data']);

      case '/certificates':
        final res =
            await ApiClient.dio.get<Map<String, dynamic>>('/certificates');
        return _asList(res.data?['data']);

      case '/wallet':
      case '/checkout':
        final res =
            await ApiClient.dio.get<Map<String, dynamic>>('/wallets/me');
        return _asList(res.data?['data']);

      case '/redeem-wallet':
        final res = await ApiClient.dio
            .get<Map<String, dynamic>>('/wallets/redemptions');
        return _asList(res.data?['data']);

      case '/payment-history':
        final res = await ApiClient.dio.get<Map<String, dynamic>>('/payments');
        return _asList(res.data?['data']);

      case '/referrals':
        final res = await ApiClient.dio.get<Map<String, dynamic>>('/referrals');
        return _asList(res.data?['data']);

      case '/calendar':
        final res =
            await ApiClient.dio.get<Map<String, dynamic>>('/calendar/events');
        return _asList(res.data?['data']);

      case '/notifications':
        final res =
            await ApiClient.dio.get<Map<String, dynamic>>('/notifications');
        return _asList(res.data?['data']);

      case '/profile':
        final res =
            await ApiClient.dio.get<Map<String, dynamic>>('/calendar/profile');
        return _asList(res.data?['data']);

      case '/support':
      case '/ticket-details':
        final res =
            await ApiClient.dio.get<Map<String, dynamic>>('/support/tickets');
        return _asList(res.data?['data']);

      default:
        return const [];
    }
  }

  /// Loads aggregated student portal data for the 5-tab Dashboard & Drawer.
  static Future<Map<String, dynamic>> fetchDashboardBundle() async {
    if (!await _hasActiveSession()) {
      return <String, dynamic>{'offline': true};
    }

    Future<List<Map<String, dynamic>>> safeFetch(String route) async {
      try {
        return await fetchRouteData(route);
      } catch (_) {
        return const [];
      }
    }

    final results = await Future.wait([
      safeFetch('/profile'),
      safeFetch('/enrollments'),
      safeFetch('/courses'),
      safeFetch('/live-classes'),
      safeFetch('/notifications'),
      safeFetch('/wallet'),
      safeFetch('/payment-history'),
    ]);

    return <String, dynamic>{
      'offline': false,
      'profile': results[0].isNotEmpty ? results[0].first : <String, dynamic>{},
      'enrollments': results[1],
      'courses': results[2],
      'liveClasses': results[3],
      'notifications': results[4],
      'wallet': results[5].isNotEmpty ? results[5].first : <String, dynamic>{},
      'payments': results[6],
    };
  }

  // -------------------- COURSES, CATEGORIES & ENROLLMENTS --------------------

  static Future<List<Map<String, dynamic>>> fetchCourses() async {
    return fetchRouteData('/courses');
  }

  static Future<List<Map<String, dynamic>>> fetchCourseCategories() async {
    return listCourseCategories();
  }

  static Future<List<Map<String, dynamic>>> listCourseCategories() async {
    if (!await _hasActiveSession()) return const [];
    final res =
        await ApiClient.dio.get<Map<String, dynamic>>('/courses/categories');
    return _asList(res.data?['data']);
  }

  static Future<Map<String, dynamic>> getCourseDetail(String courseId) async {
    final res = await ApiClient.dio.get<Map<String, dynamic>>(
      '/courses/$courseId',
    );
    final data = res.data?['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return const {};
  }

  /// Verified backend route: POST /courses/:courseId/lessons/:lessonId/complete
  static Future<Map<String, dynamic>> toggleLessonComplete({
    required String courseId,
    required String lessonId,
    bool completed = true,
  }) async {
    final res = await ApiClient.dio.post<Map<String, dynamic>>(
      '/courses/$courseId/lessons/$lessonId/complete',
      data: {'completed': completed},
    );
    final data = res.data?['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return const {};
  }

  static Future<Map<String, dynamic>> initiateEnrollment({
    required String courseId,
    required String paymentPlanTemplateId,
  }) async {
    final res = await ApiClient.dio.post<Map<String, dynamic>>(
      '/enrollments',
      data: {
        'courseId': courseId,
        'paymentPlanTemplateId': paymentPlanTemplateId,
      },
    );
    final data = res.data?['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return const {};
  }

  static Future<Map<String, dynamic>> updateCourseOnboarding({
    required String enrollmentId,
    bool? step2AcademicPolicyAccepted,
    bool? step3WhatsappAlertsOptIn,
    String? whatsappNumber,
    bool? step4StarterKitAndFirstLesson,
  }) async {
    final payload = <String, dynamic>{};
    if (step2AcademicPolicyAccepted != null) {
      payload['step2AcademicPolicyAccepted'] = step2AcademicPolicyAccepted;
    }
    if (step3WhatsappAlertsOptIn != null) {
      payload['step3WhatsappAlertsOptIn'] = step3WhatsappAlertsOptIn;
    }
    if (whatsappNumber != null && whatsappNumber.trim().isNotEmpty) {
      payload['whatsappNumber'] = whatsappNumber.trim();
    }
    if (step4StarterKitAndFirstLesson != null) {
      payload['step4StarterKitAndFirstLesson'] = step4StarterKitAndFirstLesson;
    }
    final res = await ApiClient.dio.patch<Map<String, dynamic>>(
      '/enrollments/$enrollmentId/onboarding',
      data: payload,
    );
    final data = res.data?['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return const {};
  }

  // -------------------- MATERIALS & PDF DOWNLOADS --------------------

  static Future<List<Map<String, dynamic>>> listAccessibleMaterials({
    String? courseId,
    String? category,
  }) async {
    if (!await _hasActiveSession()) return const [];
    final qp = <String, dynamic>{};
    if (courseId != null && courseId.isNotEmpty) qp['courseId'] = courseId;
    if (category != null && category.isNotEmpty && category != 'ALL') {
      qp['category'] = category;
    }
    final res = await ApiClient.dio.get<Map<String, dynamic>>(
      '/materials',
      queryParameters: qp.isEmpty ? null : qp,
    );
    return _asList(res.data?['data']);
  }

  static Future<Map<String, dynamic>> getMaterialDownloadInfo(
    String materialId,
  ) async {
    final res = await ApiClient.dio.get<Map<String, dynamic>>(
      '/materials/$materialId/download',
    );
    final data = res.data?['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return const {};
  }

  // -------------------- LIVE CLASSES & RECORDINGS --------------------

  static Future<Map<String, dynamic>> getLiveClassJoinToken(
    String liveClassId,
  ) async {
    final res = await ApiClient.dio.post<Map<String, dynamic>>(
      '/live-classes/$liveClassId/join-token',
    );
    final data = res.data?['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return const {};
  }

  static Future<void> leaveLiveClass(String liveClassId) async {
    await ApiClient.dio.post<Map<String, dynamic>>(
      '/live-classes/$liveClassId/leave',
    );
  }

  static Future<Map<String, dynamic>> saveRecordingProgress({
    required String recordingId,
    required int lastPositionSeconds,
    required int watchedSeconds,
    bool completed = false,
  }) async {
    final res = await ApiClient.dio.post<Map<String, dynamic>>(
      '/recordings/$recordingId/progress',
      data: {
        'lastPositionSeconds': lastPositionSeconds,
        'watchedSeconds': watchedSeconds,
        'completed': completed,
      },
    );
    final data = res.data?['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return const {};
  }

  // -------------------- ASSIGNMENTS, CBT EXAMS & PERFORMANCE --------------------

  static Future<Map<String, dynamic>> submitAssignment({
    required String assignmentId,
    required String submissionText,
    String? fileName,
  }) async {
    final res = await ApiClient.dio.post<Map<String, dynamic>>(
      '/assignments/$assignmentId/submit',
      data: {
        'submissionText': submissionText.trim(),
        if (fileName != null && fileName.trim().isNotEmpty)
          'fileName': fileName.trim(),
      },
    );
    final data = res.data?['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return const {};
  }

  static Future<Map<String, dynamic>> saveExamProgress({
    required String examId,
    required Map<String, String> answers,
    int? remainingSeconds,
    int tabSwitchCount = 0,
  }) async {
    final res = await ApiClient.dio.post<Map<String, dynamic>>(
      '/exams/$examId/save-progress',
      data: {
        'answers': answers,
        'remainingSeconds': ?remainingSeconds,
        'tabSwitchCount': tabSwitchCount,
        'fullscreenExits': 0,
        'copyPasteBlockedCount': 0,
        'violations': const <Map<String, dynamic>>[],
      },
    );
    final data = res.data?['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return const {};
  }

  static Future<Map<String, dynamic>> submitExamAttempt({
    required String examId,
    required Map<String, String> answers,
    int tabSwitchCount = 0,
    bool autoSubmittedByProctor = false,
  }) async {
    final res = await ApiClient.dio.post<Map<String, dynamic>>(
      '/exams/$examId/submit-attempt',
      data: {
        'answers': answers,
        'tabSwitchCount': tabSwitchCount,
        'fullscreenExits': 0,
        'copyPasteBlockedCount': 0,
        'autoSubmittedByProctor': autoSubmittedByProctor,
        'violations': const <Map<String, dynamic>>[],
      },
    );
    final data = res.data?['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return const {};
  }

  static Future<Map<String, dynamic>> getStudentPerformanceAnalytics() async {
    if (!await _hasActiveSession()) return const {};
    final res = await ApiClient.dio.get<Map<String, dynamic>>(
      '/dashboards/student/performance',
    );
    final data = res.data?['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return const {};
  }

  static Future<Map<String, dynamic>> getExamPerformance() async {
    if (!await _hasActiveSession()) return const {};
    final res = await ApiClient.dio.get<Map<String, dynamic>>(
      '/exams/performance',
    );
    final data = res.data?['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return const {};
  }

  // -------------------- PAYMENTS, WALLET & REFERRALS --------------------

  static Future<Map<String, dynamic>> createRazorpayOrder({
    required String enrollmentId,
    int installmentSequenceNumber = 1,
    bool useWalletBalance = false,
  }) async {
    final res = await ApiClient.dio.post<Map<String, dynamic>>(
      '/payments/orders',
      data: {
        'enrollmentId': enrollmentId,
        'installmentSequenceNumber': installmentSequenceNumber,
        'useWalletBalance': useWalletBalance,
        'idempotencyKey': 'mob_ord_${DateTime.now().millisecondsSinceEpoch}',
      },
    );
    final data = res.data?['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return Map<String, dynamic>.from(res.data ?? const {});
  }

  static Future<Map<String, dynamic>> verifyRazorpayPayment({
    required String enrollmentId,
    required int installmentSequenceNumber,
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    final res = await ApiClient.dio.post<Map<String, dynamic>>(
      '/payments/verify-checkout',
      data: {
        'enrollmentId': enrollmentId,
        'installmentSequenceNumber': installmentSequenceNumber,
        'razorpayOrderId': razorpayOrderId,
        'razorpayPaymentId': razorpayPaymentId,
        'razorpaySignature': razorpaySignature,
      },
    );
    final data = res.data?['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return Map<String, dynamic>.from(res.data ?? const {});
  }

  static Future<Map<String, dynamic>> updatePaymentGstDetails({
    required String transactionId,
    required String placeOfSupplyState,
    String? customerGstin,
  }) async {
    final res = await ApiClient.dio.patch<Map<String, dynamic>>(
      '/payments/$transactionId/gst-details',
      data: {
        'placeOfSupplyState': placeOfSupplyState.trim(),
        if (customerGstin != null && customerGstin.trim().isNotEmpty)
          'customerGstin': customerGstin.trim().toUpperCase(),
      },
    );
    final data = res.data?['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return Map<String, dynamic>.from(res.data ?? const {});
  }

  static Future<void> requestUpiRedemption({
    required double amount,
    required String upiId,
  }) async {
    await ApiClient.dio.post<Map<String, dynamic>>(
      '/wallets/redemptions',
      data: {
        'amount': amount,
        'upiId': upiId.trim(),
        'idempotencyKey': 'mob_${DateTime.now().millisecondsSinceEpoch}',
      },
    );
  }

  static Future<Map<String, dynamic>> getReferralSummary() async {
    if (!await _hasActiveSession()) return const {};
    final res = await ApiClient.dio.get<Map<String, dynamic>>('/referrals');
    final data = res.data?['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return {'myReferralCode': null, 'items': _asList(data)};
  }

  // -------------------- ATTENDANCE, NOTIFICATIONS & ANNOUNCEMENTS --------------------

  static Future<void> submitAttendanceCode(
    String sessionId,
    String code,
  ) async {
    await ApiClient.dio.post<Map<String, dynamic>>(
      '/attendance/sessions/$sessionId/submit-code',
      data: {'code': code.trim()},
    );
  }

  /// Verified backend route: PATCH /notifications/read-all
  static Future<void> markAllNotificationsRead() async {
    await ApiClient.dio.patch<Map<String, dynamic>>('/notifications/read-all');
  }

  static Future<void> markNotificationRead(String notificationId) async {
    await ApiClient.dio.patch<Map<String, dynamic>>(
      '/notifications/$notificationId/read',
    );
  }

  static Future<void> deleteNotification(String notificationId) async {
    await ApiClient.dio.delete<Map<String, dynamic>>(
      '/notifications/$notificationId',
    );
  }

  static Future<List<Map<String, dynamic>>> listAnnouncements() async {
    if (!await _hasActiveSession()) return const [];
    final res = await ApiClient.dio.get<Map<String, dynamic>>(
      '/notifications/announcements',
    );
    return _asList(res.data?['data']);
  }

  // -------------------- PROFILE, SECURITY & SUPPORT --------------------

  static Future<Map<String, dynamic>> getProfile() async {
    if (!await _hasActiveSession()) return const {};
    final res =
        await ApiClient.dio.get<Map<String, dynamic>>('/calendar/profile');
    final data = res.data?['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return const {};
  }

  static Future<Map<String, dynamic>> updateProfile(
    Map<String, dynamic> payload,
  ) async {
    final res = await ApiClient.dio.patch<Map<String, dynamic>>(
      '/calendar/profile',
      data: payload,
    );
    final data = res.data?['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return const {};
  }

  static Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await ApiClient.dio.post<Map<String, dynamic>>(
      '/auth/change-password',
      data: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      },
    );
  }

  static Future<List<Map<String, dynamic>>> listActiveSessions() async {
    if (!await _hasActiveSession()) return const [];
    final res = await ApiClient.dio.get<Map<String, dynamic>>('/auth/sessions');
    return _asList(res.data?['data']);
  }

  static Future<void> revokeSession(String sessionId) async {
    await ApiClient.dio.delete<Map<String, dynamic>>(
      '/auth/sessions/$sessionId',
    );
  }

  static Future<void> revokeOtherSessions() async {
    await ApiClient.dio.post<Map<String, dynamic>>(
      '/auth/sessions/revoke-others',
    );
  }

  /// Verified backend enum: STUDENT_QUERY, PAYMENT_ISSUE, ENROLLMENT_ISSUE, COURSE_ISSUE, LIVE_CLASS_ISSUE
  static Future<void> createSupportTicket({
    required String subject,
    required String description,
    String category = 'STUDENT_QUERY',
    String priority = 'MEDIUM',
  }) async {
    await ApiClient.dio.post<Map<String, dynamic>>(
      '/support/tickets',
      data: {
        'category': category,
        'priority': priority,
        'subject': subject.trim(),
        'description': description.trim(),
      },
    );
  }

  static Future<Map<String, dynamic>> replyToSupportTicket({
    required String ticketId,
    required String message,
  }) async {
    final res = await ApiClient.dio.post<Map<String, dynamic>>(
      '/support/tickets/$ticketId/messages',
      data: {'message': message.trim(), 'isInternalNote': false},
    );
    final data = res.data?['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return const {};
  }

  // -------------------- CERTIFICATES & DOUBTS --------------------

  static Future<Map<String, dynamic>> verifyCertificate(
    String certificateNumber,
  ) async {
    final encoded = Uri.encodeComponent(certificateNumber.trim());
    final res = await ApiClient.dio.get<Map<String, dynamic>>(
      '/certificates/verify/$encoded',
    );
    final data = res.data?['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return const {};
  }

  static Future<List<Map<String, dynamic>>> listTeacherDoubts({
    String? status,
  }) async {
    final res = await ApiClient.dio.get<Map<String, dynamic>>(
      '/doubts',
      queryParameters:
          (status != null && status != 'ALL') ? {'status': status} : null,
    );
    return _asList(res.data?['data']);
  }

  static Future<Map<String, dynamic>> createTeacherDoubt({
    required String courseId,
    required String title,
    required String description,
    String priority = 'NORMAL',
  }) async {
    final res = await ApiClient.dio.post<Map<String, dynamic>>(
      '/doubts',
      data: {
        'courseId': courseId,
        'title': title.trim(),
        'description': description.trim(),
        'priority': priority,
      },
    );
    final data = res.data?['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return const {};
  }

  static Future<Map<String, dynamic>> replyToTeacherDoubt({
    required String doubtId,
    required String body,
  }) async {
    final res = await ApiClient.dio.post<Map<String, dynamic>>(
      '/doubts/$doubtId/messages',
      data: {'body': body.trim()},
    );
    final data = res.data?['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return const {};
  }

  static Future<Map<String, dynamic>> getAiTutorStatus() async {
    final res = await ApiClient.dio.get<Map<String, dynamic>>(
      '/ai-doubts/status',
    );
    final data = res.data?['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return const {};
  }

  static Future<List<Map<String, dynamic>>> listAiConversations() async {
    final res = await ApiClient.dio.get<Map<String, dynamic>>(
      '/ai-doubts/conversations',
    );
    return _asList(res.data?['data']);
  }

  static Future<Map<String, dynamic>> getAiConversation(
    String conversationId,
  ) async {
    final res = await ApiClient.dio.get<Map<String, dynamic>>(
      '/ai-doubts/conversations/$conversationId',
    );
    final data = res.data?['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return const {};
  }

  static Future<Map<String, dynamic>> createAiConversation({
    String? title,
    String? courseId,
  }) async {
    final res = await ApiClient.dio.post<Map<String, dynamic>>(
      '/ai-doubts/conversations',
      data: {
        if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
        if (courseId != null && courseId.trim().isNotEmpty)
          'courseId': courseId.trim(),
      },
    );
    final data = res.data?['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return const {};
  }

  static Future<Map<String, dynamic>> sendAiDoubtMessage({
    required String conversationId,
    required String question,
  }) async {
    final res = await ApiClient.dio.post<Map<String, dynamic>>(
      '/ai-doubts/conversations/$conversationId/messages',
      data: {'question': question.trim()},
    );
    final data = res.data?['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return const {};
  }

  static Future<Map<String, dynamic>> regenerateAiDoubtMessage(
    String conversationId,
  ) async {
    final res = await ApiClient.dio.post<Map<String, dynamic>>(
      '/ai-doubts/conversations/$conversationId/regenerate',
    );
    final data = res.data?['data'];
    if (data is Map) return Map<String, dynamic>.from(data);
    return const {};
  }

  static Future<void> deleteAiConversation(String conversationId) async {
    await ApiClient.dio.delete<Map<String, dynamic>>(
      '/ai-doubts/conversations/$conversationId',
    );
  }

  static String errorMessage(Object error) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['message'] is String) {
        return data['message'] as String;
      }
      if (error.response == null) {
        return 'Unable to reach server. Please check your internet connection.';
      }
      return 'Request failed (HTTP ${error.response?.statusCode ?? 'unknown'}).';
    }
    return 'Something went wrong. Please try again.';
  }

  // =========================================================================
  // Additional Full Backend API Integrations (Auth, Master Data, QBank, Course Doubts)
  // =========================================================================

  /// GET /api/v1/auth/me
  static Future<Map<String, dynamic>> fetchAuthMe() async {
    if (!await _hasActiveSession()) return const {};
    final res = await ApiClient.dio.get<Map<String, dynamic>>('/auth/me');
    final data = res.data?['data'];
    if (data is Map && data['user'] is Map) {
      return Map<String, dynamic>.from(data['user'] as Map);
    }
    return data is Map ? Map<String, dynamic>.from(data) : const {};
  }

  /// GET /api/v1/enrollments/:enrollmentId
  static Future<Map<String, dynamic>> fetchEnrollmentById(
    String enrollmentId,
  ) async {
    if (!await _hasActiveSession()) return const {};
    final res = await ApiClient.dio.get<Map<String, dynamic>>(
      '/enrollments/$enrollmentId',
    );
    final data = res.data?['data'];
    return data is Map ? Map<String, dynamic>.from(data) : const {};
  }

  /// GET /api/v1/wallets/redemptions
  static Future<List<Map<String, dynamic>>> fetchWalletRedemptions() async {
    if (!await _hasActiveSession()) return const [];
    final res = await ApiClient.dio.get<Map<String, dynamic>>(
      '/wallets/redemptions',
    );
    return _asList(res.data?['data']);
  }

  /// GET /api/v1/master-data/subjects
  static Future<List<Map<String, dynamic>>> fetchSubjects({
    String? courseId,
  }) async {
    if (!await _hasActiveSession()) return const [];
    final res = await ApiClient.dio.get<Map<String, dynamic>>(
      '/master-data/subjects',
      queryParameters: courseId != null && courseId.isNotEmpty
          ? {'courseId': courseId}
          : null,
    );
    return _asList(res.data?['data']);
  }

  /// GET /api/v1/question-bank
  static Future<List<Map<String, dynamic>>> fetchQuestionBank({
    String? subjectId,
    String? courseId,
    String? difficulty,
    int page = 1,
    int limit = 20,
  }) async {
    if (!await _hasActiveSession()) return const [];
    final query = <String, dynamic>{'page': page, 'limit': limit};
    if (subjectId != null && subjectId.isNotEmpty) query['subjectId'] = subjectId;
    if (courseId != null && courseId.isNotEmpty) query['courseId'] = courseId;
    if (difficulty != null && difficulty.isNotEmpty) query['difficulty'] = difficulty;
    final res = await ApiClient.dio.get<Map<String, dynamic>>(
      '/question-bank',
      queryParameters: query,
    );
    return _asList(res.data?['data']);
  }

  /// GET /api/v1/courses/:courseId/doubts
  static Future<List<Map<String, dynamic>>> listCourseDoubts(
    String courseId,
  ) async {
    if (!await _hasActiveSession()) return const [];
    final res = await ApiClient.dio.get<Map<String, dynamic>>(
      '/courses/$courseId/doubts',
    );
    return _asList(res.data?['data']);
  }

  /// POST /api/v1/courses/:courseId/doubts
  static Future<Map<String, dynamic>> createCourseDoubt({
    required String courseId,
    required String title,
    required String body,
  }) async {
    final res = await ApiClient.dio.post<Map<String, dynamic>>(
      '/courses/$courseId/doubts',
      data: {'title': title.trim(), 'body': body.trim()},
    );
    final data = res.data?['data'];
    return data is Map ? Map<String, dynamic>.from(data) : const {};
  }

  /// POST /api/v1/courses/:courseId/doubts/:doubtId/replies
  static Future<Map<String, dynamic>> replyCourseDoubt({
    required String courseId,
    required String doubtId,
    required String body,
  }) async {
    final res = await ApiClient.dio.post<Map<String, dynamic>>(
      '/courses/$courseId/doubts/$doubtId/replies',
      data: {'body': body.trim()},
    );
    final data = res.data?['data'];
    return data is Map ? Map<String, dynamic>.from(data) : const {};
  }

  /// GET /api/v1/materials/courses/:courseId
  static Future<List<Map<String, dynamic>>> fetchCourseMaterials(
    String courseId,
  ) async {
    if (!await _hasActiveSession()) return const [];
    final res = await ApiClient.dio.get<Map<String, dynamic>>(
      '/materials/courses/$courseId',
    );
    return _asList(res.data?['data']);
  }

  /// GET /api/v1/materials/stream (signed preview/download bytes)
  static Future<List<int>> fetchSignedMaterialStream(
    Map<String, dynamic> signedQueryParams,
  ) async {
    final res = await ApiClient.dio.get<List<int>>(
      '/materials/stream',
      queryParameters: signedQueryParams,
      options: Options(responseType: ResponseType.bytes),
    );
    return res.data ?? const <int>[];
  }

  /// PATCH /api/v1/doubts/:doubtId
  static Future<Map<String, dynamic>> updateDoubtStatus({
    required String doubtId,
    String status = 'RESOLVED',
    String? priority,
  }) async {
    final payload = <String, dynamic>{'status': status};
    if (priority != null && priority.isNotEmpty) {
      payload['priority'] = priority;
    }
    final res = await ApiClient.dio.patch<Map<String, dynamic>>(
      '/doubts/$doubtId',
      data: payload,
    );
    final data = res.data?['data'];
    return data is Map ? Map<String, dynamic>.from(data) : const {};
  }

  /// POST /api/v1/enrollments/:enrollmentId/verify-payment
  static Future<Map<String, dynamic>> verifyEnrollmentPayment({
    required String enrollmentId,
    required String providerPaymentId,
    required String idempotencyKey,
    int installmentSequenceNumber = 1,
    String provider = 'RAZORPAY',
  }) async {
    final res = await ApiClient.dio.post<Map<String, dynamic>>(
      '/enrollments/$enrollmentId/verify-payment',
      data: {
        'installmentSequenceNumber': installmentSequenceNumber,
        'provider': provider,
        'providerPaymentId': providerPaymentId.trim(),
        'idempotencyKey': idempotencyKey.trim(),
      },
    );
    final data = res.data?['data'];
    return data is Map ? Map<String, dynamic>.from(data) : const {};
  }
}
