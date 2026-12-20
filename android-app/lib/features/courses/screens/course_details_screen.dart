import 'package:material_ui/material_ui.dart';

import '../../../app/app_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localization.dart';
import '../../../core/services/student_portal_api.dart';
import '../../../shared/widgets/app_drawer.dart';
import '../../../shared/widgets/saampark_ui_kit.dart';

class CourseDetailsScreen extends StatefulWidget {
  const CourseDetailsScreen({super.key, this.onThemeModeChanged});

  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  State<CourseDetailsScreen> createState() => _CourseDetailsScreenState();
}

class _CourseDetailsScreenState extends State<CourseDetailsScreen> {
  final TextEditingController _whatsappCtrl = TextEditingController();

  bool _loading = true;
  bool _savingOnboarding = false;
  String? _error;

  Map<String, dynamic>? _enrollment;
  Map<String, dynamic>? _courseDetail;
  Set<String> _completedLessonIds = <String>{};
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final arg = ModalRoute.of(context)?.settings.arguments;
      final courseId = arg is String ? arg : (arg is Map ? arg['courseId']?.toString() : null);
      _loadData(targetCourseId: courseId);
    }
  }

  @override
  void dispose() {
    _whatsappCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData({String? targetCourseId}) async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final enrollments = await StudentPortalApi.fetchRouteData('/enrollments');
      Map<String, dynamic>? matched;
      if (targetCourseId != null && targetCourseId.isNotEmpty) {
        for (final e in enrollments) {
          final cid = (e['courseId'] ?? (e['course'] is Map ? e['course']['id'] : '')).toString();
          if (cid == targetCourseId || e['id'].toString() == targetCourseId) {
            matched = e;
            break;
          }
        }
      }
      matched ??= enrollments.isNotEmpty ? enrollments.first : null;

      final resolvedCourseId = targetCourseId ??
          (matched != null
              ? (matched['courseId'] ??
                      (matched['course'] is Map ? matched['course']['id'] : ''))
                  .toString()
              : null);

      Map<String, dynamic>? courseDetail;
      if (resolvedCourseId != null && resolvedCourseId.isNotEmpty) {
        try {
          courseDetail = await StudentPortalApi.getCourseDetail(resolvedCourseId);
        } catch (_) {
          // Keep enrollment snapshot even if course detail endpoint is restricted
        }
      }

      if (!mounted) return;
      final onboarding = matched?['onboarding'] is Map
          ? Map<String, dynamic>.from(matched!['onboarding'] as Map)
          : const <String, dynamic>{};
      final existingPhone =
          (onboarding['whatsappNumber'] ?? matched?['studentPhone'] ?? '').toString();
      if (_whatsappCtrl.text.isEmpty && existingPhone.isNotEmpty) {
        _whatsappCtrl.text = existingPhone;
      }

      final completedRaw = courseDetail?['completedLessonIds'];
      final completedSet = completedRaw is List
          ? completedRaw.map((e) => e.toString()).toSet()
          : <String>{};

      setState(() {
        _enrollment = matched;
        _courseDetail = courseDetail;
        _completedLessonIds = completedSet;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = StudentPortalApi.errorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _toast(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? AppColors.badgeRed : AppColors.navyPrimary,
      ),
    );
  }

  Future<void> _updateOnboarding({
    bool? step2Policy,
    bool? step3Whatsapp,
    String? whatsappNumber,
    bool? step4StarterKit,
  }) async {
    final enrollmentId = (_enrollment?['id'] ?? '').toString();
    if (enrollmentId.isEmpty || _savingOnboarding) return;

    setState(() => _savingOnboarding = true);
    try {
      final updated = await StudentPortalApi.updateCourseOnboarding(
        enrollmentId: enrollmentId,
        step2AcademicPolicyAccepted: step2Policy,
        step3WhatsappAlertsOptIn: step3Whatsapp,
        whatsappNumber: whatsappNumber,
        step4StarterKitAndFirstLesson: step4StarterKit,
      );
      if (!mounted) return;
      setState(() {
        if (updated.isNotEmpty) {
          _enrollment = updated;
        }
      });
      _toast('Onboarding progress saved.');
    } catch (e) {
      _toast(StudentPortalApi.errorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _savingOnboarding = false);
    }
  }

  Future<void> _toggleLesson(String lessonId) async {
    final courseId = (_courseDetail?['id'] ?? _enrollment?['courseId'] ?? '').toString();
    if (courseId.isEmpty) return;
    try {
      final res = await StudentPortalApi.toggleLessonComplete(
        courseId: courseId,
        lessonId: lessonId,
      );
      if (!mounted) return;
      final completedRaw = res['completedLessonIds'];
      setState(() {
        if (completedRaw is List) {
          _completedLessonIds = completedRaw.map((e) => e.toString()).toSet();
        } else if (_completedLessonIds.contains(lessonId)) {
          _completedLessonIds.remove(lessonId);
        } else {
          _completedLessonIds.add(lessonId);
        }
      });
    } catch (e) {
      _toast(StudentPortalApi.errorMessage(e), isError: true);
    }
  }

  void _openInstallmentCheckout({
    required String enrollmentId,
    required int sequenceNumber,
    required String courseTitle,
    required double amount,
  }) {
    Navigator.of(context).pushNamed(
      AppRouter.checkout,
      arguments: {
        'enrollmentId': enrollmentId,
        'installmentSequenceNumber': sequenceNumber,
        'courseTitle': courseTitle,
        'amount': amount,
      },
    ).then((_) => _loadData(targetCourseId: _enrollment?['courseId']?.toString()));
  }

  Color _statusColor(String status) {
    switch (status.toUpperCase()) {
      case 'ACTIVE':
      case 'PAID':
      case 'COMPLETED':
        return AppColors.walletPillBg;
      case 'PENDING_PAYMENT':
      case 'PENDING':
        return AppColors.orange;
      case 'SUSPENDED_OVERDUE':
      case 'OVERDUE':
        return AppColors.badgeRed;
      default:
        return AppColors.royalBlue;
    }
  }

  @override
  Widget build(BuildContext context) {
    final enrollment = _enrollment;
    final courseTitle = (_courseDetail?['title'] ??
            enrollment?['courseTitle'] ??
            'Course Classroom')
        .toString();
    final courseCode =
        (_courseDetail?['code'] ?? enrollment?['courseCode'] ?? '').toString();
    final status = (enrollment?['status'] ?? 'ACTIVE').toString();
    final progressRaw =
        double.tryParse((enrollment?['progressPercent'] ?? '0').toString()) ?? 0;

    final onboarding = enrollment?['onboarding'] is Map
        ? Map<String, dynamic>.from(enrollment!['onboarding'] as Map)
        : const <String, dynamic>{};

    final step1Done = onboarding['step1PlanAndPaymentVerified'] == true ||
        status == 'ACTIVE' ||
        status == 'COMPLETED';
    final step2Done = onboarding['step2AcademicPolicyAccepted'] == true;
    final step3Done = onboarding['step3WhatsappAlertsOptIn'] == true;
    final step4Done = onboarding['step4StarterKitAndFirstLesson'] == true;
    final completedSteps = (step1Done ? 1 : 0) +
        (step2Done ? 1 : 0) +
        (step3Done ? 1 : 0) +
        (step4Done ? 1 : 0);
    final classroomUnlocked = step1Done && step2Done;

    final installments = enrollment?['installments'] is List
        ? (enrollment!['installments'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : <Map<String, dynamic>>[];

    final sections = _courseDetail?['sections'] is List
        ? (_courseDetail!['sections'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : <Map<String, dynamic>>[];

    return Scaffold(
      backgroundColor: AppColors.scaffold(context),
      appBar: AppBar(
        title: Text(context.t('Course & Onboarding')),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () =>
                _loadData(targetCourseId: enrollment?['courseId']?.toString()),
          ),
        ],
      ),
      drawer: AppDrawer(
        currentRoute: AppRouter.courses,
        onThemeModeChanged: widget.onThemeModeChanged,
      ),
      body: RefreshIndicator(
        onRefresh: () =>
            _loadData(targetCourseId: enrollment?['courseId']?.toString()),
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : enrollment == null
                ? ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      SaamparkCard(
                        child: Column(
                          children: [
                            const Icon(
                              Icons.menu_book_outlined,
                              size: 42,
                              color: AppColors.navyPrimary,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _error ?? 'No active course enrollment found yet.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.titleText(context),
                              ),
                            ),
                            const SizedBox(height: 14),
                            FilledButton(
                              onPressed: () => Navigator.of(context)
                                  .pushNamed(AppRouter.wallet),
                              child: Text(context.t('Browse & Enroll Courses')),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // 1. Course Enrollment Summary Header
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: AppColors.headerGradient,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                if (courseCode.isNotEmpty)
                                  SaamparkStatusPill(
                                    label: courseCode,
                                    backgroundColor:
                                        Colors.white.withValues(alpha: 0.18),
                                  ),
                                const Spacer(),
                                SaamparkStatusPill(
                                  label: status.replaceAll('_', ' '),
                                  backgroundColor: _statusColor(status),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              courseTitle,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Plan: ${enrollment['planTypeSnapshot'] ?? 'FULL'} · Fee: ₹${enrollment['purchasedPriceSnapshot'] ?? '0'}',
                              style: const TextStyle(
                                color: Color(0xFFDCE7FF),
                                fontSize: 12.5,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: LinearProgressIndicator(
                                      value: (progressRaw / 100.0).clamp(0.0, 1.0),
                                      minHeight: 7,
                                      backgroundColor:
                                          Colors.white.withValues(alpha: 0.22),
                                      valueColor:
                                          const AlwaysStoppedAnimation<Color>(
                                        Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  '${progressRaw.toStringAsFixed(0)}%',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      // 2. 4-Step Course Onboarding Checklist
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Course Onboarding Checklist',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.titleText(context),
                              ),
                            ),
                          ),
                          SaamparkStatusPill(
                            label: '$completedSteps / 4 Steps',
                            backgroundColor: completedSteps == 4
                                ? AppColors.walletPillBg
                                : AppColors.royalBlue,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      SaamparkCard(
                        child: Column(
                          children: [
                            // Step 1: Payment Verification
                            _OnboardingStepRow(
                              stepNumber: 1,
                              title: context.t('Plan & First Installment Verified'),
                              subtitle: step1Done
                                  ? 'Payment verified. Enrollment is active.'
                                  : 'Complete your first installment via Razorpay to unlock classes.',
                              completed: step1Done,
                              trailing: step1Done
                                  ? null
                                  : TextButton(
                                      onPressed: () {
                                        final firstDue = installments.isNotEmpty
                                            ? installments.first
                                            : null;
                                        final amt = double.tryParse(
                                              (firstDue?['amount'] ??
                                                      enrollment['purchasedPriceSnapshot'] ??
                                                      '0')
                                                  .toString(),
                                            ) ??
                                            0;
                                        _openInstallmentCheckout(
                                          enrollmentId:
                                              enrollment['id'].toString(),
                                          sequenceNumber:
                                              (firstDue?['sequenceNumber'] is num)
                                                  ? (firstDue!['sequenceNumber']
                                                          as num)
                                                      .toInt()
                                                  : 1,
                                          courseTitle: courseTitle,
                                          amount: amt,
                                        );
                                      },
                                      child: Text(context.t('Pay Now')),
                                    ),
                            ),
                            const Divider(height: 20),

                            // Step 2: Academic Policy Acceptance
                            _OnboardingStepRow(
                              stepNumber: 2,
                              title: context.t('Accept Academic & Attendance Policy'),
                              subtitle:
                                  'Minimum 75% attendance and honest exam conduct are required for certification.',
                              completed: step2Done,
                              trailing: Checkbox(
                                value: step2Done,
                                activeColor: AppColors.navyPrimary,
                                onChanged: _savingOnboarding
                                    ? null
                                    : (v) => _updateOnboarding(
                                          step2Policy: v ?? false,
                                        ),
                              ),
                            ),
                            const Divider(height: 20),

                            // Step 3: WhatsApp & Email Study Alerts
                            _OnboardingStepRow(
                              stepNumber: 3,
                              title: context.t('WhatsApp & Email Study Alerts'),
                              subtitle:
                                  'Receive live class reminders, assignment deadlines, and installment alerts.',
                              completed: step3Done,
                              trailing: Switch(
                                value: step3Done,
                                activeThumbColor: AppColors.walletPillBg,
                                onChanged: _savingOnboarding
                                    ? null
                                    : (v) => _updateOnboarding(
                                          step3Whatsapp: v,
                                          whatsappNumber: _whatsappCtrl.text,
                                        ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _whatsappCtrl,
                                    keyboardType: TextInputType.phone,
                                    decoration: const InputDecoration(
                                      hintText: '+91 9876543210',
                                      prefixIcon: Icon(
                                        Icons.chat_outlined,
                                        size: 19,
                                      ),
                                      isDense: true,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton(
                                  onPressed: _savingOnboarding
                                      ? null
                                      : () => _updateOnboarding(
                                            step3Whatsapp: true,
                                            whatsappNumber: _whatsappCtrl.text,
                                          ),
                                  child: Text(context.t('Save')),
                                ),
                              ],
                            ),
                            const Divider(height: 22),

                            // Step 4: Starter Kit & First Lesson
                            _OnboardingStepRow(
                              stepNumber: 4,
                              title: context.t('Starter Kit & First Lesson Ready'),
                              subtitle:
                                  'Confirm you reviewed the syllabus and starter study materials.',
                              completed: step4Done,
                              trailing: step4Done
                                  ? null
                                  : OutlinedButton(
                                      onPressed: _savingOnboarding
                                          ? null
                                          : () => _updateOnboarding(
                                                step4StarterKit: true,
                                              ),
                                      child: Text(context.t('Complete')),
                                    ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      // 3. Payment & Installment Schedule
                      if (installments.isNotEmpty) ...[
                        SaamparkSectionHeader(
                          title: context.t('Fees & Installment Schedule'),
                          actionLabel: 'Receipts',
                          onActionTap: () => Navigator.of(context)
                              .pushNamed(AppRouter.paymentHistory),
                        ),
                        const SizedBox(height: 10),
                        ...installments.map((inst) {
                          final seq = (inst['sequenceNumber'] is num)
                              ? (inst['sequenceNumber'] as num).toInt()
                              : 1;
                          final amt =
                              double.tryParse((inst['amount'] ?? '0').toString()) ??
                                  0;
                          final st = (inst['status'] ?? 'PENDING').toString();
                          final dueAt = (inst['dueAt'] ?? '').toString();
                          final isDue = st == 'PENDING' || st == 'OVERDUE';

                          return SaamparkCard(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: _statusColor(st)
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Center(
                                    child: Text(
                                      '#$seq',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: _statusColor(st),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Installment $seq · ₹${amt.toStringAsFixed(0)}',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.titleText(context),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        dueAt.length >= 10
                                            ? 'Due: ${dueAt.substring(0, 10)}'
                                            : 'Status: $st',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.subText(context),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (isDue)
                                  FilledButton(
                                    onPressed: () => _openInstallmentCheckout(
                                      enrollmentId: enrollment['id'].toString(),
                                      sequenceNumber: seq,
                                      courseTitle: courseTitle,
                                      amount: amt,
                                    ),
                                    style: FilledButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 8,
                                      ),
                                    ),
                                    child: Text(context.t('Pay')),
                                  )
                                else
                                  SaamparkStatusPill(
                                    label: st,
                                    backgroundColor: _statusColor(st),
                                  ),
                              ],
                            ),
                          );
                        }),
                        const SizedBox(height: 12),
                      ],

                      // 4. Classroom & Lessons (Unlocked after payment + academic policy)
                      SaamparkSectionHeader(title: context.t('Classroom & Lessons')),
                      const SizedBox(height: 10),

                      if (!classroomUnlocked)
                        SaamparkCard(
                          child: Row(
                            children: [
                              const Icon(
                                Icons.lock_outline_rounded,
                                color: AppColors.orange,
                                size: 28,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Complete Step 1 (Payment) and Step 2 (Academic Policy) above to unlock your classroom lessons.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.subText(context),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else if (sections.isEmpty)
                        SaamparkCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Classroom Unlocked',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.titleText(context),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Access your live classes, study materials, and assignments below.',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.subText(context),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  OutlinedButton.icon(
                                    onPressed: () => Navigator.of(context)
                                        .pushNamed(AppRouter.materials),
                                    icon: const Icon(Icons.folder_outlined, size: 17),
                                    label: Text(context.t('Materials')),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () => Navigator.of(context)
                                        .pushNamed(AppRouter.liveClasses),
                                    icon: const Icon(Icons.ondemand_video_outlined, size: 17),
                                    label: Text(context.t('Live Classes')),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () => Navigator.of(context)
                                        .pushNamed(AppRouter.doubts),
                                    icon: const Icon(Icons.forum_outlined, size: 17),
                                    label: Text(context.t('Ask Doubt')),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        )
                      else
                        ...sections.map((sec) {
                          final lessons = sec['lessons'] is List
                              ? (sec['lessons'] as List)
                                  .whereType<Map>()
                                  .map((e) => Map<String, dynamic>.from(e))
                                  .toList()
                              : <Map<String, dynamic>>[];

                          return SaamparkCard(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (sec['title'] ?? 'Module').toString(),
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.titleText(context),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                ...lessons.map((lesson) {
                                  final lid = (lesson['id'] ?? '').toString();
                                  final done = _completedLessonIds.contains(lid);
                                  return CheckboxListTile(
                                    dense: true,
                                    contentPadding: EdgeInsets.zero,
                                    value: done,
                                    activeColor: AppColors.walletPillBg,
                                    title: Text(
                                      (lesson['title'] ?? 'Lesson').toString(),
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        color: AppColors.titleText(context),
                                      ),
                                    ),
                                    onChanged: (_) => _toggleLesson(lid),
                                  );
                                }),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
      ),
    );
  }
}

class _OnboardingStepRow extends StatelessWidget {
  const _OnboardingStepRow({
    required this.stepNumber,
    required this.title,
    required this.subtitle,
    required this.completed,
    this.trailing,
  });

  final int stepNumber;
  final String title;
  final String subtitle;
  final bool completed;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          margin: const EdgeInsets.only(top: 2),
          decoration: BoxDecoration(
            color: completed ? AppColors.walletPillBg : AppColors.softBlueBg,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: completed
                ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
                : Text(
                    '$stepNumber',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.navyPrimary,
                    ),
                  ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13.8,
                  fontWeight: FontWeight.w700,
                  color: AppColors.titleText(context),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.3,
                  color: AppColors.subText(context),
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          trailing!,
        ],
      ],
    );
  }
}
