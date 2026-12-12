import 'package:material_ui/material_ui.dart';

import '../../../app/app_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/student_portal_api.dart';

class UpcomingOngoingCoursesScreen extends StatefulWidget {
  const UpcomingOngoingCoursesScreen({super.key, this.onThemeModeChanged});

  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  State<UpcomingOngoingCoursesScreen> createState() =>
      _UpcomingOngoingCoursesScreenState();
}

class _UpcomingOngoingCoursesScreenState
    extends State<UpcomingOngoingCoursesScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _courses = const [];
  Set<String> _enrolledIds = <String>{};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        StudentPortalApi.fetchCourses()
            .catchError((_) => const <Map<String, dynamic>>[]),
        StudentPortalApi.fetchRouteData('/enrollments')
            .catchError((_) => const <Map<String, dynamic>>[]),
      ]);
      if (!mounted) return;
      final ids = <String>{};
      for (final enr in results[1]) {
        final cid = (enr['courseId'] ??
                (enr['course'] is Map ? enr['course']['id'] : ''))
            .toString();
        if (cid.isNotEmpty) ids.add(cid);
      }
      setState(() {
        _courses = results[0];
        _enrolledIds = ids;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _teacherName(Map<String, dynamic> c) {
    final ta = c['teacherAssignments'];
    if (ta is List && ta.isNotEmpty) {
      final first = ta.first;
      if (first is Map && first['teacher'] is Map) {
        final name = (first['teacher']['fullName'] ?? '').toString().trim();
        if (name.isNotEmpty) return name;
      }
    }
    return 'Saampark Faculty';
  }

  String _shortLang(String raw) {
    final l = raw.toLowerCase();
    if (l.contains('hinglish')) return 'हिn';
    if (l.contains('hindi')) return 'हि';
    if (l.contains('bengali')) return 'বাং';
    return 'EN';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ongoing = _courses
        .where((c) => _enrolledIds.contains((c['id'] ?? '').toString()))
        .toList();
    final upcoming = _courses
        .where((c) => !_enrolledIds.contains((c['id'] ?? '').toString()))
        .toList();

    return Scaffold(
      backgroundColor: AppColors.scaffold(context),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              14,
              MediaQuery.of(context).padding.top + 8,
              18,
              20,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? const [Color(0xFF0F3D3E), Color(0xFF134E4A)]
                    : const [Color(0xFFCCFBF1), Color(0xFF99F6E4)],
              ),
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(24),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconButton(
                        padding: EdgeInsets.zero,
                        alignment: Alignment.centerLeft,
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: Icon(
                          Icons.chevron_left_rounded,
                          size: 28,
                          color: isDark
                              ? Colors.white
                              : AppColors.lightTextPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: Text(
                          'Courses',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: isDark
                                ? Colors.white
                                : AppColors.lightTextPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 54,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0D9488),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
                      children: [
                        Text(
                          'Upcoming courses',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.titleText(context),
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (upcoming.isEmpty)
                          const _EmptyCourseNote(
                            message:
                                'All published courses are already in your ongoing list.',
                          )
                        else
                          SizedBox(
                            height: 266,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: upcoming.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 12),
                              itemBuilder: (_, i) => _SubjectCourseCard(
                                course: upcoming[i],
                                teacher: _teacherName(upcoming[i]),
                                langBadge: _shortLang(
                                  (upcoming[i]['language'] ?? 'English')
                                      .toString(),
                                ),
                                tintIndex: i,
                                enrolled: false,
                              ),
                            ),
                          ),
                        const SizedBox(height: 24),
                        Text(
                          'Ongoing courses',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppColors.titleText(context),
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (ongoing.isEmpty)
                          const _EmptyCourseNote(
                            message:
                                'Enroll in a batch to track your ongoing courses here.',
                          )
                        else
                          SizedBox(
                            height: 266,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: ongoing.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 12),
                              itemBuilder: (_, i) => _SubjectCourseCard(
                                course: ongoing[i],
                                teacher: _teacherName(ongoing[i]),
                                langBadge: _shortLang(
                                  (ongoing[i]['language'] ?? 'English')
                                      .toString(),
                                ),
                                tintIndex: i + 2,
                                enrolled: true,
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SubjectCourseCard extends StatelessWidget {
  const _SubjectCourseCard({
    required this.course,
    required this.teacher,
    required this.langBadge,
    required this.tintIndex,
    required this.enrolled,
  });

  final Map<String, dynamic> course;
  final String teacher;
  final String langBadge;
  final int tintIndex;
  final bool enrolled;

  static const _pastelBgs = [
    Color(0xFFE0F2FE),
    Color(0xFFFCE7F3),
    Color(0xFFEDE9FE),
    Color(0xFFDCFCE7),
  ];

  static const _accentColors = [
    Color(0xFF0284C7),
    Color(0xFFDB2777),
    Color(0xFF7C3AED),
    Color(0xFF16A34A),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final id = (course['id'] ?? '').toString();
    final title = (course['title'] ?? 'Saampark Course').toString();
    final cat = (course['category'] is Map
            ? (course['category']['name'] ?? 'Course')
            : (course['category'] ?? 'Course'))
        .toString();
    final created = (course['createdAt'] ?? '').toString();
    final dateText = created.length >= 10
        ? (enrolled
            ? 'Active • ${created.substring(0, 10)}'
            : 'Starts • ${created.substring(0, 10)}')
        : (enrolled ? 'Ongoing batch' : 'New batch');
    final accent = _accentColors[tintIndex % _accentColors.length];
    final pastel = isDark
        ? accent.withValues(alpha: 0.2)
        : _pastelBgs[tintIndex % _pastelBgs.length];

    return GestureDetector(
      onTap: () => Navigator.of(context).pushNamed(
        AppRouter.courseDetails,
        arguments: id,
      ),
      child: Container(
        width: 236,
        decoration: BoxDecoration(
          color: AppColors.card(context),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.cardOutline(context)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 112,
              width: double.infinity,
              color: pastel,
              child: Center(
                child: Container(
                  width: 66,
                  height: 66,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.person_rounded,
                    size: 38,
                    color: accent,
                  ),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            cat,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: accent,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.chipBg(context),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            langBadge,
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
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        height: 1.25,
                        color: AppColors.titleText(context),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      teacher,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.subText(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      dateText,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.subText(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyCourseNote extends StatelessWidget {
  const _EmptyCourseNote({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardOutline(context)),
      ),
      child: Text(
        message,
        style: TextStyle(
          fontSize: 13,
          color: AppColors.subText(context),
        ),
      ),
    );
  }
}
