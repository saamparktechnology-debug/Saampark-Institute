import 'package:material_ui/material_ui.dart';

import '../../../app/app_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/saampark_subject_catalog.dart';
import '../../../core/localization/app_localization.dart';
import '../../../core/services/public_store_api.dart';
import '../../../core/services/student_portal_api.dart';
import '../../../core/storage/token_storage.dart';
import '../../../shared/widgets/app_drawer.dart';
import '../../../shared/widgets/saampark_search_bar.dart';

class StudentDashboardScreen extends StatefulWidget {
  const StudentDashboardScreen({
    super.key,
    this.onThemeModeChanged,
  });

  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  State<StudentDashboardScreen> createState() => _StudentDashboardScreenState();
}

class _StudentDashboardScreenState extends State<StudentDashboardScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _reminderBlinkCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  )..repeat(reverse: true);

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  int _currentTab = 0;

  String _langBadge() {
    switch (AppLocaleController.instance.locale.languageCode) {
      case 'bn':
        return 'বাং';
      case 'hi':
        return 'हिं';
      default:
        return 'EN';
    }
  }

  void _cycleLanguage() {
    final code = AppLocaleController.instance.locale.languageCode;
    final next = code == 'en' ? 'bn' : (code == 'bn' ? 'hi' : 'en');
    AppLocaleController.instance.setLanguage(next);
  }

  String _courseFilter = 'All';
  String _searchQuery = '';
  String _searchFilter = 'All';
  bool _loading = true;

  String? _cachedName;
  String? _cachedEmail;

  Map<String, dynamic> _profile = const {};
  List<Map<String, dynamic>> _enrollments = const [];
  List<Map<String, dynamic>> _courses = const [];
  List<Map<String, dynamic>> _liveClasses = const [];
  List<Map<String, dynamic>> _notifications = const [];
  Map<String, dynamic> _wallet = const {};
  List<Map<String, dynamic>> _publicBatches = const [];
  String _selectedHomeGoalId = '';
  int _homeBatchIndex = 0;
  final PageController _homeBatchCtrl = PageController(viewportFraction: 0.88);

  @override
  void dispose() {
    _reminderBlinkCtrl.dispose();
    _homeBatchCtrl.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadCachedUser();
    _loadData();
  }

  Future<void> _loadCachedUser() async {
    final savedName = await TokenStorage.getSavedUserName();
    final savedEmail = await TokenStorage.getSavedUserEmail();
    if (!mounted) return;
    setState(() {
      _cachedName = savedName;
      _cachedEmail = savedEmail;
    });
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final bundle = await StudentPortalApi.fetchDashboardBundle();
      final publicCourses = await PublicStoreApi.fetchCourses(
        sort: 'popular',
        limit: 10,
      );
      if (!mounted) return;
      final fetchedProfile =
          (bundle['profile'] as Map<String, dynamic>?) ?? const {};
      final resolvedName = fetchedProfile['fullName'] ??
          fetchedProfile['name'] ??
          (fetchedProfile['user'] is Map
              ? fetchedProfile['user']['fullName']
              : null);
      final resolvedEmail = fetchedProfile['email'] ??
          (fetchedProfile['user'] is Map
              ? fetchedProfile['user']['email']
              : null);

      if (resolvedName is String && resolvedName.trim().isNotEmpty) {
        await TokenStorage.saveUserProfile(
          fullName: resolvedName.trim(),
          email: resolvedEmail is String ? resolvedEmail : null,
        );
      }

      if (!mounted) return;
      setState(() {
        _profile = fetchedProfile;
        _enrollments =
            (bundle['enrollments'] as List<Map<String, dynamic>>?) ?? const [];
        _courses =
            (bundle['courses'] as List<Map<String, dynamic>>?) ?? const [];
        _liveClasses =
            (bundle['liveClasses'] as List<Map<String, dynamic>>?) ?? const [];
        _notifications =
            (bundle['notifications'] as List<Map<String, dynamic>>?) ??
                const [];
        _wallet = (bundle['wallet'] as Map<String, dynamic>?) ?? const {};
        _publicBatches =
            (publicCourses['items'] as List<Map<String, dynamic>>?) ?? const [];
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String get _studentName {
    final name = _profile['fullName'] ??
        _profile['name'] ??
        (_profile['user'] is Map ? _profile['user']['fullName'] : null);
    if (name is String && name.trim().isNotEmpty) return name.trim();
    if (_cachedName != null && _cachedName!.trim().isNotEmpty) {
      return _cachedName!.trim();
    }
    return 'Student';
  }

  String get _firstName => _studentName.split(' ').first;

  String get _studentId {
    final code =
        _profile['studentCode'] ?? _profile['enrollmentCode'] ?? _profile['id'];
    if (code is String && code.trim().isNotEmpty) {
      return code.length > 10 ? code.substring(0, 8).toUpperCase() : code;
    }
    return _loading ? '...' : 'STUDENT';
  }

  String get _studentEmail {
    final email = _profile['email'] ??
        (_profile['user'] is Map ? _profile['user']['email'] : null);
    if (email is String && email.isNotEmpty) return email;
    if (_cachedEmail != null && _cachedEmail!.isNotEmpty) return _cachedEmail!;
    return 'student@saampark.edu';
  }

  String get _studentPhone {
    final phone = _profile['whatsappNumber'] ??
        _profile['phone'] ??
        (_profile['user'] is Map ? _profile['user']['phone'] : null);
    return (phone is String && phone.isNotEmpty) ? phone : 'Not set';
  }

  double get _walletBalance {
    final raw = _wallet['balance'] ?? _wallet['availableBalance'];
    if (raw is num) return raw.toDouble();
    if (raw is String) return double.tryParse(raw) ?? 0;
    return 0;
  }

  int get _unreadCount {
    if (_notifications.isEmpty) return 0;
    return _notifications
        .where((n) => n['isRead'] != true && n['readAt'] == null)
        .length;
  }

  double _parseDouble(dynamic raw, [double fallback = 0.0]) {
    if (raw is num) return raw.toDouble();
    if (raw is String) return double.tryParse(raw.trim()) ?? fallback;
    return fallback;
  }

  String _extractCategoryName(dynamic rawCat, [String fallback = 'Structured Course']) {
    if (rawCat is Map && rawCat['name'] != null) {
      return rawCat['name'].toString();
    }
    if (rawCat is String && rawCat.trim().isNotEmpty) return rawCat.trim();
    return fallback;
  }

  List<_CourseCardData> get _displayCourses {
    if (_enrollments.isNotEmpty) {
      return _enrollments.map((enr) {
        final course = enr['course'] is Map
            ? Map<String, dynamic>.from(enr['course'] as Map)
            : enr;
        final title = (enr['courseTitle'] ?? course['title'] ?? 'Enrolled Course').toString();
        final code = (enr['courseCode'] ?? course['code'] ?? '').toString();
        final status = (enr['status'] ?? 'ACTIVE').toString();
        final subtitle = code.isNotEmpty ? '$code  ·  $status' : status;
        final progressVal = _parseDouble(enr['progressPercent'] ?? enr['progress'], 0.0);
        final progress = progressVal > 1 ? progressVal / 100.0 : progressVal;
        final price = _parseDouble(
          enr['purchasedPriceSnapshot'] ?? course['basePrice'] ?? course['price'],
          0.0,
        );
        return _CourseCardData(
          id: (enr['courseId'] ?? course['id'] ?? '').toString(),
          title: title,
          subtitle: subtitle,
          progress: progress.clamp(0.0, 1.0),
          lessons: (enr['planTypeSnapshot'] ?? 'Enrolled').toString(),
          duration: status,
          icon: _pickCourseIcon(title),
          accentColor: _pickCourseColor(title),
          enrolled: true,
          price: price,
        );
      }).toList();
    }

    if (_courses.isNotEmpty) {
      return _courses.map((c) {
        final title = (c['title'] ?? 'Saampark Course').toString();
        final price = _parseDouble(c['basePrice'] ?? c['price'] ?? c['fee'], 0.0);
        final catName = _extractCategoryName(
          c['category'],
          (c['level'] ?? 'Course').toString(),
        );
        final enrolledCount = c['enrollmentCount'] ?? 0;
        return _CourseCardData(
          id: (c['id'] ?? '').toString(),
          title: title,
          subtitle: catName,
          progress: 0.0,
          lessons: '$enrolledCount Enrolled',
          duration: (c['level'] ?? 'All Levels').toString(),
          icon: _pickCourseIcon(title),
          accentColor: _pickCourseColor(title),
          enrolled: false,
          price: price,
        );
      }).toList();
    }

    return const [
      _CourseCardData(
        id: 'python-101',
        title: 'Python Programming',
        subtitle: 'Beginner to Advanced',
        progress: 0.60,
        lessons: '12 Lessons',
        duration: '4h 30m',
        icon: Icons.code_rounded,
        accentColor: Color(0xFF2563EB),
        enrolled: true,
        price: 2999,
      ),
      _CourseCardData(
        id: 'web-101',
        title: 'Web Development',
        subtitle: 'HTML, CSS, JavaScript',
        progress: 0.30,
        lessons: '18 Lessons',
        duration: '6h 15m',
        icon: Icons.language_rounded,
        accentColor: Color(0xFF0EA5E9),
        enrolled: true,
        price: 3499,
      ),
      _CourseCardData(
        id: 'excel-101',
        title: 'Advanced Excel',
        subtitle: 'Data Analysis & Charts',
        progress: 0.0,
        lessons: '10 Lessons',
        duration: '3h 20m',
        icon: Icons.table_chart_rounded,
        accentColor: Color(0xFF16A34A),
        enrolled: false,
        price: 1999,
      ),
      _CourseCardData(
        id: 'ds-101',
        title: 'Data Science',
        subtitle: 'With Python',
        progress: 0.0,
        lessons: '16 Lessons',
        duration: '8h 00m',
        icon: Icons.bar_chart_rounded,
        accentColor: Color(0xFF3B82F6),
        enrolled: false,
        price: 4999,
      ),
    ];
  }

  IconData _pickCourseIcon(String title) {
    final t = title.toLowerCase();
    if (t.contains('web') || t.contains('html')) return Icons.language_rounded;
    if (t.contains('excel') || t.contains('sheet')) {
      return Icons.table_chart_rounded;
    }
    if (t.contains('data') || t.contains('ai')) return Icons.bar_chart_rounded;
    return Icons.code_rounded;
  }

  Color _pickCourseColor(String title) {
    final t = title.toLowerCase();
    if (t.contains('excel')) return const Color(0xFF16A34A);
    if (t.contains('web')) return const Color(0xFF0EA5E9);
    if (t.contains('data')) return const Color(0xFF7C3AED);
    return const Color(0xFF2563EB);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PopScope(
      canPop: _currentTab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _currentTab != 0) {
          setState(() => _currentTab = 0);
        }
      },
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: AppColors.scaffold(context),
        drawer: AppDrawer(
          currentRoute: AppRouter.dashboard,
          onThemeModeChanged: widget.onThemeModeChanged,
          studentName: _studentName,
          studentId: _studentId,
          walletBalance: _walletBalance,
        ),
        body: RefreshIndicator(
          color: AppColors.navyPrimary,
          onRefresh: _loadData,
          child: IndexedStack(
            index: _currentTab,
            children: [
              _buildHomeTab(context),
              _buildLearningTab(context),
              _buildScheduleTab(context),
              _buildNotificationsTab(context),
              _buildProfileTab(context),
            ],
          ),
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.navBarBg : AppColors.lightNavBarBg,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.06),
                blurRadius: 14,
                offset: const Offset(0, -3),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: BottomNavigationBar(
              currentIndex: _currentTab,
              onTap: (i) => setState(() => _currentTab = i),
              type: BottomNavigationBarType.fixed,
              backgroundColor: Colors.transparent,
              elevation: 0,
              selectedItemColor:
                  isDark ? AppColors.royalBlue : AppColors.navyPrimary,
              unselectedItemColor: AppColors.subText(context),
              selectedFontSize: 11.5,
              unselectedFontSize: 11,
              selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700),
              items: [
                BottomNavigationBarItem(
                  icon: const Icon(Icons.home_outlined),
                  activeIcon: const Icon(Icons.home_rounded),
                  label: context.t('Home'),
                ),
                BottomNavigationBarItem(
                  icon: const Icon(Icons.menu_book_outlined),
                  activeIcon: const Icon(Icons.menu_book_rounded),
                  label: context.t('Learning'),
                ),
                BottomNavigationBarItem(
                  icon: const Icon(Icons.calendar_month_outlined),
                  activeIcon: const Icon(Icons.calendar_month_rounded),
                  label: context.t('Schedule'),
                ),
                BottomNavigationBarItem(
                  icon: _BadgeIcon(
                    icon: Icons.notifications_outlined,
                    count: _unreadCount,
                  ),
                  activeIcon: _BadgeIcon(
                    icon: Icons.notifications_rounded,
                    count: _unreadCount,
                  ),
                  label: context.t('Updates'),
                ),
                BottomNavigationBarItem(
                  icon: const Icon(Icons.person_outline_rounded),
                  activeIcon: const Icon(Icons.person_rounded),
                  label: context.t('Profile'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _cleanNotificationText(String raw) {
    return raw
        .replaceAll(RegExp(r'[*_]+'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  Widget _buildHomeBatchSlideCard(
    BuildContext context,
    Map<String, dynamic> course,
  ) {
    final title = (course['title'] ?? 'Saampark Batch').toString();
    final language = (course['language'] ?? 'English').toString();
    final level = (course['level'] ?? 'ALL LEVELS').toString();
    final thumbUrl = PublicStoreApi.resolveImageUrl(course['thumbnailUrl']);
    final basePrice = double.tryParse((course['basePrice'] ?? '0').toString()) ?? 0;
    final plans = course['paymentPlansSummary'] is Map
        ? Map<String, dynamic>.from(course['paymentPlansSummary'] as Map)
        : const <String, dynamic>{};
    final hasEmi = plans['hasInstallmentPlan'] == true;
    final startingAmt =
        double.tryParse((plans['startingFromAmount'] ?? '0').toString()) ?? 0;
    final teachers = course['teachers'] is List
        ? (course['teachers'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : <Map<String, dynamic>>[];
    final teacherName = teachers.isNotEmpty
        ? (teachers.first['fullName'] ?? '').toString()
        : 'Saampark Faculty';

    return Container(
      decoration: BoxDecoration(
        color: AppColors.card(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardOutline(context)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              SizedBox(
                height: 118,
                width: double.infinity,
                child: thumbUrl != null
                    ? Image.network(
                        thumbUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          decoration: const BoxDecoration(
                            gradient: AppColors.primaryGradient,
                          ),
                          padding: const EdgeInsets.all(12),
                          alignment: Alignment.bottomLeft,
                          child: Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      )
                    : Container(
                        decoration: const BoxDecoration(
                          gradient: AppColors.primaryGradient,
                        ),
                        padding: const EdgeInsets.all(12),
                        alignment: Alignment.bottomLeft,
                        child: Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                          ),
                        ),
                      ),
              ),
              if (hasEmi)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.emeraldAccent,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: const Text(
                      'EMI AVAILABLE',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.chipBg(context),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '$language · $level',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.chipText(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.titleText(context),
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'By $teacherName',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppColors.subText(context),
                    ),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Text(
                        startingAmt > 0 && hasEmi
                            ? '₹${startingAmt.toStringAsFixed(0)}/inst'
                            : '₹${basePrice.toStringAsFixed(0)}',
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w900,
                          color: AppColors.titleText(context),
                        ),
                      ),
                      const SizedBox(width: 6),
                      if (hasEmi && basePrice > startingAmt)
                        Text(
                          'Full ₹${basePrice.toStringAsFixed(0)}',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.subText(context),
                          ),
                        ),
                      const Spacer(),
                      const Text(
                        'incl. 18% GST',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: AppColors.emeraldAccent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.of(context).pushNamed(
                              AppRouter.checkout,
                              arguments: {'quickBuyCourse': course},
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.royalBlue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text(
                            'Buy now',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            Navigator.of(context).pushNamed(
                              AppRouter.storeCourseDetail,
                              arguments: course,
                            );
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.royalBlue,
                            side: const BorderSide(color: AppColors.royalBlue),
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text(
                            'View details',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHomeTab(BuildContext context) {
    final courses = _displayCourses;

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: Container(
            padding: const EdgeInsets.fromLTRB(6, 44, 6, 14),
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.surface
                  : Colors.white,
              border: Border(
                bottom: BorderSide(color: AppColors.cardOutline(context)),
              ),
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                  visualDensity: VisualDensity.compact,
                  style: IconButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    minimumSize: const Size(36, 36),
                    padding: EdgeInsets.zero,
                  ),
                  icon: Icon(
                    Icons.menu_rounded,
                    color: AppColors.titleText(context),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: GestureDetector(
                    onTap: () =>
                        Navigator.of(context).pushNamed(AppRouter.publicStore),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                _selectedHomeGoalId.isEmpty
                                    ? 'All Goals'
                                    : (SaamparkSubjectCatalog.byId(
                                                _selectedHomeGoalId)
                                            ?.shortLabel ??
                                        'All Goals'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: AppColors.titleText(context),
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            const SizedBox(width: 2),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 18,
                              color: AppColors.royalBlue,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                // Blinking Reminder Button for Live Classes & Important Alerts
                GestureDetector(
                  onTap: () =>
                      Navigator.of(context).pushNamed(AppRouter.liveClasses),
                  child: AnimatedBuilder(
                    animation: _reminderBlinkCtrl,
                    builder: (context, _) {
                      final pulse = _reminderBlinkCtrl.value;
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Color.lerp(
                            const Color(0xFF1E3A8A),
                            const Color(0xFF2563EB),
                            pulse,
                          ),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: Color.lerp(
                              const Color(0xFFF59E0B).withValues(alpha: 0.45),
                              const Color(0xFFFBBF24),
                              pulse,
                            )!,
                            width: 1.4,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.notifications_active_rounded,
                              color: Colors.white.withValues(
                                alpha: 0.65 + (0.35 * pulse),
                              ),
                              size: 15,
                            ),
                            const SizedBox(width: 3),
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: const Color(0xFFFBBF24).withValues(
                                  alpha: 0.35 + (0.65 * pulse),
                                ),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 4),
                // REFER & WIN Pill
                GestureDetector(
                  onTap: () =>
                      Navigator.of(context).pushNamed(AppRouter.referrals),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFF59E0B), Color(0xFFEA580C)],
                      ),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Text(
                      'REFER & EARN',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: _cycleLanguage,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.chipBg(context),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      _langBadge(),
                      style: TextStyle(
                        color: AppColors.chipText(context),
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                IconButton(
                  onPressed: () => setState(() => _currentTab = 3),
                  visualDensity: VisualDensity.compact,
                  style: IconButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    minimumSize: const Size(36, 36),
                    padding: EdgeInsets.zero,
                  ),
                  icon: _BadgeIcon(
                    icon: Icons.notifications_outlined,
                    count: _unreadCount,
                    color: AppColors.titleText(context),
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: AppColors.welcomeBannerGradient,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.navyPrimary.withValues(alpha: 0.25),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${context.t('Welcome back,')}\n$_firstName 👋',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            context.t('Keep learning, keep growing!'),
                            style: TextStyle(
                              color: Color(0xFFDCE7FF),
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Icon(
                        Icons.school_rounded,
                        color: Colors.white,
                        size: 42,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SaamparkSearchBar(
                hintText: context.t('Search courses, live classes, notes...'),
                onChanged: (q) =>
                    setState(() => _searchQuery = q.trim().toLowerCase()),
                onFilterChanged: (f) => setState(() => _searchFilter = f),
              ),
              if (_searchQuery.isNotEmpty) ...[
                const SizedBox(height: 14),
                _buildSearchResultsSection(context, courses),
              ],
                            const SizedBox(height: 14),
              GestureDetector(
                onTap: () => Navigator.of(context).pushNamed(AppRouter.publicStore),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF0F2B5C), Color(0xFF2864D7)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.storefront_rounded,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Explore Course Store & Batches',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Subject-wise syllabus, live EMI plans & educators',
                              style: TextStyle(
                                color: Color(0xFFDCE7FF),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: SaamparkSubjectCatalog.goals.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (ctx, i) {
                    final g = SaamparkSubjectCatalog.goals[i];
                    return GestureDetector(
                      onTap: () {
                        setState(() => _selectedHomeGoalId = g.id);
                        Navigator.of(context).pushNamed(AppRouter.publicStore);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.card(context),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppColors.cardOutline(context),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(g.icon, size: 15, color: g.accentColor),
                            const SizedBox(width: 6),
                            Text(
                              g.shortLabel,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.titleText(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (_publicBatches.isNotEmpty) ...[
                const SizedBox(height: 18),
                Row(
                  children: [
                    Text(
                      'Popular batches',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.titleText(context),
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => Navigator.of(context)
                          .pushNamed(AppRouter.publicStore),
                      child: const Text(
                        'View Store ->',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.royalBlue,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 332,
                  child: PageView.builder(
                    controller: _homeBatchCtrl,
                    itemCount: _publicBatches.length,
                    onPageChanged: (i) => setState(() => _homeBatchIndex = i),
                    itemBuilder: (ctx, i) => Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: _buildHomeBatchSlideCard(
                        context,
                        _publicBatches[i],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    _publicBatches.length.clamp(1, 6),
                    (i) => AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: _homeBatchIndex == i ? 16 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: _homeBatchIndex == i
                            ? AppColors.royalBlue
                            : AppColors.subText(context).withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Text(
                context.t('Quick Access'),
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.titleText(context),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _QuickAccessTile(
                    icon: Icons.menu_book_rounded,
                    label: context.t('My\nCourses'),
                    bgColor: AppColors.tileBlueBg,
                    iconColor: AppColors.royalBlue,
                    onTap: () => setState(() => _currentTab = 1),
                  ),
                  const SizedBox(width: 10),
                  _QuickAccessTile(
                    icon: Icons.download_for_offline_rounded,
                    label: context.t('Materials\n& Notes'),
                    bgColor: AppColors.tileGreenBg,
                    iconColor: AppColors.walletPillBg,
                    onTap: () =>
                        Navigator.of(context).pushNamed(AppRouter.materials),
                  ),
                  const SizedBox(width: 10),
                  _QuickAccessTile(
                    icon: Icons.account_balance_wallet_rounded,
                    label: context.t('Fees &\nWallet'),
                    bgColor: AppColors.tileOrangeBg,
                    iconColor: AppColors.orange,
                    onTap: () =>
                        Navigator.of(context).pushNamed(AppRouter.wallet),
                  ),
                  const SizedBox(width: 10),
                  _QuickAccessTile(
                    icon: Icons.bar_chart_rounded,
                    label: context.t('My\nProgress'),
                    bgColor: AppColors.tilePurpleBg,
                    iconColor: AppColors.referralPillBg,
                    onTap: () =>
                        Navigator.of(context).pushNamed(AppRouter.performance),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Text(
                    context.t('My Courses'),
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.titleText(context),
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => setState(() => _currentTab = 1),
                    child: Row(
                      children: [
                        Text(
                          context.t('View All'),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.royalBlue,
                          ),
                        ),
                        SizedBox(width: 3),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 15,
                          color: AppColors.royalBlue,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Center(child: CircularProgressIndicator()),
                )
              else
                SizedBox(
                  height: 176,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: courses.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (ctx, i) {
                      final c = courses[i];
                      return SizedBox(
                        width: 300,
                        child: _CourseProgressCard(
                          course: c,
                          showMetaRow: true,
                          onAction: () => Navigator.of(context).pushNamed(
                            c.enrolled
                                ? AppRouter.courseDetails
                                : AppRouter.checkout,
                            arguments: c.id,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.card(context),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.cardOutline(context)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.tileGreenBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.payments_rounded,
                        color: AppColors.walletPillBg,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${context.t('Wallet Balance')}: ₹${_walletBalance.toStringAsFixed(0)}',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.titleText(context),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [Color(0xFF10B981), Color(0xFF059669)],
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: const Color(0xFF6EE7B7),
                                    width: 0.8,
                                  ),
                                ),
                                child: const Text(
                                  'Redeem UPI',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  context.t('Pay fees & EMIs'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.subText(context),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context)
                          .pushNamed(AppRouter.paymentHistory),
                      child: Text(
                        context.t('History'),
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchResultsSection(
    BuildContext context,
    List<_CourseCardData> courses,
  ) {
    final matchedCourses = (_searchFilter == 'All' || _searchFilter == 'Courses')
        ? courses
            .where((c) =>
                c.title.toLowerCase().contains(_searchQuery) ||
                c.subtitle.toLowerCase().contains(_searchQuery))
            .toList()
        : <_CourseCardData>[];

    final matchedClasses =
        (_searchFilter == 'All' || _searchFilter == 'Live Classes')
            ? _liveClasses
                .where((c) => (c['title'] ?? '')
                    .toString()
                    .toLowerCase()
                    .contains(_searchQuery))
                .toList()
            : <Map<String, dynamic>>[];

    final hasResults = matchedCourses.isNotEmpty || matchedClasses.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardOutline(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Search Results ($_searchFilter)',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.titleText(context),
                ),
              ),
              const Spacer(),
              Text(
                '${matchedCourses.length + matchedClasses.length} found',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.subText(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (!hasResults)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'No matching items found for "$_searchQuery".',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.subText(context),
                ),
              ),
            )
          else ...[
            ...matchedCourses.take(3).map(
                  (c) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: c.accentColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(c.icon, size: 18, color: c.accentColor),
                    ),
                    title: Text(
                      c.title,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.titleText(context),
                      ),
                    ),
                    subtitle: Text(
                      c.subtitle,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.subText(context),
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                    onTap: () => Navigator.of(context).pushNamed(
                      c.enrolled ? AppRouter.courseDetails : AppRouter.checkout,
                      arguments: c.id,
                    ),
                  ),
                ),
            ...matchedClasses.take(3).map(
                  (cls) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.softBlueBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.ondemand_video_rounded,
                        size: 18,
                        color: AppColors.royalBlue,
                      ),
                    ),
                    title: Text(
                      (cls['title'] ?? 'Live Class').toString(),
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.titleText(context),
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                    onTap: () => Navigator.of(context)
                        .pushNamed(AppRouter.liveClasses),
                  ),
                ),
          ],
        ],
      ),
    );
  }

  Widget _buildLearningTab(BuildContext context) {
    final allCourses = _displayCourses;
    final filtered = allCourses.where((c) {
      if (_courseFilter == 'Ongoing') {
        return c.progress > 0 && c.progress < 1.0;
      }
      if (_courseFilter == 'Completed') return c.progress >= 1.0;
      return true;
    }).toList();

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: _NavyTopBar(
            title: context.t('My Courses'),
            leadingIcon: Icons.menu_rounded,
            onLeadingTap: () => _scaffoldKey.currentState?.openDrawer(),
            trailingIcon: Icons.search_rounded,
            onTrailingTap: () =>
                Navigator.of(context).pushNamed(AppRouter.courses),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: ['All', 'Ongoing', 'Completed'].map((tab) {
                    final active = _courseFilter == tab;
                    return Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: GestureDetector(
                        onTap: () => setState(() => _courseFilter = tab),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.navyPrimary
                                : AppColors.card(context),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: active
                                  ? AppColors.navyPrimary
                                  : AppColors.cardOutline(context),
                            ),
                          ),
                          child: Text(
                            context.t(tab),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: active
                                  ? Colors.white
                                  : AppColors.subText(context),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 16),
              if (filtered.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.card(context),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    'No courses found in "$_courseFilter".',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.subText(context)),
                  ),
                )
              else
                ...filtered.map(
                  (c) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _CourseProgressCard(
                      course: c,
                      showMetaRow: false,
                      onAction: () => Navigator.of(context).pushNamed(
                        c.enrolled
                            ? AppRouter.courseDetails
                            : AppRouter.checkout,
                        arguments: c.id,
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 20),
              Text(
                context.t('Study Resources'),
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.titleText(context),
                ),
              ),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.18,
                children: [
                  _ResourceGradientCard(
                    title: context.t('Study Materials'),
                    subtitle: context.t('Notes, PDFs &\nLearning Files'),
                    icon: Icons.folder_open_rounded,
                    gradient: AppColors.resourcePurpleGradient,
                    onTap: () =>
                        Navigator.of(context).pushNamed(AppRouter.materials),
                  ),
                  _ResourceGradientCard(
                    title: context.t('Assignments'),
                    subtitle: context.t('Tasks and\nSubmissions'),
                    icon: Icons.assignment_turned_in_rounded,
                    gradient: AppColors.resourceBlueGradient,
                    onTap: () =>
                        Navigator.of(context).pushNamed(AppRouter.assignments),
                  ),
                  _ResourceGradientCard(
                    title: context.t('Test Series'),
                    subtitle: context.t('Exams and Practice'),
                    icon: Icons.fact_check_rounded,
                    gradient: AppColors.resourceGreenGradient,
                    onTap: () =>
                        Navigator.of(context).pushNamed(AppRouter.exams),
                  ),
                  _ResourceGradientCard(
                    title: context.t('Certificates'),
                    subtitle: context.t('Your Achievements'),
                    icon: Icons.workspace_premium_rounded,
                    gradient: AppColors.resourceOrangeGradient,
                    onTap: () =>
                        Navigator.of(context).pushNamed(AppRouter.certificates),
                  ),
                ],
              ),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _buildScheduleTab(BuildContext context) {
    final sessions = _liveClasses.isNotEmpty
        ? _liveClasses
        : [
            {
              'day': '24',
              'month': 'Nov',
              'title': 'Python Programming',
              'time': '7:00 PM - 8:00 PM',
              'status': 'LIVE_SOON',
            },
            {
              'day': '26',
              'month': 'Nov',
              'title': 'Data Analysis with Excel',
              'time': '6:30 PM - 7:30 PM',
              'status': 'SCHEDULED',
            },
          ];

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: _NavyTopBar(
            title: context.t('Class Schedule'),
            leadingIcon: Icons.menu_rounded,
            onLeadingTap: () => _scaffoldKey.currentState?.openDrawer(),
            trailingIcon: Icons.calendar_today_rounded,
            onTrailingTap: () =>
                Navigator.of(context).pushNamed(AppRouter.calendar),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              Row(
                children: [
                  Text(
                    context.t('Upcoming Classes'),
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.titleText(context),
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () =>
                        Navigator.of(context).pushNamed(AppRouter.liveClasses),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          context.t('View All'),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.royalBlue,
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 15,
                          color: AppColors.royalBlue,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ...sessions.map((item) {
                final title = (item['title'] ?? 'Live Class').toString();
                final time =
                    (item['time'] ?? item['scheduledAt'] ?? '7:00 PM - 8:00 PM')
                        .toString();
                final status = (item['status'] ?? 'SCHEDULED').toString();
                final isLiveSoon =
                    status.toUpperCase().contains('LIVE') || status == 'ACTIVE';

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.card(context),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.cardOutline(context)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 52,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.softBlueBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            Text(
                              (item['day'] ?? '24').toString(),
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: AppColors.navyPrimary,
                              ),
                            ),
                            Text(
                              (item['month'] ?? 'Nov').toString(),
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.royalBlue,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.titleText(context),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              time,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.subText(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => Navigator.of(context)
                            .pushNamed(AppRouter.liveClasses),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: isLiveSoon
                                ? AppColors.liveSoonBlue
                                : AppColors.scheduledBg,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            isLiveSoon ? context.t('Live Soon') : context.t('Scheduled'),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: isLiveSoon
                                  ? Colors.white
                                  : AppColors.scheduledText,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _ActionSummaryCard(
                      icon: Icons.qr_code_scanner_rounded,
                      title: context.t('Mark Attendance'),
                      subtitle: context.t('Enter teacher code'),
                      color: AppColors.walletPillBg,
                      onTap: () =>
                          Navigator.of(context).pushNamed(AppRouter.attendance),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ActionSummaryCard(
                      icon: Icons.play_circle_fill_rounded,
                      title: context.t('Recorded Videos'),
                      subtitle: context.t('Watch missed classes'),
                      color: AppColors.referralPillBg,
                      onTap: () => Navigator.of(context)
                          .pushNamed(AppRouter.recordedClasses),
                    ),
                  ),
                ],
              ),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _buildNotificationsTab(BuildContext context) {
    final items = _notifications.isNotEmpty
        ? _notifications
        : [
            {
              'title': 'New assignment uploaded',
              'body': 'Mathematics - Chapter 5',
              'timeAgo': '2h ago',
              'type': 'ASSIGNMENT',
            },
            {
              'title': 'Live class reminder',
              'body': 'Python Programming',
              'timeAgo': '3h ago',
              'type': 'LIVE_CLASS',
            },
            {
              'title': 'Certificate available',
              'body': 'Complete the course to get certificate',
              'timeAgo': '1 day ago',
              'type': 'CERTIFICATE',
            },
          ];

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: _NavyTopBar(
            title: context.t('Notifications'),
            leadingIcon: Icons.menu_rounded,
            onLeadingTap: () => _scaffoldKey.currentState?.openDrawer(),
            trailingIcon: Icons.refresh_rounded,
            onTrailingTap: _loadData,
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.card(context),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.cardOutline(context)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: const BoxDecoration(
                        color: AppColors.softBlueBg,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.notifications_active_rounded,
                        color: AppColors.royalBlue,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.t('Notifications'),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.titleText(context),
                            ),
                          ),
                          Text(
                            context.t('Your latest updates'),
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppColors.subText(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        await StudentPortalApi.markAllNotificationsRead();
                        _loadData();
                      },
                      child: Text(context.t('Mark Read')),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text(
                context.t('Recent Notifications'),
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.subText(context),
                ),
              ),
              const SizedBox(height: 10),
              ...items.map((n) {
                final title = (n['title'] ?? 'Update').toString();
                final body = _cleanNotificationText(
                    (n['body'] ?? n['message'] ?? '').toString());
                final time = (n['timeAgo'] ?? 'Recent').toString();
                final type = (n['type'] ?? '').toString().toUpperCase();
                final isDarkMode = Theme.of(context).brightness == Brightness.dark;
                final color = type.contains('CERT')
                    ? const Color(0xFF10B981)
                    : (isDarkMode ? const Color(0xFF60A5FA) : AppColors.royalBlue);

                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.card(context),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.cardOutline(context)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          type.contains('CERT')
                              ? Icons.workspace_premium_rounded
                              : Icons.notifications_rounded,
                          size: 20,
                          color: color,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    title,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.titleText(context),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  time,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.subText(context),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              body,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppColors.subText(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 22),
              Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: const BoxDecoration(
                      color: AppColors.softBlueBg,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.notifications_none_rounded,
                      size: 32,
                      color: AppColors.navyPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    context.t("You're all caught up!"),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.titleText(context),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    context.t('No new notifications at the moment.'),
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.subText(context),
                    ),
                  ),
                ],
              ),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileTab(BuildContext context) {
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 48, 16, 26),
            decoration: const BoxDecoration(
              gradient: AppColors.headerGradient,
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(28),
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                      icon: const Icon(Icons.menu_rounded, color: Colors.white),
                    ),
                    Expanded(
                      child: Text(
                        context.t('My Profile'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () =>
                          Navigator.of(context).pushNamed(AppRouter.settings),
                      icon: const Icon(
                        Icons.settings_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const SizedBox(width: 8),
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2.5),
                      ),
                      child: const Icon(
                        Icons.person_rounded,
                        size: 40,
                        color: AppColors.navyPrimary,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _studentName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'ID: $_studentId  ·  Student',
                            style: const TextStyle(
                              color: Color(0xFFCBD5E1),
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.verifiedGreen,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.verified_rounded,
                                  size: 13,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  context.t('Verified'),
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 28),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              Text(
                context.t('Quick Access'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.titleText(context),
                ),
              ),
              const SizedBox(height: 12),
              _ProfileTile(
                icon: Icons.person_rounded,
                title: context.t('Personal Information'),
                subtitle: '$_studentName  ·  ID: $_studentId',
                onTap: () =>
                    Navigator.of(context).pushNamed(AppRouter.profile),
              ),
              _ProfileTile(
                icon: Icons.mail_rounded,
                title: context.t('Contact Information'),
                subtitle: '$_studentEmail  ·  $_studentPhone',
                onTap: () =>
                    Navigator.of(context).pushNamed(AppRouter.profile),
              ),
              _ProfileTile(
                icon: Icons.account_balance_wallet_rounded,
                title: context.t('Wallet & Redeem'),
                subtitle:
                    '${context.t('Available balance')}: ₹${_walletBalance.toStringAsFixed(0)}',
                onTap: () => Navigator.of(context).pushNamed(AppRouter.wallet),
              ),
              _ProfileTile(
                icon: Icons.receipt_long_rounded,
                title: context.t('Payment History & Receipts'),
                subtitle: context.t('View invoices, GST & installments'),
                onTap: () =>
                    Navigator.of(context).pushNamed(AppRouter.paymentHistory),
              ),
              _ProfileTile(
                icon: Icons.settings_rounded,
                title: context.t('App Settings'),
                subtitle: context.t('Language, Theme Mode & Privacy'),
                onTap: () =>
                    Navigator.of(context).pushNamed(AppRouter.settings),
              ),
            ]),
          ),
        ),
      ],
    );
  }
}

class _CourseCardData {
  const _CourseCardData({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.progress,
    required this.lessons,
    required this.duration,
    required this.icon,
    required this.accentColor,
    required this.enrolled,
    required this.price,
  });

  final String id;
  final String title;
  final String subtitle;
  final double progress;
  final String lessons;
  final String duration;
  final IconData icon;
  final Color accentColor;
  final bool enrolled;
  final double price;
}

class _NavyTopBar extends StatelessWidget {
  const _NavyTopBar({
    required this.title,
    required this.leadingIcon,
    required this.onLeadingTap,
    this.trailingIcon,
    this.onTrailingTap,
  });

  final String title;
  final IconData leadingIcon;
  final VoidCallback onLeadingTap;
  final IconData? trailingIcon;
  final VoidCallback? onTrailingTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 48, 12, 16),
      decoration: const BoxDecoration(gradient: AppColors.headerGradient),
      child: Row(
        children: [
          IconButton(
            onPressed: onLeadingTap,
            icon: Icon(leadingIcon, color: Colors.white),
          ),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (trailingIcon != null)
            IconButton(
              onPressed: onTrailingTap,
              icon: Icon(trailingIcon, color: Colors.white),
            ),
        ],
      ),
    );
  }
}

class _QuickAccessTile extends StatelessWidget {
  const _QuickAccessTile({
    required this.icon,
    required this.label,
    required this.bgColor,
    required this.iconColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color bgColor;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(
            color: AppColors.card(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.cardOutline(context)),
          ),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isDark ? iconColor.withValues(alpha: 0.18) : bgColor,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                  color: AppColors.titleText(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CourseProgressCard extends StatelessWidget {
  const _CourseProgressCard({
    required this.course,
    required this.showMetaRow,
    required this.onAction,
  });

  final _CourseCardData course;
  final bool showMetaRow;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final pct = (course.progress * 100).round();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardOutline(context)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: course.accentColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(course.icon, color: course.accentColor, size: 30),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  course.title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.titleText(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  course.subtitle,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.subText(context),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: course.progress,
                          minHeight: 6,
                          backgroundColor: isDark
                              ? AppColors.border
                              : const Color(0xFFE2E8F0),
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.royalBlue,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '$pct%',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.titleText(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (showMetaRow)
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${course.lessons}  ·  ${course.duration}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.subText(context),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: onAction,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              course.enrolled
                                  ? context.t('Continue')
                                  : '${context.t('Enroll')} ₹${course.price.toStringAsFixed(0)}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.royalBlue,
                              ),
                            ),
                            if (course.enrolled) ...[
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.arrow_forward_rounded,
                                size: 15,
                                color: AppColors.royalBlue,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  )
                else
                  Align(
                    alignment: Alignment.centerRight,
                    child: Material(
                      color: isDark
                          ? AppColors.royalBlue.withValues(alpha: 0.2)
                          : AppColors.softBlueBg,
                      borderRadius: BorderRadius.circular(20),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: onAction,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 7,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                course.enrolled
                                    ? (pct > 0
                                        ? context.t('Continue Learning')
                                        : context.t('Start Course'))
                                    : '${context.t('Enroll')} · ₹${course.price.toStringAsFixed(0)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: isDark
                                      ? Colors.white
                                      : AppColors.navyPrimary,
                                ),
                              ),
                              if (course.enrolled) ...[
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 14,
                                  color: isDark
                                      ? Colors.white
                                      : AppColors.navyPrimary,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ResourceGradientCard extends StatelessWidget {
  const _ResourceGradientCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradient,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final LinearGradient gradient;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: Colors.white, size: 26),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFFEFF6FF),
                fontSize: 11.2,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionSummaryCard extends StatelessWidget {
  const _ActionSummaryCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.card(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.cardOutline(context)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(height: 10),
            Text(
              title,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppColors.titleText(context),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 11.5,
                color: AppColors.subText(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.card(context),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: AppColors.cardOutline(context)),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          onTap: onTap,
          leading: Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: AppColors.softBlueBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.navyPrimary, size: 20),
          ),
          title: Text(
            title,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: AppColors.titleText(context),
            ),
          ),
          subtitle: Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: AppColors.subText(context)),
          ),
          trailing: Icon(
            Icons.chevron_right_rounded,
            color: AppColors.subText(context),
          ),
        ),
      ),
    );
  }
}

class _BadgeIcon extends StatelessWidget {
  const _BadgeIcon({
    required this.icon,
    required this.count,
    this.color,
  });

  final IconData icon;
  final int count;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(icon, color: color),
        if (count > 0)
          Positioned(
            right: -4,
            top: -4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: const BoxDecoration(
                color: AppColors.badgeRed,
                shape: BoxShape.circle,
              ),
              child: Text(
                count > 9 ? '9+' : '$count',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
