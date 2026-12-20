import 'package:material_ui/material_ui.dart';

import '../../../app/app_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/saampark_subject_catalog.dart';
import '../../../core/services/public_store_api.dart';

class PublicStoreScreen extends StatefulWidget {
  const PublicStoreScreen({super.key, this.onThemeModeChanged});

  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  State<PublicStoreScreen> createState() => _PublicStoreScreenState();
}

class _PublicStoreScreenState extends State<PublicStoreScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  final PageController _bannerPageCtrl = PageController(viewportFraction: 0.92);
  final PageController _batchPageCtrl = PageController(viewportFraction: 0.88);

  bool _loading = true;
  bool _showQuickHelp = false;

  int _bannerIndex = 0;
  int _batchIndex = 0;

  Map<String, dynamic> _overview = const {};
  List<Map<String, dynamic>> _categories = const [];
  List<Map<String, dynamic>> _courses = const [];
  List<Map<String, dynamic>> _teachers = const [];

  String _selectedGoalId = ''; // '' = All Goals
  String _selectedBackendCategorySlug = '';
  String _selectedSubject = '';
  String _selectedLevel = '';
  String _selectedLanguage = '';
  bool _installmentsOnly = false;
  String _sortBy = 'popular';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadStoreData();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _bannerPageCtrl.dispose();
    _batchPageCtrl.dispose();
    super.dispose();
  }

  String get _currentGoalLabel {
    if (_selectedGoalId.isNotEmpty) {
      final g = SaamparkSubjectCatalog.byId(_selectedGoalId);
      if (g != null) return g.title;
    }
    if (_selectedBackendCategorySlug.isNotEmpty) {
      for (final c in _categories) {
        final slug = (c['slug'] ?? c['id'] ?? '').toString();
        if (slug == _selectedBackendCategorySlug) {
          return (c['name'] ?? 'Category').toString();
        }
      }
    }
    return 'All Goals';
  }

  List<String> get _activeSubjects {
    if (_selectedGoalId.isNotEmpty) {
      return SaamparkSubjectCatalog.byId(_selectedGoalId)?.subjects ??
          SaamparkSubjectCatalog.allSubjects;
    }
    return SaamparkSubjectCatalog.allSubjects;
  }

  List<Map<String, dynamic>> get _displayCourses {
    if (_selectedSubject.isEmpty && _selectedGoalId.isEmpty) return _courses;
    final subLower = _selectedSubject.toLowerCase();
    final goalObj = SaamparkSubjectCatalog.byId(_selectedGoalId);

    final filtered = _courses.where((c) {
      final hay = [
        c['title'],
        c['shortDescription'],
        c['code'],
        if (c['category'] is Map) c['category']['name'],
      ].whereType<Object>().join(' ').toLowerCase();

      if (subLower.isNotEmpty) {
        return hay.contains(subLower);
      }
      if (goalObj != null) {
        final goalTokens = [
          goalObj.title.toLowerCase(),
          ...goalObj.subjects.map((s) => s.toLowerCase()),
        ];
        return goalTokens.any((t) => hay.contains(t));
      }
      return true;
    }).toList();

    // If backend doesn't yet have courses tagged with this specific school/exam
    // subject, still show all published backend courses underneath so the
    // live catalog never looks broken.
    return filtered.isNotEmpty ? filtered : _courses;
  }

  Future<void> _loadStoreData() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        PublicStoreApi.fetchOverview(),
        PublicStoreApi.fetchCategories(),
        PublicStoreApi.fetchCourses(
          category: _selectedBackendCategorySlug,
          level: _selectedLevel,
          language: _selectedLanguage,
          search: _searchQuery,
          hasInstallments: _installmentsOnly ? true : null,
          sort: _sortBy,
          limit: 30,
        ),
        PublicStoreApi.fetchTeachers(limit: 12),
      ]);
      if (!mounted) return;
      final coursesPayload = results[2] as Map<String, dynamic>;
      setState(() {
        _overview = results[0] as Map<String, dynamic>;
        _categories = results[1] as List<Map<String, dynamic>>;
        _courses = (coursesPayload['items'] as List<Map<String, dynamic>>?) ??
            const [];
        _teachers = results[3] as List<Map<String, dynamic>>;
        _batchIndex = 0;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _reloadCoursesOnly() async {
    setState(() => _loading = true);
    try {
      final payload = await PublicStoreApi.fetchCourses(
        category: _selectedBackendCategorySlug,
        level: _selectedLevel,
        language: _selectedLanguage,
        search: _searchQuery,
        hasInstallments: _installmentsOnly ? true : null,
        sort: _sortBy,
        limit: 30,
      );
      if (!mounted) return;
      setState(() {
        _courses =
            (payload['items'] as List<Map<String, dynamic>>?) ?? const [];
        _batchIndex = 0;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  double _toDouble(dynamic v) {
    if (v is num) return v.toDouble();
    return double.tryParse((v ?? '').toString()) ?? 0;
  }

  // -------------------- GOAL PICKER BOTTOM SHEET --------------------
  void _openGoalPicker() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.72,
          minChildSize: 0.45,
          maxChildSize: 0.9,
          expand: false,
          builder: (ctx, scrollCtrl) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.cardOutline(context),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Select Your Goal',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.titleText(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Choose your class, exam, spoken English or computer track',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.subText(context),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView(
                      controller: scrollCtrl,
                      children: [
                        _goalTile(
                          ctx: ctx,
                          icon: Icons.apps_rounded,
                          color: AppColors.royalBlue,
                          title: 'All Goals & Subjects',
                          subtitle: 'Explore every Saampark batch & course',
                          selected: _selectedGoalId.isEmpty &&
                              _selectedBackendCategorySlug.isEmpty,
                          onTap: () {
                            Navigator.pop(ctx);
                            setState(() {
                              _selectedGoalId = '';
                              _selectedBackendCategorySlug = '';
                              _selectedSubject = '';
                            });
                            _reloadCoursesOnly();
                          },
                        ),
                        const SizedBox(height: 6),
                        ...SaamparkSubjectCatalog.goals.map((g) {
                          return _goalTile(
                            ctx: ctx,
                            icon: g.icon,
                            color: g.accentColor,
                            title: g.title,
                            subtitle: g.subjects.join(' · '),
                            selected: _selectedGoalId == g.id,
                            onTap: () {
                              Navigator.pop(ctx);
                              setState(() {
                                _selectedGoalId = g.id;
                                _selectedBackendCategorySlug = '';
                                _selectedSubject = '';
                              });
                              _reloadCoursesOnly();
                            },
                          );
                        }),
                        if (_categories.isNotEmpty) ...[
                          const Divider(height: 24),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              'LIVE PORTAL CATEGORIES',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                                color: AppColors.subText(context),
                              ),
                            ),
                          ),
                          ..._categories.map((cat) {
                            final slug =
                                (cat['slug'] ?? cat['id'] ?? '').toString();
                            final name = (cat['name'] ?? 'Category').toString();
                            final count = cat['publishedCoursesCount'] ?? 0;
                            return _goalTile(
                              ctx: ctx,
                              icon: Icons.folder_special_rounded,
                              color: AppColors.emeraldAccent,
                              title: name,
                              subtitle: '$count published courses',
                              selected: _selectedBackendCategorySlug == slug,
                              onTap: () {
                                Navigator.pop(ctx);
                                setState(() {
                                  _selectedGoalId = '';
                                  _selectedBackendCategorySlug = slug;
                                  _selectedSubject = '';
                                });
                                _reloadCoursesOnly();
                              },
                            );
                          }),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _goalTile({
    required BuildContext ctx,
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: selected
            ? color.withValues(alpha: 0.10)
            : AppColors.scaffold(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selected ? color : AppColors.cardOutline(context),
          width: selected ? 1.5 : 1,
        ),
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 14,
            color: AppColors.titleText(context),
          ),
        ),
        subtitle: Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 12, color: AppColors.subText(context)),
        ),
        trailing: selected
            ? Icon(Icons.check_circle_rounded, color: color)
            : Icon(
                Icons.chevron_right_rounded,
                color: AppColors.subText(context),
              ),
        onTap: onTap,
      ),
    );
  }

  // -------------------- 2-PANE UNACADEMY-STYLE FILTER SHEET --------------------
  void _openFilterSheet() {
    int leftTab = 0; // 0: Sort, 1: Level, 2: Language, 3: Payment
    String tmpSort = _sortBy;
    String tmpLevel = _selectedLevel;
    String tmpLang = _selectedLanguage;
    bool tmpEmi = _installmentsOnly;

    final leftSections = ['Sort By', 'Level', 'Language', 'Payment'];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            Widget buildOptionList(
              List<(String, String)> opts,
              String currentVal,
              ValueChanged<String> onPick,
            ) {
              return ListView(
                children: opts.map((o) {
                  final selected = currentVal == o.$1;
                  return ListTile(
                    leading: Icon(
                      selected
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      color: selected
                          ? AppColors.royalBlue
                          : AppColors.subText(context),
                    ),
                    title: Text(
                      o.$2,
                      style: TextStyle(
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: AppColors.titleText(context),
                      ),
                    ),
                    onTap: () => setModalState(() => onPick(o.$1)),
                  );
                }).toList(),
              );
            }

            Widget buildRightPane() {
              switch (leftTab) {
                case 0:
                  return buildOptionList(
                    const [
                      ('popular', 'Popular Batches'),
                      ('newest', 'Newest First'),
                      ('price_asc', 'Price: Low to High'),
                      ('price_desc', 'Price: High to Low'),
                    ],
                    tmpSort,
                    (v) => tmpSort = v,
                  );
                case 1:
                  return buildOptionList(
                    const [
                      ('', 'All Levels'),
                      ('BEGINNER', 'Beginner'),
                      ('INTERMEDIATE', 'Intermediate'),
                      ('ADVANCED', 'Advanced'),
                    ],
                    tmpLevel,
                    (v) => tmpLevel = v,
                  );
                case 2:
                  return buildOptionList(
                    const [
                      ('', 'All Languages'),
                      ('English', 'English'),
                      ('Bengali', 'Bengali'),
                      ('Hindi', 'Hindi'),
                    ],
                    tmpLang,
                    (v) => tmpLang = v,
                  );
                default:
                  return Padding(
                    padding: const EdgeInsets.all(14),
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: AppColors.emeraldAccent,
                      title: Text(
                        'Easy Installment / EMI Only',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.titleText(context),
                        ),
                      ),
                      subtitle: Text(
                        'Show courses with flexible monthly plans',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.subText(context),
                        ),
                      ),
                      value: tmpEmi,
                      onChanged: (v) => setModalState(() => tmpEmi = v),
                    ),
                  );
              }
            }

            return SizedBox(
              height: MediaQuery.of(ctx).size.height * 0.62,
              child: SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
                      child: Row(
                        children: [
                          Text(
                            'Sort & Filter Options',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppColors.titleText(context),
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () {
                              setModalState(() {
                                tmpSort = 'popular';
                                tmpLevel = '';
                                tmpLang = '';
                                tmpEmi = false;
                              });
                            },
                            child: const Text(
                              'Clear filters',
                              style: TextStyle(
                                color: AppColors.red,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    Expanded(
                      child: Row(
                        children: [
                          // Left vertical category rail
                          Container(
                            width: 126,
                            color: AppColors.scaffold(context),
                            child: ListView.builder(
                              itemCount: leftSections.length,
                              itemBuilder: (c, i) {
                                final active = leftTab == i;
                                return InkWell(
                                  onTap: () => setModalState(() => leftTab = i),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 16,
                                    ),
                                    decoration: BoxDecoration(
                                      color: active
                                          ? AppColors.card(context)
                                          : Colors.transparent,
                                      border: Border(
                                        left: BorderSide(
                                          color: active
                                              ? AppColors.royalBlue
                                              : Colors.transparent,
                                          width: 3.5,
                                        ),
                                      ),
                                    ),
                                    child: Text(
                                      leftSections[i],
                                      style: TextStyle(
                                        fontWeight: active
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                        fontSize: 13.5,
                                        color: active
                                            ? AppColors.titleText(context)
                                            : AppColors.subText(context),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const VerticalDivider(width: 1),
                          Expanded(child: buildRightPane()),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.pop(ctx),
                              style: OutlinedButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 13),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                'Close',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                Navigator.pop(ctx);
                                setState(() {
                                  _sortBy = tmpSort;
                                  _selectedLevel = tmpLevel;
                                  _selectedLanguage = tmpLang;
                                  _installmentsOnly = tmpEmi;
                                });
                                _reloadCoursesOnly();
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.royalBlue,
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 13),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                'Apply',
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // -------------------- ALL SUBJECTS DIRECTORY SHEET --------------------
  void _openAllSubjectsSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.82,
          minChildSize: 0.5,
          maxChildSize: 0.94,
          expand: false,
          builder: (ctx, scrollCtrl) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.cardOutline(context),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'All Saampark Subjects & Courses',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.titleText(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tap any subject to browse batches & syllabus',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.subText(context),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView.builder(
                      controller: scrollCtrl,
                      itemCount: SaamparkSubjectCatalog.goals.length,
                      itemBuilder: (c, idx) {
                        final g = SaamparkSubjectCatalog.goals[idx];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.scaffold(context),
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
                                  Icon(g.icon, color: g.accentColor, size: 20),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      g.title,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.titleText(context),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: g.subjects.map((subj) {
                                  final selected = _selectedSubject == subj &&
                                      _selectedGoalId == g.id;
                                  return ActionChip(
                                    label: Text(
                                      subj,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12.5,
                                        color: selected
                                            ? Colors.white
                                            : AppColors.titleText(context),
                                      ),
                                    ),
                                    backgroundColor: selected
                                        ? g.accentColor
                                        : AppColors.card(context),
                                    side: BorderSide(
                                      color: selected
                                          ? g.accentColor
                                          : AppColors.cardOutline(context),
                                    ),
                                    onPressed: () {
                                      Navigator.pop(ctx);
                                      setState(() {
                                        _selectedGoalId = g.id;
                                        _selectedSubject = subj;
                                        _selectedBackendCategorySlug = '';
                                      });
                                    },
                                  );
                                }).toList(),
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
          },
        );
      },
    );
  }

  void _openTeacherProfile(Map<String, dynamic> teacher) {
    final name = (teacher['fullName'] ?? 'Saampark Educator').toString();
    final qual = (teacher['qualification'] ?? '').toString();
    final spec = (teacher['specialization'] ?? '').toString();
    final bio = (teacher['biography'] ?? '').toString();
    final avatar = PublicStoreApi.resolveImageUrl(teacher['avatarUrl']);
    final courses = teacher['courses'] is List
        ? (teacher['courses'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : <Map<String, dynamic>>[];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: AppColors.chipBg(context),
                      backgroundImage:
                          avatar != null ? NetworkImage(avatar) : null,
                      child: avatar == null
                          ? Text(
                              name.isNotEmpty ? name[0].toUpperCase() : 'T',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 18,
                                color: AppColors.chipText(context),
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppColors.titleText(context),
                            ),
                          ),
                          if (spec.isNotEmpty)
                            Text(
                              spec,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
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
                if (bio.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    bio,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.45,
                      color: AppColors.subText(context),
                    ),
                  ),
                ],
                if (courses.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(
                    'Courses by $name',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.titleText(context),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...courses.take(3).map((c) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          (c['title'] ?? 'Course').toString(),
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            color: AppColors.titleText(context),
                          ),
                        ),
                        subtitle: Text(
                          '${c['level'] ?? ''} · ₹${_toDouble(c['basePrice']).toStringAsFixed(0)}',
                          style: TextStyle(color: AppColors.subText(context)),
                        ),
                        trailing: Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.subText(context),
                        ),
                        onTap: () {
                          Navigator.pop(ctx);
                          Navigator.of(context).pushNamed(
                            AppRouter.storeCourseDetail,
                            arguments: c,
                          );
                        },
                      )),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final stats = _overview['stats'] is Map
        ? Map<String, dynamic>.from(_overview['stats'] as Map)
        : const <String, dynamic>{};
    final displayCourses = _displayCourses;

    final promoSlides = [
      (
        title: 'Explore Batches &\nSubject-Wise Packs',
        subtitle:
            '${stats['publishedCoursesCount'] ?? _courses.length} Courses · ${stats['activeTeachersCount'] ?? _teachers.length} Educators · Easy EMI',
        cta: 'Explore Tests & PYQs',
        icon: Icons.workspace_premium_rounded,
        colors: const [Color(0xFF1D4ED8), Color(0xFF0EA5E9)],
        onTap: () => Navigator.of(context).pushNamed(AppRouter.exams),
      ),
      (
        title: 'School, Govt Exams,\nSpoken English & Tech',
        subtitle: 'Class V–XII · Banking · SSC · WB Police · JEE/NEET · Computer',
        cta: 'Browse All Subjects',
        icon: Icons.auto_stories_rounded,
        colors: const [Color(0xFF059669), Color(0xFF08BD80)],
        onTap: _openAllSubjectsSheet,
      ),
      (
        title: 'Refer Friends &\nEarn Wallet Credits',
        subtitle: 'Use referral credits on fees or redeem directly via UPI',
        cta: 'Refer & Win',
        icon: Icons.card_giftcard_rounded,
        colors: const [Color(0xFF7C3AED), Color(0xFF4F46E5)],
        onTap: () => Navigator.of(context).pushNamed(AppRouter.referrals),
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.scaffold(context),
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: _loadStoreData,
            color: AppColors.royalBlue,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                // Top Bar (Unacademy-style clean sticky header)
                SliverToBoxAdapter(
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(8, 44, 14, 16),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.surface : Colors.white,
                      border: Border(
                        bottom: BorderSide(
                          color: AppColors.cardOutline(context),
                        ),
                      ),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            IconButton(
                              onPressed: () => Navigator.of(context).maybePop(),
                              icon: Icon(
                                Icons.arrow_back_rounded,
                                color: AppColors.titleText(context),
                              ),
                            ),
                            Expanded(
                              child: GestureDetector(
                                onTap: _openGoalPicker,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Current goal',
                                      style: TextStyle(
                                        color: AppColors.subText(context),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Flexible(
                                          child: Text(
                                            _currentGoalLabel,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color:
                                                  AppColors.titleText(context),
                                              fontSize: 15.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 2),
                                        Icon(
                                          Icons.keyboard_arrow_down_rounded,
                                          color: AppColors.titleText(context),
                                          size: 20,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            // Blinking Reminder Button for Live Classes & Important Alerts
                            GestureDetector(
                              onTap: () => Navigator.of(context)
                                  .pushNamed(AppRouter.liveClasses),
                              child: TweenAnimationBuilder<double>(
                                tween: Tween<double>(begin: 0.35, end: 1.0),
                                duration: const Duration(milliseconds: 900),
                                builder: (context, pulse, child) {
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF1E3A8A)
                                          .withValues(alpha: 0.75 + (0.25 * pulse)),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: const Color(0xFFFBBF24)
                                            .withValues(alpha: pulse),
                                        width: 1.4,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.notifications_active_rounded,
                                          color: Colors.white
                                              .withValues(alpha: pulse),
                                          size: 16,
                                        ),
                                        const SizedBox(width: 4),
                                        Container(
                                          width: 7,
                                          height: 7,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFFBBF24)
                                                .withValues(alpha: pulse),
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            // Refer & Win Pill
                            GestureDetector(
                              onTap: () => Navigator.of(context)
                                  .pushNamed(AppRouter.referrals),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFFF59E0B),
                                      Color(0xFFEA580C),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Text(
                                  'REFER & EARN',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 10.5,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // Search Bar + Filter Button (100% Dark-Mode Visible Typing)
                        Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: Row(
                            children: [
                              Expanded(
                                child: Container(
                                  height: 46,
                                  decoration: BoxDecoration(
                                    color: AppColors.inputFill(context),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: AppColors.cardOutline(context),
                                    ),
                                  ),
                                  child: TextField(
                                    controller: _searchCtrl,
                                    cursorColor: isDark
                                        ? const Color(0xFF38BDF8)
                                        : AppColors.royalBlue,
                                    style: TextStyle(
                                      color: AppColors.titleText(context),
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    decoration: InputDecoration(
                                      hintText:
                                          'Search courses, batches, subjects...',
                                      hintStyle: TextStyle(
                                        color: AppColors.subText(context),
                                        fontSize: 13.5,
                                      ),
                                      prefixIcon: Icon(
                                        Icons.search_rounded,
                                        color: AppColors.subText(context),
                                      ),
                                      suffixIcon: _searchQuery.isNotEmpty
                                          ? IconButton(
                                              icon: Icon(
                                                Icons.close_rounded,
                                                size: 18,
                                                color:
                                                    AppColors.subText(context),
                                              ),
                                              onPressed: () {
                                                _searchCtrl.clear();
                                                setState(
                                                    () => _searchQuery = '');
                                                _reloadCoursesOnly();
                                              },
                                            )
                                          : null,
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      filled: false,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                              vertical: 12),
                                    ),
                                    textInputAction: TextInputAction.search,
                                    onSubmitted: (v) {
                                      setState(() => _searchQuery = v.trim());
                                      _reloadCoursesOnly();
                                    },
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Material(
                                color: AppColors.inputFill(context),
                                borderRadius: BorderRadius.circular(14),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: _openFilterSheet,
                                  child: Container(
                                    height: 46,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: AppColors.cardOutline(context),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.tune_rounded,
                                          color: AppColors.titleText(context),
                                          size: 18,
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          'Filter',
                                          style: TextStyle(
                                            color: AppColors.titleText(context),
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Horizontal Sliding Promo Banner Carousel
                SliverToBoxAdapter(
                  child: Column(
                    children: [
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 158,
                        child: PageView.builder(
                          controller: _bannerPageCtrl,
                          itemCount: promoSlides.length,
                          onPageChanged: (i) =>
                              setState(() => _bannerIndex = i),
                          itemBuilder: (ctx, i) {
                            final slide = promoSlides[i];
                            return Padding(
                              padding: const EdgeInsets.only(right: 10),
                              child: Container(
                                padding: const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: slide.colors,
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            slide.title,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 17.5,
                                              fontWeight: FontWeight.w900,
                                              height: 1.2,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            slide.subtitle,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Color(0xFFE0F2FE),
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          const SizedBox(height: 10),
                                          SizedBox(
                                            height: 32,
                                            child: ElevatedButton(
                                              onPressed: slide.onTap,
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: Colors.white,
                                                foregroundColor:
                                                    AppColors.navyPrimary,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 14,
                                                ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(9),
                                                ),
                                              ),
                                              child: Text(
                                                slide.cta,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Container(
                                      width: 62,
                                      height: 62,
                                      decoration: BoxDecoration(
                                        color: Colors.white
                                            .withValues(alpha: 0.18),
                                        borderRadius: BorderRadius.circular(18),
                                      ),
                                      child: Icon(
                                        slide.icon,
                                        color: Colors.white,
                                        size: 34,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 8),
                      _dotIndicators(promoSlides.length, _bannerIndex),
                    ],
                  ),
                ),

                // Horizontal Goal Pills (All 8 Goals)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: SizedBox(
                      height: 40,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        children: [
                          _goalChip(
                            label: 'All',
                            selected: _selectedGoalId.isEmpty &&
                                _selectedBackendCategorySlug.isEmpty,
                            onTap: () {
                              setState(() {
                                _selectedGoalId = '';
                                _selectedBackendCategorySlug = '';
                                _selectedSubject = '';
                              });
                              _reloadCoursesOnly();
                            },
                          ),
                          ...SaamparkSubjectCatalog.goals.map((g) {
                            return _goalChip(
                              label: g.shortLabel,
                              selected: _selectedGoalId == g.id,
                              onTap: () {
                                setState(() {
                                  _selectedGoalId = g.id;
                                  _selectedBackendCategorySlug = '';
                                  _selectedSubject = '';
                                });
                              },
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                ),

                // Popular Batches Header + Sliding Carousel (Unacademy-style)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
                    child: Row(
                      children: [
                        Text(
                          'Popular batches',
                          style: TextStyle(
                            fontSize: 17.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.titleText(context),
                          ),
                        ),
                        const Spacer(),
                        if (_selectedSubject.isNotEmpty)
                          GestureDetector(
                            onTap: () =>
                                setState(() => _selectedSubject = ''),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.royalBlue
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _selectedSubject,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.royalBlue,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.close_rounded,
                                    size: 14,
                                    color: AppColors.royalBlue,
                                  ),
                                ],
                              ),
                            ),
                          )
                        else
                          Text(
                            '${displayCourses.length} batches',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.subText(context),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

                if (_loading)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(40),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  )
                else if (displayCourses.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        children: [
                          Icon(
                            Icons.search_off_rounded,
                            size: 46,
                            color: AppColors.subText(context),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'No published batches match your filter.',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.titleText(context),
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() {
                                _selectedGoalId = '';
                                _selectedBackendCategorySlug = '';
                                _selectedSubject = '';
                                _selectedLevel = '';
                                _selectedLanguage = '';
                                _installmentsOnly = false;
                                _searchQuery = '';
                              });
                              _reloadCoursesOnly();
                            },
                            child: const Text('Clear all filters'),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  SliverToBoxAdapter(
                    child: Column(
                      children: [
                        SizedBox(
                          height: 416,
                          child: PageView.builder(
                            controller: _batchPageCtrl,
                            itemCount: displayCourses.length,
                            onPageChanged: (i) =>
                                setState(() => _batchIndex = i),
                            itemBuilder: (ctx, i) => Padding(
                              padding: const EdgeInsets.only(right: 12),
                              child: _buildSlidingBatchCard(
                                context,
                                displayCourses[i],
                                isDark,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        _dotIndicators(
                          displayCourses.length.clamp(1, 8),
                          _batchIndex.clamp(
                              0, (displayCourses.length - 1).clamp(0, 7)),
                        ),
                      ],
                    ),
                  ),

                // Mint-Green Subject-Wise Courses Banner (Unacademy 97696/97699 style)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
                    child: GestureDetector(
                      onTap: _openAllSubjectsSheet,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 16,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF102A2E)
                              : AppColors.mintSoftBg,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: AppColors.emeraldAccent
                                .withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Subject-Wise Courses',
                                    style: TextStyle(
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.titleText(context),
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    'Class V–XII · Govt Exams · Spoken English · Computer · JEE/NEET',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.subText(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.emeraldAccent,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.play_arrow_rounded,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // Horizontal Sliding Colorful Icon Subject Cards (Screen 2 style)
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 158,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _activeSubjects.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (ctx, i) {
                        final subj = _activeSubjects[i];
                        final accent =
                            SaamparkSubjectCatalog.subjectAccent(subj);
                        final selected = _selectedSubject == subj;
                        final subjIcon = _subjectIconFor(subj);
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedSubject = selected ? '' : subj;
                            });
                          },
                          child: Container(
                            width: 136,
                            decoration: BoxDecoration(
                              color: AppColors.card(context),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: selected
                                    ? accent
                                    : AppColors.cardOutline(context),
                                width: selected ? 2 : 1,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  height: 62,
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        accent,
                                        accent.withValues(alpha: 0.72),
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                  ),
                                  child: Stack(
                                    children: [
                                      Center(
                                        child: Icon(
                                          subjIcon,
                                          color: Colors.white,
                                          size: 28,
                                        ),
                                      ),
                                      if (selected)
                                        const Positioned(
                                          top: 6,
                                          right: 6,
                                          child: Icon(
                                            Icons.check_circle_rounded,
                                            color: Colors.white,
                                            size: 16,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.all(10),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          subj,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.titleText(context),
                                            height: 1.15,
                                          ),
                                        ),
                                        const Spacer(),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color:
                                                accent.withValues(alpha: 0.14),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            'Live + Notes + Tests',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w700,
                                              color: accent,
                                            ),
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
                      },
                    ),
                  ),
                ),

                // Top Educators Horizontal Sliding Section
                if (_teachers.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 130),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Top Saampark Educators',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppColors.titleText(context),
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 150,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: _teachers.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 12),
                              itemBuilder: (ctx, i) {
                                final t = _teachers[i];
                                final name =
                                    (t['fullName'] ?? 'Faculty').toString();
                                final spec =
                                    (t['specialization'] ?? 'Educator')
                                        .toString();
                                final avatar = PublicStoreApi.resolveImageUrl(
                                    t['avatarUrl']);
                                return GestureDetector(
                                  onTap: () => _openTeacherProfile(t),
                                  child: Container(
                                    width: 158,
                                    padding: const EdgeInsets.all(13),
                                    decoration: BoxDecoration(
                                      color: AppColors.card(context),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: AppColors.cardOutline(context),
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        CircleAvatar(
                                          radius: 22,
                                          backgroundColor:
                                              AppColors.chipBg(context),
                                          backgroundImage: avatar != null
                                              ? NetworkImage(avatar)
                                              : null,
                                          child: avatar == null
                                              ? Text(
                                                  name.isNotEmpty
                                                      ? name[0].toUpperCase()
                                                      : 'T',
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.w800,
                                                    color: AppColors.chipText(
                                                        context),
                                                  ),
                                                )
                                              : null,
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 13.5,
                                            color: AppColors.titleText(context),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          spec,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: AppColors.subText(context),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  const SliverToBoxAdapter(child: SizedBox(height: 120)),
              ],
            ),
          ),

          // Quick Help Floating Menu
          if (_showQuickHelp)
            Positioned(
              right: 16,
              bottom: 136,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _quickActionPill(
                    Icons.auto_awesome_rounded,
                    'Ask AI Doubt',
                    () {
                      setState(() => _showQuickHelp = false);
                      Navigator.of(context).pushNamed(AppRouter.aiDoubts);
                    },
                  ),
                  const SizedBox(height: 8),
                  _quickActionPill(
                    Icons.help_outline_rounded,
                    'Ask a Teacher Doubt',
                    () {
                      setState(() => _showQuickHelp = false);
                      Navigator.of(context).pushNamed(AppRouter.doubts);
                    },
                  ),
                  const SizedBox(height: 8),
                  _quickActionPill(
                    Icons.support_agent_rounded,
                    'Talk to Counsellor',
                    () {
                      setState(() => _showQuickHelp = false);
                      Navigator.of(context).pushNamed(AppRouter.support);
                    },
                  ),
                ],
              ),
            ),

          // Compact Floating + Button tucked neatly above bottom promo bar
          Positioned(
            right: 14,
            bottom: 78,
            child: FloatingActionButton.small(
              backgroundColor: AppColors.royalBlue,
              foregroundColor: Colors.white,
              elevation: 4,
              onPressed: () =>
                  setState(() => _showQuickHelp = !_showQuickHelp),
              child: Icon(_showQuickHelp ? Icons.close_rounded : Icons.add),
            ),
          ),
        ],
      ),
      // Sticky Bottom Promo Bar (Unacademy emerald green style)
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: const BoxDecoration(
          gradient: AppColors.emeraldGradient,
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Simple Checkout · Easy EMI & Wallet',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                    Text(
                      'UPI · Cards · NetBanking · 18% GST Invoice',
                      style: TextStyle(
                        color: Color(0xFFD1FAE5),
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed: () =>
                    Navigator.of(context).pushNamed(AppRouter.wallet),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF065F46),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  'My Wallet',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _goalChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.royalBlue : AppColors.card(context),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected
                  ? AppColors.royalBlue
                  : AppColors.cardOutline(context),
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppColors.titleText(context),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _dotIndicators(int count, int activeIndex) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (i) {
        final active = i == activeIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: active ? 18 : 6,
          height: 6,
          decoration: BoxDecoration(
            color: active
                ? AppColors.royalBlue
                : AppColors.subText(context).withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(6),
          ),
        );
      }),
    );
  }

  Widget _buildSlidingBatchCard(
    BuildContext context,
    Map<String, dynamic> course,
    bool isDark,
  ) {
    final title = (course['title'] ?? 'Saampark Batch').toString();
    final shortDesc = (course['shortDescription'] ?? '').toString();
    final language = (course['language'] ?? 'English').toString();
    final level = (course['level'] ?? 'ALL LEVELS').toString();
    final thumbUrl = PublicStoreApi.resolveImageUrl(course['thumbnailUrl']);
    final basePrice = _toDouble(course['basePrice']);
    final plans = course['paymentPlansSummary'] is Map
        ? Map<String, dynamic>.from(course['paymentPlansSummary'] as Map)
        : const <String, dynamic>{};
    final hasEmi = plans['hasInstallmentPlan'] == true;
    final startingAmt = _toDouble(plans['startingFromAmount']);
    final stats = course['stats'] is Map
        ? Map<String, dynamic>.from(course['stats'] as Map)
        : const <String, dynamic>{};
    final teachers = course['teachers'] is List
        ? (course['teachers'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : <Map<String, dynamic>>[];
    final teacherName = teachers.isNotEmpty
        ? (teachers.first['fullName'] ?? '').toString()
        : '';

    return Container(
      decoration: BoxDecoration(
        color: AppColors.card(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardOutline(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              SizedBox(
                height: 148,
                width: double.infinity,
                child: thumbUrl != null
                    ? Image.network(
                        thumbUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _bannerFallback(title),
                      )
                    : _bannerFallback(title),
              ),
              if (hasEmi)
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.emeraldAccent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'EMI AVAILABLE',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _tagChip(context, language),
                      _tagChip(context, level),
                      if ((stats['lessonCount'] ?? 0) > 0)
                        _tagChip(context, '${stats['lessonCount']} Lessons'),
                    ],
                  ),
                  const SizedBox(height: 9),
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.titleText(context),
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    teacherName.isNotEmpty ? 'By $teacherName' : shortDesc,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.subText(context),
                    ),
                  ),
                  const Spacer(),
                  const Divider(height: 1),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        startingAmt > 0 && hasEmi
                            ? '₹${startingAmt.toStringAsFixed(0)}/inst'
                            : '₹${basePrice.toStringAsFixed(0)}',
                        style: TextStyle(
                          fontSize: 18.5,
                          fontWeight: FontWeight.w900,
                          color: AppColors.titleText(context),
                        ),
                      ),
                      const SizedBox(width: 6),
                      if (hasEmi && basePrice > startingAmt)
                        Text(
                          'Full ₹${basePrice.toStringAsFixed(0)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.subText(context),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color:
                              AppColors.emeraldAccent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'incl. 18% GST',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.emeraldAccent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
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
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(11),
                            ),
                          ),
                          child: const Text(
                            'Buy now',
                            style: TextStyle(fontWeight: FontWeight.w800),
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
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(11),
                            ),
                          ),
                          child: const Text(
                            'View details',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: GestureDetector(
                      onTap: () =>
                          Navigator.of(context).pushNamed(AppRouter.support),
                      child: Text.rich(
                        TextSpan(
                          text: 'Have questions? ',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.subText(context),
                          ),
                          children: const [
                            TextSpan(
                              text: 'Talk to counsellor',
                              style: TextStyle(
                                color: AppColors.royalBlue,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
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

  Widget _bannerFallback(String title) {
    return Container(
      decoration: const BoxDecoration(gradient: AppColors.primaryGradient),
      padding: const EdgeInsets.all(16),
      alignment: Alignment.bottomLeft,
      child: Text(
        title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 16.5,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _tagChip(BuildContext context, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: AppColors.chipBg(context),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: AppColors.chipText(context),
        ),
      ),
    );
  }

  Widget _quickActionPill(IconData icon, String label, VoidCallback onTap) {
    return Material(
      color: AppColors.card(context),
      elevation: 4,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.cardOutline(context)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: AppColors.royalBlue),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: AppColors.titleText(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _subjectIconFor(String subj) {
    final s = subj.toLowerCase();
    if (s.contains('math')) return Icons.calculate_rounded;
    if (s.contains('phys')) return Icons.bolt_rounded;
    if (s.contains('chem')) return Icons.science_rounded;
    if (s.contains('bio') || s.contains('life') || s.contains('neet') || s.contains('jenpas')) {
      return Icons.biotech_rounded;
    }
    if (s.contains('python') || s.contains('web') || s.contains('comp') || s.contains('ai')) {
      return Icons.code_rounded;
    }
    if (s.contains('tally') || s.contains('excel') || s.contains('office') || s.contains('bank')) {
      return Icons.account_balance_rounded;
    }
    if (s.contains('eng') || s.contains('beng') || s.contains('sanskrit') || s.contains('junior') || s.contains('senior')) {
      return Icons.record_voice_over_rounded;
    }
    if (s.contains('geo') || s.contains('hist') || s.contains('pol')) {
      return Icons.public_rounded;
    }
    if (s.contains('jee') || s.contains('ssc') || s.contains('tet') || s.contains('police') || s.contains('group')) {
      return Icons.quiz_rounded;
    }
    return Icons.menu_book_rounded;
  }
}
