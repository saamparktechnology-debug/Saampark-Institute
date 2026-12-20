import 'package:material_ui/material_ui.dart';

import '../features/auth/screens/login_screen.dart';
import '../features/auth/screens/register_screen.dart';
import '../features/dashboard/screens/dashboard_screen.dart';
import '../features/onboarding/screens/onboarding_screen.dart';
import '../features/courses/screens/courses_screen.dart';
import '../features/courses/screens/course_details_screen.dart';
import '../features/courses/screens/public_store_screen.dart';
import '../features/courses/screens/store_course_detail_screen.dart';
import '../features/materials/screens/materials_screen.dart';
import '../features/assignments/screens/assignments_screen.dart';
import '../features/exams/screens/exams_screen.dart';
import '../features/exams/screens/exam_results_screen.dart';
import '../features/attendance/screens/attendance_screen.dart';
import '../features/calendar/screens/calendar_screen.dart';
import '../features/calendar/screens/class_details_screen.dart';
import '../features/live_learning/screens/live_classes_screen.dart';
import '../features/live_learning/screens/recorded_classes_screen.dart';
import '../features/notifications/screens/notifications_screen.dart';
import '../features/profile/screens/profile_screen.dart';
import '../features/wallet/screens/wallet_screen.dart';
import '../features/wallet/screens/payment_history_screen.dart';
import '../features/certificates/screens/certificates_screen.dart';
import '../features/referrals/screens/referrals_screen.dart';
import '../features/support/screens/support_screen.dart';
import '../features/support/screens/ticket_details_screen.dart';
import '../features/doubts/screens/teacher_doubts_screen.dart';
import '../features/doubts/screens/ai_doubt_solver_screen.dart';
import '../features/profile/screens/settings_screen.dart';
import '../features/shared/screens/student_feature_screen.dart';
import '../features/shared/screens/student_screen_catalog.dart';

class AppRouter {
  AppRouter._();

  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';
  static const String dashboard = '/dashboard';
  static const String courses = '/courses';
  static const String courseDetails = '/course-details';
  static const String publicStore = '/store';
  static const String storeCourseDetail = '/store-course-detail';
  static const String studyResources = '/study-resources';
  static const String materials = '/materials';
  static const String assignments = '/assignments';
  static const String exams = '/exams';
  static const String examResults = '/exam-results';
  static const String attendance = '/attendance';
  static const String calendar = '/calendar';
  static const String classDetails = '/class-details';
  static const String notifications = '/notifications';
  static const String profile = '/profile';
  static const String wallet = '/wallet';
  static const String redeemWallet = '/redeem-wallet';
  static const String checkout = '/checkout';
  static const String planSelection = '/plan-selection';
  static const String paymentHistory = '/payment-history';
  static const String certificates = '/certificates';
  static const String referrals = '/referrals';
  static const String support = '/support';
  static const String ticketDetails = '/ticket-details';
  static const String settings = '/settings';
  static const String liveClasses = '/live-classes';
  static const String recordedClasses = '/recorded-classes';
  static const String enrollments = '/enrollments';
  static const String performance = '/performance';
  static const String doubts = '/doubts';
  static const String aiDoubts = '/ai-doubts';

  static Route<dynamic> onGenerateRoute(
    RouteSettings settings, {
    ValueChanged<ThemeMode>? onThemeModeChanged,
  }) {
    final name = settings.name ?? login;
    Widget page;

    switch (name) {
      case onboarding:
        page = OnboardingScreen(onThemeModeChanged: onThemeModeChanged);
        break;
      case login:
        page = StudentLoginScreen(onThemeModeChanged: onThemeModeChanged);
        break;
      case register:
        page = const StudentRegisterScreen();
        break;
      case dashboard:
        page = StudentDashboardScreen(onThemeModeChanged: onThemeModeChanged);
        break;
      case courses:
      case enrollments:
        page = CoursesScreen(onThemeModeChanged: onThemeModeChanged);
        break;
      case courseDetails:
        page = CourseDetailsScreen(onThemeModeChanged: onThemeModeChanged);
        break;
      case publicStore:
        page = PublicStoreScreen(onThemeModeChanged: onThemeModeChanged);
        break;
      case storeCourseDetail:
        page = StoreCourseDetailScreen(onThemeModeChanged: onThemeModeChanged);
        break;
      case studyResources:
      case materials:
        page = MaterialsScreen(onThemeModeChanged: onThemeModeChanged);
        break;
      case assignments:
        page = AssignmentsScreen(onThemeModeChanged: onThemeModeChanged);
        break;
      case exams:
        page = ExamsScreen(onThemeModeChanged: onThemeModeChanged);
        break;
      case examResults:
      case performance:
        page = ExamResultsScreen(onThemeModeChanged: onThemeModeChanged);
        break;
      case attendance:
        page = AttendanceScreen(onThemeModeChanged: onThemeModeChanged);
        break;
      case calendar:
        page = CalendarScreen(onThemeModeChanged: onThemeModeChanged);
        break;
      case classDetails:
        page = ClassDetailsScreen(onThemeModeChanged: onThemeModeChanged);
        break;
      case liveClasses:
        page = LiveClassesScreen(onThemeModeChanged: onThemeModeChanged);
        break;
      case recordedClasses:
        page = RecordedClassesScreen(onThemeModeChanged: onThemeModeChanged);
        break;
      case notifications:
        page = NotificationsScreen(onThemeModeChanged: onThemeModeChanged);
        break;
      case profile:
        page = ProfileScreen(onThemeModeChanged: onThemeModeChanged);
        break;
      case wallet:
      case checkout:
      case planSelection:
      case redeemWallet:
        page = WalletScreen(onThemeModeChanged: onThemeModeChanged);
        break;
      case paymentHistory:
        page = PaymentHistoryScreen(onThemeModeChanged: onThemeModeChanged);
        break;
      case certificates:
        page = CertificatesScreen(onThemeModeChanged: onThemeModeChanged);
        break;
      case referrals:
        page = ReferralsScreen(onThemeModeChanged: onThemeModeChanged);
        break;
      case doubts:
        page = TeacherDoubtsScreen(onThemeModeChanged: onThemeModeChanged);
        break;
      case aiDoubts:
        page = AiDoubtSolverScreen(onThemeModeChanged: onThemeModeChanged);
        break;
      case support:
        page = SupportScreen(onThemeModeChanged: onThemeModeChanged);
        break;
      case ticketDetails:
        page = TicketDetailsScreen(onThemeModeChanged: onThemeModeChanged);
        break;
      case AppRouter.settings:
        page = SettingsScreen(onThemeModeChanged: onThemeModeChanged);
        break;
      default:
        final def = StudentScreenCatalog.byRoute(name);
        page = def != null
            ? StudentFeatureScreen(
                definition: def,
                onThemeModeChanged: onThemeModeChanged,
              )
            : StudentLoginScreen(onThemeModeChanged: onThemeModeChanged);
    }

    return MaterialPageRoute<void>(builder: (_) => page, settings: settings);
  }
}
