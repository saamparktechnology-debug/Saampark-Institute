import 'package:material_ui/material_ui.dart';

class StudentScreenDefinition {
  const StudentScreenDefinition({
    required this.route,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.emptyTitle,
    required this.emptyMessage,
    this.actions = const [],
  });

  final String route;
  final String title;
  final String subtitle;
  final IconData icon;
  final String emptyTitle;
  final String emptyMessage;
  final List<String> actions;
}

class StudentScreenCatalog {
  StudentScreenCatalog._();

  static const List<StudentScreenDefinition> all = [
    StudentScreenDefinition(
      route: '/courses',
      title: 'my_courses',
      subtitle: 'my_courses_sub',
      icon: Icons.menu_book_rounded,
      emptyTitle: 'no_courses',
      emptyMessage: 'no_courses_msg',
      actions: ['search_courses', 'view_course_details'],
    ),
    StudentScreenDefinition(
      route: '/course-details',
      title: 'course_details',
      subtitle: 'course_details_sub',
      icon: Icons.auto_stories_rounded,
      emptyTitle: 'course_not_selected',
      emptyMessage: 'course_not_selected_msg',
      actions: ['modules', 'lessons', 'resources'],
    ),
    StudentScreenDefinition(
      route: '/materials',
      title: 'study_materials',
      subtitle: 'study_materials_sub',
      icon: Icons.folder_copy_outlined,
      emptyTitle: 'no_materials',
      emptyMessage: 'no_materials_msg',
      actions: ['pdf_documents', 'notes', 'videos'],
    ),
    StudentScreenDefinition(
      route: '/assignments',
      title: 'assignments',
      subtitle: 'assignments_sub',
      icon: Icons.assignment_outlined,
      emptyTitle: 'no_assignments',
      emptyMessage: 'no_assignments_msg',
      actions: ['upcoming', 'submitted', 'past_due'],
    ),
    StudentScreenDefinition(
      route: '/exams',
      title: 'exams',
      subtitle: 'exams_sub',
      icon: Icons.fact_check_outlined,
      emptyTitle: 'no_exams',
      emptyMessage: 'no_exams_msg',
      actions: ['upcoming_exams', 'previous_exams'],
    ),
    StudentScreenDefinition(
      route: '/exam-results',
      title: 'exam_results',
      subtitle: 'exam_results_sub',
      icon: Icons.assessment_outlined,
      emptyTitle: 'no_results',
      emptyMessage: 'no_results_msg',
      actions: ['performance_summary', 'result_history'],
    ),
    StudentScreenDefinition(
      route: '/attendance',
      title: 'attendance',
      subtitle: 'attendance_sub',
      icon: Icons.calendar_month_outlined,
      emptyTitle: 'no_attendance',
      emptyMessage: 'no_attendance_msg',
      actions: ['attendance_summary', 'session_history'],
    ),
    StudentScreenDefinition(
      route: '/calendar',
      title: 'calendar',
      subtitle: 'calendar_sub',
      icon: Icons.event_note_rounded,
      emptyTitle: 'no_calendar_events',
      emptyMessage: 'no_calendar_events_msg',
      actions: ['month_view', 'upcoming_events'],
    ),
    StudentScreenDefinition(
      route: '/class-details',
      title: 'class_details',
      subtitle: 'class_details_sub',
      icon: Icons.video_camera_front_outlined,
      emptyTitle: 'no_class_selected',
      emptyMessage: 'no_class_selected_msg',
      actions: ['class_information', 'teacher_details'],
    ),
    StudentScreenDefinition(
      route: '/notifications',
      title: 'notifications',
      subtitle: 'notifications_sub',
      icon: Icons.notifications_none_rounded,
      emptyTitle: 'all_caught_up',
      emptyMessage: 'notifications_empty_msg',
      actions: ['all', 'unread'],
    ),
    StudentScreenDefinition(
      route: '/profile',
      title: 'my_profile',
      subtitle: 'my_profile_sub',
      icon: Icons.person_outline_rounded,
      emptyTitle: 'profile_unavailable',
      emptyMessage: 'profile_unavailable_msg',
      actions: ['personal_information', 'contact_information'],
    ),
    StudentScreenDefinition(
      route: '/wallet',
      title: 'my_wallet',
      subtitle: 'my_wallet_sub',
      icon: Icons.account_balance_wallet_outlined,
      emptyTitle: 'wallet_unavailable',
      emptyMessage: 'wallet_unavailable_msg',
      actions: ['balance', 'transactions'],
    ),
    StudentScreenDefinition(
      route: '/payment-history',
      title: 'payment_history',
      subtitle: 'payment_history_sub',
      icon: Icons.receipt_long_outlined,
      emptyTitle: 'no_payments',
      emptyMessage: 'no_payments_msg',
      actions: ['all_payments', 'receipts'],
    ),
    StudentScreenDefinition(
      route: '/certificates',
      title: 'certificates',
      subtitle: 'certificates_sub',
      icon: Icons.workspace_premium_outlined,
      emptyTitle: 'no_certificates',
      emptyMessage: 'no_certificates_msg',
      actions: ['issued_certificates', 'download'],
    ),
    StudentScreenDefinition(
      route: '/referrals',
      title: 'refer_earn',
      subtitle: 'refer_earn_sub',
      icon: Icons.card_giftcard_outlined,
      emptyTitle: 'referral_unavailable',
      emptyMessage: 'referral_unavailable_msg',
      actions: ['referral_code', 'referral_history'],
    ),
    StudentScreenDefinition(
      route: '/support',
      title: 'help_support',
      subtitle: 'help_support_sub',
      icon: Icons.support_agent_rounded,
      emptyTitle: 'no_tickets',
      emptyMessage: 'no_tickets_msg',
      actions: ['create_support_ticket', 'ticket_history'],
    ),
    StudentScreenDefinition(
      route: '/ticket-details',
      title: 'ticket_details',
      subtitle: 'ticket_details_sub',
      icon: Icons.forum_outlined,
      emptyTitle: 'no_ticket_selected',
      emptyMessage: 'no_ticket_selected_msg',
      actions: ['conversation', 'ticket_status'],
    ),
    StudentScreenDefinition(
      route: '/live-classes',
      title: 'live_classes',
      subtitle: 'live_classes_sub',
      icon: Icons.live_tv_rounded,
      emptyTitle: 'no_live_classes',
      emptyMessage: 'no_live_classes_msg',
      actions: ['upcoming', 'view_all'],
    ),
    StudentScreenDefinition(
      route: '/recorded-classes',
      title: 'recorded_classes',
      subtitle: 'recorded_classes_sub',
      icon: Icons.ondemand_video_rounded,
      emptyTitle: 'no_recorded_classes',
      emptyMessage: 'no_recorded_classes_msg',
      actions: ['videos', 'view_all'],
    ),
    StudentScreenDefinition(
      route: '/enrollments',
      title: 'my_enrollments',
      subtitle: 'my_enrollments_sub',
      icon: Icons.school_outlined,
      emptyTitle: 'no_enrollments',
      emptyMessage: 'no_enrollments_msg',
      actions: ['my_courses', 'payment_history'],
    ),
    StudentScreenDefinition(
      route: '/performance',
      title: 'performance_analytics',
      subtitle: 'performance_analytics_sub',
      icon: Icons.insights_rounded,
      emptyTitle: 'no_performance_data',
      emptyMessage: 'no_performance_data_msg',
      actions: ['performance_summary', 'exam_results'],
    ),
    StudentScreenDefinition(
      route: '/redeem-wallet',
      title: 'redeem_wallet',
      subtitle: 'redeem_wallet_sub',
      icon: Icons.currency_rupee_rounded,
      emptyTitle: 'no_redemptions',
      emptyMessage: 'no_redemptions_msg',
      actions: ['request_upi_redemption', 'balance'],
    ),
    StudentScreenDefinition(
      route: '/settings',
      title: 'settings',
      subtitle: 'settings_sub',
      icon: Icons.settings_outlined,
      emptyTitle: 'app_preferences',
      emptyMessage: 'app_preferences_msg',
      actions: ['light_theme', 'dark_theme', 'system_default'],
    ),
  ];

  static StudentScreenDefinition? byRoute(String route) {
    for (final item in all) {
      if (item.route == route) return item;
    }
    return null;
  }
}
