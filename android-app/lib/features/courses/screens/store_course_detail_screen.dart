import 'package:material_ui/material_ui.dart';

import '../../../app/app_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/public_store_api.dart';

class StoreCourseDetailScreen extends StatefulWidget {
  const StoreCourseDetailScreen({
    super.key,
    this.slugOrId,
    this.initialCourse,
    this.onThemeModeChanged,
  });

  final String? slugOrId;
  final Map<String, dynamic>? initialCourse;
  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  State<StoreCourseDetailScreen> createState() =>
      _StoreCourseDetailScreenState();
}

class _StoreCourseDetailScreenState extends State<StoreCourseDetailScreen> {
  bool _loading = true;
  int _activeTab = 1; // 0: Overview, 1: Subjects, 2: Curriculum, 3: Fee Plans
  int _selectedPlanIndex = 0;
  Map<String, dynamic> _course = const {};
  Map<String, dynamic> _paymentData = const {};
  String? _resolvedSlug;

  @override
  void initState() {
    super.initState();
    if (widget.initialCourse != null) {
      _course = Map<String, dynamic>.from(widget.initialCourse!);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_resolvedSlug != null) return;
    final args = ModalRoute.of(context)?.settings.arguments;
    String? slug = widget.slugOrId;
    if (args is String && args.trim().isNotEmpty) {
      slug = args.trim();
    } else if (args is Map) {
      final map = Map<String, dynamic>.from(args);
      if (_course.isEmpty) _course = map;
      slug ??= (map['slug'] ?? map['id'] ?? map['code'])?.toString();
    }
    slug ??= (_course['slug'] ?? _course['id'] ?? _course['code'])?.toString();
    _resolvedSlug = slug ?? '';
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    if (_resolvedSlug == null || _resolvedSlug!.isEmpty) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        PublicStoreApi.fetchCourseDetail(_resolvedSlug!),
        PublicStoreApi.fetchCoursePaymentMethods(_resolvedSlug!),
      ]);
      if (!mounted) return;
      setState(() {
        if (results[0].isNotEmpty) _course = results[0];
        if (results[1].isNotEmpty) _paymentData = results[1];
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  double _toDouble(dynamic v) {
    if (v is num) return v.toDouble();
    return double.tryParse((v ?? '').toString()) ?? 0;
  }

  String _formatDuration(dynamic secsRaw) {
    final secs = (secsRaw is num)
        ? secsRaw.toInt()
        : int.tryParse((secsRaw ?? '0').toString()) ?? 0;
    if (secs <= 0) return 'Self-paced';
    final hrs = secs ~/ 3600;
    final mins = (secs % 3600) ~/ 60;
    if (hrs > 0) return '${hrs}h ${mins}m';
    return '${mins}m';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final title = (_course['title'] ?? 'Course Details').toString();
    final code = (_course['code'] ?? '').toString();
    final level = (_course['level'] ?? 'ALL LEVELS').toString();
    final language = (_course['language'] ?? 'English').toString();
    final shortDesc = (_course['shortDescription'] ?? '').toString();
    final fullDesc = (_course['description'] ?? shortDesc).toString();
    final categoryName = _course['category'] is Map
        ? (_course['category']['name'] ?? 'Course').toString()
        : 'Course';
    final thumbUrl = PublicStoreApi.resolveImageUrl(_course['thumbnailUrl']);
    final basePrice = _toDouble(_course['basePrice']);
    final stats = _course['stats'] is Map
        ? Map<String, dynamic>.from(_course['stats'] as Map)
        : const <String, dynamic>{};
    final tax = _course['taxBreakdown'] is Map
        ? Map<String, dynamic>.from(_course['taxBreakdown'] as Map)
        : (_paymentData['baseTaxBreakdown'] is Map
            ? Map<String, dynamic>.from(
                _paymentData['baseTaxBreakdown'] as Map)
            : const <String, dynamic>{});

    final plansSummary = _course['paymentPlansSummary'] is Map
        ? Map<String, dynamic>.from(_course['paymentPlansSummary'] as Map)
        : const <String, dynamic>{};
    final startingPrice = _toDouble(plansSummary['startingFromAmount']);

    return Scaffold(
      backgroundColor: AppColors.scaffold(context),
      appBar: AppBar(
        backgroundColor: AppColors.headerNavy,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          code.isNotEmpty ? 'Saampark · $code' : 'Saampark · Course Details',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16.5),
        ),
        actions: [
          IconButton(
            tooltip: 'Ask AI Doubt',
            onPressed: () =>
                Navigator.of(context).pushNamed(AppRouter.aiDoubts),
            icon: const Icon(Icons.auto_awesome_rounded),
          ),
          IconButton(
            tooltip: 'Talk to Counsellor',
            onPressed: () =>
                Navigator.of(context).pushNamed(AppRouter.support),
            icon: const Icon(Icons.support_agent_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadDetails,
        color: AppColors.navyPrimary,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 110),
          children: [
            // Cover Banner
            Stack(
              children: [
                Container(
                  height: 210,
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    gradient: AppColors.primaryGradient,
                  ),
                  child: thumbUrl != null
                      ? Image.network(
                          thumbUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _coverFallback(title),
                        )
                      : _coverFallback(title),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.15),
                          Colors.black.withValues(alpha: 0.72),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 14,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _pill(categoryName, AppColors.royalBlue),
                          _pill(language, const Color(0xFF16A34A)),
                          _pill(level, const Color(0xFF7C3AED)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Quick Stats Strip
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                decoration: BoxDecoration(
                  color: AppColors.card(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.cardOutline(context)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _statCol(
                      context,
                      Icons.menu_book_rounded,
                      '${stats['subjectCount'] ?? 1}',
                      'Subjects',
                    ),
                    _statCol(
                      context,
                      Icons.play_circle_outline_rounded,
                      '${stats['lessonCount'] ?? 0}',
                      'Lessons',
                    ),
                    _statCol(
                      context,
                      Icons.assignment_turned_in_outlined,
                      '${stats['examsCount'] ?? 0}',
                      'Tests',
                    ),
                    _statCol(
                      context,
                      Icons.groups_outlined,
                      '${stats['enrolledStudentsCount'] ?? 0}',
                      'Students',
                    ),
                  ],
                ),
              ),
            ),

            // Section Tab Selector
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _tabChip('Overview', 0),
                    const SizedBox(width: 8),
                    _tabChip('Subjects & Syllabus', 1),
                    const SizedBox(width: 8),
                    _tabChip('Curriculum', 2),
                    const SizedBox(width: 8),
                    _tabChip('Fee Plans & EMI', 3),
                  ],
                ),
              ),
            ),

            if (_loading && _course.length <= 4)
              const Padding(
                padding: EdgeInsets.all(36),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _buildActiveSection(context, fullDesc, tax, isDark),
              ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
        decoration: BoxDecoration(
          color: isDark ? AppColors.navBarBg : Colors.white,
          border: Border(
            top: BorderSide(color: AppColors.cardOutline(context)),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 14,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(
                    'Simple Checkout',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.titleText(context),
                    ),
                  ),
                  const Spacer(),
                  if (startingPrice > 0 && startingPrice < basePrice)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.emeraldAccent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        'RECOMMENDED · EASY EMI',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _miniPlanOption(
                      index: 0,
                      title: 'Full Payment',
                      price: basePrice > 0
                          ? '₹${basePrice.toStringAsFixed(0)}'
                          : 'Free',
                      sub: 'incl. 18% GST',
                    ),
                  ),
                  if (startingPrice > 0 && startingPrice < basePrice) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: _miniPlanOption(
                        index: 1,
                        title: 'Easy EMI',
                        price: '₹${startingPrice.toStringAsFixed(0)}/inst',
                        sub: 'Total ₹${basePrice.toStringAsFixed(0)}',
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pushNamed(
                    AppRouter.checkout,
                    arguments: {'quickBuyCourse': _course},
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.royalBlue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Buy Now',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    SizedBox(width: 6),
                    Icon(Icons.arrow_forward_rounded, size: 18),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Secure Razorpay Checkout · Instant Access · 18% GST Invoice',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10.5,
                  color: AppColors.subText(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActiveSection(
    BuildContext context,
    String fullDesc,
    Map<String, dynamic> tax,
    bool isDark,
  ) {
    switch (_activeTab) {
      case 1:
        return _buildSyllabusSection(context);
      case 2:
        return _buildCurriculumSection(context);
      case 3:
        return _buildPaymentPlansSection(context, tax);
      default:
        return _buildOverviewSection(context, fullDesc);
    }
  }

  Widget _buildOverviewSection(BuildContext context, String fullDesc) {
    final teachers = _course['teachers'] is List
        ? (_course['teachers'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : <Map<String, dynamic>>[];
    final liveClasses = _course['upcomingLiveClasses'] is List
        ? (_course['upcomingLiveClasses'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : <Map<String, dynamic>>[];
    final cert = _course['certificationCriteria'] is Map
        ? Map<String, dynamic>.from(_course['certificationCriteria'] as Map)
        : const <String, dynamic>{};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionCard(
          context,
          title: 'About This Batch / Course',
          child: Text(
            fullDesc.isNotEmpty
                ? fullDesc
                : 'Structured live & recorded learning with tests, study notes, and verified certification from Saampark Institute Private Limited.',
            style: TextStyle(
              fontSize: 13.5,
              height: 1.5,
              color: AppColors.subText(context),
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (teachers.isNotEmpty) ...[
          _sectionCard(
            context,
            title: 'Educators & Mentors',
            child: Column(
              children: teachers.map((t) {
                final name = (t['fullName'] ?? 'Saampark Faculty').toString();
                final qual = (t['qualification'] ?? '').toString();
                final spec = (t['specialization'] ?? '').toString();
                final avatar = PublicStoreApi.resolveImageUrl(t['avatarUrl']);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: AppColors.softBlueBg,
                        backgroundImage:
                            avatar != null ? NetworkImage(avatar) : null,
                        child: avatar == null
                            ? Text(
                                name.isNotEmpty ? name[0].toUpperCase() : 'T',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.navyPrimary,
                                ),
                              )
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                                color: AppColors.titleText(context),
                              ),
                            ),
                            if (spec.isNotEmpty)
                              Text(
                                spec,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.royalBlue,
                                ),
                              ),
                            if (qual.isNotEmpty)
                              Text(
                                qual,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.subText(context),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 14),
        ],
        if (cert.isNotEmpty) ...[
          _sectionCard(
            context,
            title: 'Certification & Eligibility',
            child: Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                _infoChip(
                  Icons.how_to_reg_rounded,
                  'Min Attendance: ${cert['minAttendancePercent'] ?? 75}%',
                ),
                _infoChip(
                  Icons.grading_rounded,
                  'Min Pass Marks: ${cert['minPassMarksPercent'] ?? 50}%',
                ),
                if (cert['verifiableCertificate'] == true)
                  _infoChip(
                    Icons.verified_rounded,
                    'Official Verifiable Certificate',
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
        if (liveClasses.isNotEmpty)
          _sectionCard(
            context,
            title: 'Upcoming Live Classes',
            child: Column(
              children: liveClasses.map((lc) {
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.tileBlueBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.videocam_rounded,
                      color: AppColors.royalBlue,
                    ),
                  ),
                  title: Text(
                    (lc['title'] ?? 'Live Class').toString(),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                      color: AppColors.titleText(context),
                    ),
                  ),
                  subtitle: Text(
                    '${lc['batchLabel'] ?? 'Live Batch'} · ${lc['teacherName'] ?? ''}',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.subText(context),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
      ],
    );
  }

  Widget _buildSyllabusSection(BuildContext context) {
    final syllabus = _course['syllabus'] is List
        ? (_course['syllabus'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : <Map<String, dynamic>>[];

    if (syllabus.isEmpty) {
      return _sectionCard(
        context,
        title: 'Subject-wise Syllabus',
        child: Text(
          'Detailed subject-wise chapters and topics will appear here as published for this course.',
          style: TextStyle(fontSize: 13, color: AppColors.subText(context)),
        ),
      );
    }

    return Column(
      children: syllabus.map((sub) {
        final chapters = sub['chapters'] is List
            ? (sub['chapters'] as List)
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList()
            : <Map<String, dynamic>>[];
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: AppColors.card(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.cardOutline(context)),
          ),
          child: ExpansionTile(
            initiallyExpanded: true,
            title: Text(
              (sub['name'] ?? 'Subject').toString(),
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 15,
                color: AppColors.titleText(context),
              ),
            ),
            subtitle: Text(
              '${sub['code'] ?? ''} · ${chapters.length} Chapters',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.royalBlue,
                fontWeight: FontWeight.w600,
              ),
            ),
            children: chapters.map((ch) {
              final topics = ch['topics'] is List
                  ? (ch['topics'] as List)
                      .whereType<Map>()
                      .map((e) => Map<String, dynamic>.from(e))
                      .toList()
                  : <Map<String, dynamic>>[];
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (ch['title'] ?? 'Chapter').toString(),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: AppColors.titleText(context),
                      ),
                    ),
                    if ((ch['description'] ?? '').toString().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          ch['description'].toString(),
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.subText(context),
                          ),
                        ),
                      ),
                    const SizedBox(height: 6),
                    ...topics.map((tp) => Padding(
                          padding: const EdgeInsets.only(left: 8, bottom: 4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 4),
                                child: Icon(
                                  Icons.check_circle_outline_rounded,
                                  size: 14,
                                  color: AppColors.green,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  (tp['title'] ?? '').toString(),
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.titleText(context),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )),
                  ],
                ),
              );
            }).toList(),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCurriculumSection(BuildContext context) {
    final curriculum = _course['curriculum'] is Map
        ? Map<String, dynamic>.from(_course['curriculum'] as Map)
        : const <String, dynamic>{};
    final sections = curriculum['sections'] is List
        ? (curriculum['sections'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : <Map<String, dynamic>>[];

    if (sections.isEmpty) {
      return _sectionCard(
        context,
        title: 'Course Curriculum',
        child: Text(
          'Modules and lessons will appear here once published.',
          style: TextStyle(fontSize: 13, color: AppColors.subText(context)),
        ),
      );
    }

    return Column(
      children: sections.map((sec) {
        final lessons = sec['lessons'] is List
            ? (sec['lessons'] as List)
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList()
            : <Map<String, dynamic>>[];
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: AppColors.card(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.cardOutline(context)),
          ),
          child: ExpansionTile(
            initiallyExpanded: true,
            title: Text(
              (sec['title'] ?? 'Module').toString(),
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 14.5,
                color: AppColors.titleText(context),
              ),
            ),
            subtitle: Text(
              '${lessons.length} Lessons · ${_formatDuration(sec['durationSeconds'])}',
              style: TextStyle(fontSize: 12, color: AppColors.subText(context)),
            ),
            children: lessons.map((les) {
              final isPreview = les['isPreview'] == true;
              final type = (les['contentType'] ?? 'VIDEO').toString();
              return ListTile(
                dense: true,
                leading: Icon(
                  type == 'LIVE_SESSION'
                      ? Icons.sensors_rounded
                      : Icons.play_circle_outline_rounded,
                  color: isPreview ? AppColors.green : AppColors.royalBlue,
                ),
                title: Text(
                  (les['title'] ?? 'Lesson').toString(),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.titleText(context),
                  ),
                ),
                subtitle: Text(
                  '$type · ${_formatDuration(les['durationSeconds'])}',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.subText(context),
                  ),
                ),
                trailing: isPreview
                    ? Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.green.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'PREVIEW',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.green,
                          ),
                        ),
                      )
                    : const Icon(Icons.lock_outline_rounded, size: 16),
              );
            }).toList(),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildPaymentPlansSection(
    BuildContext context,
    Map<String, dynamic> tax,
  ) {
    final paymentOptions = _course['paymentOptions'] is Map
        ? Map<String, dynamic>.from(_course['paymentOptions'] as Map)
        : const <String, dynamic>{};
    final rawPlans = _paymentData['paymentPlans'] ?? paymentOptions['plans'];
    final plans = rawPlans is List
        ? rawPlans
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : <Map<String, dynamic>>[];
    final methodsObj = _paymentData['supportedPaymentMethods'] ??
        paymentOptions['supportedMethods'];
    final methods = (methodsObj is Map && methodsObj['methods'] is List)
        ? (methodsObj['methods'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : <Map<String, dynamic>>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (plans.isNotEmpty)
          ...plans.map((p) {
            final breakdown = p['installmentBreakdown'] is List
                ? (p['installmentBreakdown'] as List)
                    .whereType<Map>()
                    .map((e) => Map<String, dynamic>.from(e))
                    .toList()
                : <Map<String, dynamic>>[];
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _sectionCard(
                context,
                title: (p['name'] ?? 'Fee Plan').toString(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '₹${_toDouble(p['totalAmount']).toStringAsFixed(0)}',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: AppColors.titleText(context),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _pill(
                          (p['planType'] ?? 'FULL').toString(),
                          p['planType'] == 'INSTALLMENT'
                              ? AppColors.green
                              : AppColors.royalBlue,
                        ),
                      ],
                    ),
                    if (breakdown.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      ...breakdown.map((inst) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 11,
                                  backgroundColor: AppColors.softBlueBg,
                                  child: Text(
                                    '${inst['sequenceNumber'] ?? 1}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.navyPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    (inst['dueDescription'] ?? '').toString(),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.subText(context),
                                    ),
                                  ),
                                ),
                                Text(
                                  '₹${_toDouble(inst['amount']).toStringAsFixed(0)}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                    color: AppColors.titleText(context),
                                  ),
                                ),
                              ],
                            ),
                          )),
                    ],
                  ],
                ),
              ),
            );
          }),
        if (tax.isNotEmpty) ...[
          _sectionCard(
            context,
            title: 'GST Tax Breakdown (SAC ${tax['sacCode'] ?? '999293'})',
            child: Column(
              children: [
                _kvRow(context, 'Taxable Value', '₹${tax['taxableValue'] ?? '0'}'),
                _kvRow(
                  context,
                  'GST (${tax['gstRatePercent'] ?? 18}%)',
                  '₹${tax['gstAmount'] ?? '0'}',
                ),
                const Divider(),
                _kvRow(
                  context,
                  'Total Payable (GST Inclusive)',
                  '₹${tax['totalAmount'] ?? '0'}',
                  bold: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (methods.isNotEmpty)
          _sectionCard(
            context,
            title: 'Accepted Payment Methods (Razorpay & Wallet)',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: methods
                  .map((m) => _infoChip(
                        Icons.payments_outlined,
                        (m['label'] ?? m['code'] ?? '').toString(),
                      ))
                  .toList(),
            ),
          ),
      ],
    );
  }

  Widget _coverFallback(String title) {
    return Container(
      decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
      alignment: Alignment.center,
      child: const Icon(Icons.school_rounded, size: 68, color: Colors.white24),
    );
  }

  Widget _pill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _tabChip(String label, int index) {
    final selected = _activeTab == index;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: AppColors.navyPrimary,
      labelStyle: TextStyle(
        color: selected ? Colors.white : AppColors.titleText(context),
        fontWeight: FontWeight.w700,
        fontSize: 12.5,
      ),
      onSelected: (_) => setState(() => _activeTab = index),
    );
  }

  Widget _statCol(
    BuildContext context,
    IconData icon,
    String value,
    String label,
  ) {
    return Column(
      children: [
        Icon(icon, size: 19, color: AppColors.royalBlue),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w900,
            color: AppColors.titleText(context),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(fontSize: 11.5, color: AppColors.subText(context)),
        ),
      ],
    );
  }

  Widget _sectionCard(
    BuildContext context, {
    required String title,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardOutline(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.titleText(context),
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  Widget _infoChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.chipBg(context),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.chipText(context)),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.chipText(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kvRow(
    BuildContext context,
    String k,
    String v, {
    bool bold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            k,
            style: TextStyle(
              fontSize: 13,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
              color: bold
                  ? AppColors.titleText(context)
                  : AppColors.subText(context),
            ),
          ),
          Text(
            v,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
              color: AppColors.titleText(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniPlanOption({
    required int index,
    required String title,
    required String price,
    required String sub,
  }) {
    final selected = _selectedPlanIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedPlanIndex = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.royalBlue.withValues(alpha: 0.10)
              : AppColors.scaffold(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? AppColors.royalBlue
                : AppColors.cardOutline(context),
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              size: 18,
              color: selected
                  ? AppColors.royalBlue
                  : AppColors.subText(context),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.titleText(context),
                    ),
                  ),
                  Text(
                    '$price · $sub',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.royalBlue,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}