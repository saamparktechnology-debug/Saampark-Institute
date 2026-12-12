import 'package:material_ui/material_ui.dart';

import '../../../app/app_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localization.dart';
import '../../../core/services/student_portal_api.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key, this.onThemeModeChanged});

  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _searchCtrl = TextEditingController();

  bool _loading = true;
  String? _error;
  String _selectedCategory = 'ALL';
  String _query = '';

  List<Map<String, dynamic>> _courses = const [];
  List<Map<String, dynamic>> _enrollments = const [];
  List<Map<String, dynamic>> _categories = const [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        StudentPortalApi.fetchRouteData('/courses').catchError((_) => const <Map<String, dynamic>>[]),
        StudentPortalApi.fetchRouteData('/enrollments').catchError((_) => const <Map<String, dynamic>>[]),
        StudentPortalApi.listCourseCategories().catchError((_) => const <Map<String, dynamic>>[]),
      ]);
      if (!mounted) return;
      setState(() {
        _courses = results[0];
        _enrollments = results[1];
        _categories = results[2];
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = StudentPortalApi.errorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Set<String> get _enrolledCourseIds {
    final ids = <String>{};
    for (final e in _enrollments) {
      final cid = (e['courseId'] ?? (e['course'] is Map ? e['course']['id'] : '')).toString();
      if (cid.isNotEmpty) ids.add(cid);
    }
    return ids;
  }

  double _extractLowestPrice(Map<String, dynamic> course) {
    final plans = course['paymentPlanTemplates'];
    if (plans is List && plans.isNotEmpty) {
      double? minP;
      for (final p in plans) {
        if (p is Map) {
          final raw = p['totalPriceInr'] ?? p['priceInr'] ?? p['totalAmount'];
          final val = raw is num ? raw.toDouble() : double.tryParse('$raw');
          if (val != null && (minP == null || val < minP)) minP = val;
        }
      }
      if (minP != null) return minP;
    }
    final raw = course['basePrice'] ?? course['price'] ?? course['fee'] ?? 0;
    return raw is num ? raw.toDouble() : (double.tryParse('$raw') ?? 0);
  }

  bool _hasEmiPlan(Map<String, dynamic> course) {
    final plans = course['paymentPlanTemplates'];
    if (plans is List) {
      for (final p in plans) {
        if (p is Map) {
          final type = (p['planType'] ?? '').toString().toUpperCase();
          final count = p['installmentCount'];
          if (type.contains('INSTALLMENT') || (count is num && count > 1)) {
            return true;
          }
        }
      }
    }
    return false;
  }

  List<Map<String, dynamic>> get _filteredStoreCourses {
    return _courses.where((c) {
      final title = (c['title'] ?? '').toString().toLowerCase();
      final code = (c['code'] ?? '').toString().toLowerCase();
      final catMap = c['category'] is Map ? c['category'] as Map : null;
      final catName = (catMap?['name'] ?? c['categoryName'] ?? '').toString();
      final matchesQuery = _query.isEmpty ||
          title.contains(_query) ||
          code.contains(_query) ||
          catName.toLowerCase().contains(_query);
      final matchesCat =
          _selectedCategory == 'ALL' || catName == _selectedCategory;
      return matchesQuery && matchesCat;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final enrolledIds = _enrolledCourseIds;
    final storeList = _filteredStoreCourses;

    return Scaffold(
      backgroundColor: AppColors.scaffold(context),
      appBar: AppBar(
        title: Text(context.t('Courses & Store')),
        backgroundColor: AppColors.navyPrimary,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: [
            Tab(text: '${context.t('Explore Store')} (${_courses.length})'),
            Tab(text: '${context.t('My Enrolled')} (${_enrollments.length})'),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: _loadData,
                          child: Text(context.t('Retry')),
                        ),
                      ],
                    ),
                  ),
                )
              : TabBarView(
                  controller: _tabController,
                  children: [
                    // TAB 1: E-COMMERCE COURSE STORE
                    RefreshIndicator(
                      onRefresh: _loadData,
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          TextField(
                            controller: _searchCtrl,
                            onChanged: (v) =>
                                setState(() => _query = v.trim().toLowerCase()),
                            decoration: InputDecoration(
                              hintText: context.t('Search courses, code or category...'),
                              prefixIcon: const Icon(Icons.search_rounded),
                              suffixIcon: _query.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.close_rounded),
                                      onPressed: () {
                                        _searchCtrl.clear();
                                        setState(() => _query = '');
                                      },
                                    )
                                  : null,
                              filled: true,
                              fillColor: AppColors.card(context),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(
                                  color: AppColors.cardOutline(context),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (_categories.isNotEmpty)
                            SizedBox(
                              height: 38,
                              child: ListView(
                                scrollDirection: Axis.horizontal,
                                children: [
                                  _catChip('ALL', context.t('All Categories')),
                                  ..._categories.map((cat) {
                                    final name = (cat['name'] ?? '').toString();
                                    return _catChip(name, name);
                                  }),
                                ],
                              ),
                            ),
                          const SizedBox(height: 14),
                          if (storeList.isEmpty)
                            Container(
                              padding: const EdgeInsets.all(28),
                              decoration: BoxDecoration(
                                color: AppColors.card(context),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Text(
                                'No published courses match your filter.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: AppColors.subText(context)),
                              ),
                            )
                          else
                            ...storeList.map((c) {
                              final id = (c['id'] ?? '').toString();
                              final title = (c['title'] ?? 'Course').toString();
                              final code = (c['code'] ?? '').toString();
                              final desc = (c['description'] ?? '').toString();
                              final catName = c['category'] is Map
                                  ? (c['category']['name'] ?? 'Course').toString()
                                  : 'Course';
                              final price = _extractLowestPrice(c);
                              final hasEmi = _hasEmiPlan(c);
                              final isEnrolled = enrolledIds.contains(id);
                              final students = c['enrollmentCount'] ?? 0;

                              return Container(
                                margin: const EdgeInsets.only(bottom: 14),
                                decoration: BoxDecoration(
                                  color: AppColors.card(context),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: AppColors.cardOutline(context),
                                  ),
                                ),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(18),
                                  onTap: () => Navigator.of(context).pushNamed(
                                    AppRouter.courseDetails,
                                    arguments: id,
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(16),
                                        decoration: const BoxDecoration(
                                          gradient: AppColors.headerGradient,
                                          borderRadius: BorderRadius.vertical(
                                            top: Radius.circular(17),
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 4,
                                              ),
                                              decoration: BoxDecoration(
                                                color: Colors.white.withValues(alpha: 0.18),
                                                borderRadius: BorderRadius.circular(20),
                                              ),
                                              child: Text(
                                                catName,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                            const Spacer(),
                                            if (hasEmi)
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 9,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: AppColors.walletPillBg,
                                                  borderRadius: BorderRadius.circular(20),
                                                ),
                                                child: const Text(
                                                  'EMI Available',
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 10.5,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.all(16),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              title,
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w800,
                                                color: AppColors.titleText(context),
                                              ),
                                            ),
                                            if (code.isNotEmpty) ...[
                                              const SizedBox(height: 2),
                                              Text(
                                                '$code  ·  $students enrolled',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: AppColors.subText(context),
                                                ),
                                              ),
                                            ],
                                            if (desc.isNotEmpty) ...[
                                              const SizedBox(height: 6),
                                              Text(
                                                desc,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 12.5,
                                                  color: AppColors.subText(context),
                                                ),
                                              ),
                                            ],
                                            const SizedBox(height: 12),
                                            Row(
                                              children: [
                                                Text(
                                                  price > 0
                                                      ? '₹${price.toStringAsFixed(0)}'
                                                      : context.t('View Plans'),
                                                  style: const TextStyle(
                                                    fontSize: 18,
                                                    fontWeight: FontWeight.w800,
                                                    color: AppColors.navyPrimary,
                                                  ),
                                                ),
                                                if (price > 0) ...[
                                                  const SizedBox(width: 6),
                                                  Text(
                                                    'incl. GST',
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      color: AppColors.subText(context),
                                                    ),
                                                  ),
                                                ],
                                                const Spacer(),
                                                ElevatedButton(
                                                  style: ElevatedButton.styleFrom(
                                                    backgroundColor: isEnrolled
                                                        ? AppColors.walletPillBg
                                                        : AppColors.navyPrimary,
                                                    foregroundColor: Colors.white,
                                                    shape: RoundedRectangleBorder(
                                                      borderRadius: BorderRadius.circular(12),
                                                    ),
                                                  ),
                                                  onPressed: () =>
                                                      Navigator.of(context).pushNamed(
                                                    AppRouter.courseDetails,
                                                    arguments: id,
                                                  ),
                                                  child: Text(
                                                    isEnrolled
                                                        ? context.t('Go to Classroom')
                                                        : context.t('View & Enroll'),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                        ],
                      ),
                    ),

                    // TAB 2: MY ENROLLED COURSES
                    RefreshIndicator(
                      onRefresh: _loadData,
                      child: _enrollments.isEmpty
                          ? ListView(
                              padding: const EdgeInsets.all(24),
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(28),
                                  decoration: BoxDecoration(
                                    color: AppColors.card(context),
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  child: Column(
                                    children: [
                                      const Icon(
                                        Icons.school_outlined,
                                        size: 46,
                                        color: AppColors.royalBlue,
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        'No enrolled courses yet',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.titleText(context),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'Browse the Explore Store tab to enroll in your first course.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: AppColors.subText(context),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: _enrollments.length,
                              itemBuilder: (ctx, i) {
                                final enr = _enrollments[i];
                                final course = enr['course'] is Map
                                    ? Map<String, dynamic>.from(enr['course'] as Map)
                                    : enr;
                                final cid = (enr['courseId'] ?? course['id'] ?? '').toString();
                                final title = (enr['courseTitle'] ?? course['title'] ?? 'Enrolled Course').toString();
                                final status = (enr['status'] ?? 'ACTIVE').toString();
                                final progRaw = enr['progressPercent'] ?? 0;
                                final prog = progRaw is num
                                    ? (progRaw > 1 ? progRaw / 100.0 : progRaw.toDouble())
                                    : (double.tryParse('$progRaw') ?? 0) / 100.0;

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: AppColors.card(context),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: AppColors.cardOutline(context),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              title,
                                              style: TextStyle(
                                                fontSize: 15.5,
                                                fontWeight: FontWeight.w800,
                                                color: AppColors.titleText(context),
                                              ),
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 9,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.softBlueBg,
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: Text(
                                              status,
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.navyPrimary,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      LinearProgressIndicator(
                                        value: prog.clamp(0.0, 1.0),
                                        minHeight: 7,
                                        borderRadius: BorderRadius.circular(8),
                                        color: AppColors.royalBlue,
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          Text(
                                            '${(prog.clamp(0.0, 1.0) * 100).round()}% completed',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: AppColors.subText(context),
                                            ),
                                          ),
                                          const Spacer(),
                                          TextButton.icon(
                                            onPressed: () =>
                                                Navigator.of(context).pushNamed(
                                              AppRouter.courseDetails,
                                              arguments: cid,
                                            ),
                                            icon: const Icon(Icons.play_arrow_rounded),
                                            label: Text(context.t('Open Classroom')),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
    );
  }

  Widget _catChip(String value, String label) {
    final active = _selectedCategory == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: active,
        selectedColor: AppColors.navyPrimary,
        labelStyle: TextStyle(
          color: active ? Colors.white : AppColors.titleText(context),
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
        onSelected: (_) => setState(() => _selectedCategory = value),
      ),
    );
  }
}
