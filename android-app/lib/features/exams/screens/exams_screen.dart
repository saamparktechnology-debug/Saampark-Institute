import 'dart:async';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localization.dart';
import '../../../core/services/student_portal_api.dart';

class ExamsScreen extends StatefulWidget {
  const ExamsScreen({super.key, this.onThemeModeChanged});

  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  State<ExamsScreen> createState() => _ExamsScreenState();
}

class _ExamsScreenState extends State<ExamsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();

  bool _loading = true;
  String? _error;
  bool _showMyTests = false;
  String _selectedCategory = 'ALL';
  String _searchQuery = '';
  List<Map<String, dynamic>> _exams = const [];

  @override
  void initState() {
    super.initState();
    _loadExams();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadExams() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await StudentPortalApi.fetchRouteData('/exams');
      if (!mounted) return;
      setState(() => _exams = list);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = StudentPortalApi.errorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _startExam(Map<String, dynamic> exam) async {
    final submitted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _CbtExamRunnerScreen(exam: exam),
      ),
    );
    if (submitted == true) {
      _loadExams();
    }
  }

  String _classifyExam(Map<String, dynamic> ex) {
    final status = (ex['status'] ?? '').toString().toUpperCase();
    final title = (ex['title'] ?? '').toString().toUpperCase();
    final type = (ex['type'] ?? ex['examType'] ?? '').toString().toUpperCase();
    if (status.contains('LIVE') ||
        status.contains('ACTIVE') ||
        status.contains('ONGOING')) {
      return 'ONGOING';
    }
    if (status.contains('SCHEDULED') || status.contains('UPCOMING')) {
      return 'UPCOMING';
    }
    if (title.contains('PYQ') ||
        title.contains('PREVIOUS') ||
        type.contains('PYQ')) {
      return 'PYQ';
    }
    if (status.contains('COMPLETED') ||
        status.contains('ENDED') ||
        status.contains('PAST')) {
      return 'PAST';
    }
    if (type.contains('SERIES') ||
        title.contains('SERIES') ||
        title.contains('MOCK')) {
      return 'SERIES';
    }
    return 'EDUCATOR';
  }

  int _countFor(String key) =>
      _exams.where((e) => _classifyExam(e) == key).length;

  List<Map<String, dynamic>> get _filteredExams {
    return _exams.where((ex) {
      if (_showMyTests) {
        final attempted = ex['attempted'] == true ||
            ex['attemptStatus'] != null ||
            ex['score'] != null ||
            (ex['attempts'] is List && (ex['attempts'] as List).isNotEmpty);
        if (!attempted) return false;
      }
      if (_selectedCategory != 'ALL' && _classifyExam(ex) != _selectedCategory) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final t = (ex['title'] ?? '').toString().toLowerCase();
        final sub = (ex['subject'] ?? ex['courseTitle'] ?? '')
            .toString()
            .toLowerCase();
        if (!t.contains(q) && !sub.contains(q)) return false;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final filtered = _filteredExams;

    return Scaffold(
      backgroundColor: AppColors.scaffold(context),
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.surface : AppColors.headerNavy,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Saampark',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
            ),
            Text(
              context.t('Tests & Practice Hub'),
              style: const TextStyle(
                fontSize: 11.5,
                color: Color(0xFFCBD5E1),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: context.t('Results'),
            onPressed: () =>
                Navigator.of(context).pushNamed(AppRouter.examResults),
            icon: const Icon(Icons.bar_chart_rounded),
          ),
          IconButton(
            tooltip: context.t('Notifications'),
            onPressed: () =>
                Navigator.of(context).pushNamed(AppRouter.notifications),
            icon: const Icon(Icons.notifications_outlined),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadExams,
        color: AppColors.royalBlue,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            // All Tests / My Tests Pill Switcher (Screen 4 style)
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.card(context),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: AppColors.cardOutline(context)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _pillToggle('All Tests', !_showMyTests, () {
                      setState(() => _showMyTests = false);
                    }),
                  ),
                  Expanded(
                    child: _pillToggle('My Tests', _showMyTests, () {
                      setState(() => _showMyTests = true);
                    }),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // High-Contrast Search Input (Bright white typing in Dark Mode)
            Container(
              decoration: BoxDecoration(
                color: AppColors.inputFill(context),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.cardOutline(context)),
              ),
              child: TextField(
                controller: _searchCtrl,
                cursorColor:
                    isDark ? const Color(0xFF38BDF8) : AppColors.royalBlue,
                style: TextStyle(
                  color: AppColors.titleText(context),
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                ),
                decoration: InputDecoration(
                  hintText: 'Search tests, JEE/NEET mocks, PYQs...',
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
                            color: AppColors.subText(context),
                          ),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : Icon(
                          Icons.tune_rounded,
                          size: 19,
                          color: AppColors.subText(context),
                        ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onChanged: (v) => setState(() => _searchQuery = v.trim()),
              ),
            ),
            const SizedBox(height: 18),

            // BROWSE Header
            Row(
              children: [
                Text(
                  'BROWSE',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                    color: AppColors.subText(context),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Divider(color: AppColors.cardOutline(context)),
                ),
                const SizedBox(width: 10),
                if (_selectedCategory != 'ALL')
                  GestureDetector(
                    onTap: () => setState(() => _selectedCategory = 'ALL'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.royalBlue.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Text(
                        'Show All',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.royalBlue,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // 6-Card 2-Column Grid (Exact Screen 4 layout)
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.06,
              children: [
                _browseCard(
                  keyName: 'UPCOMING',
                  icon: Icons.event_available_rounded,
                  iconColor: const Color(0xFF38BDF8),
                  pillColor: const Color(0xFF059669),
                  title: 'Upcoming',
                  subtitle: 'Going live soon. Set reminder',
                  countLabel: '${_countFor('UPCOMING')} tests',
                ),
                _browseCard(
                  keyName: 'ONGOING',
                  icon: Icons.sensors_rounded,
                  iconColor: const Color(0xFFEF4444),
                  pillColor: const Color(0xFF10B981),
                  title: 'Ongoing',
                  subtitle: 'Live right now. Attempt now',
                  countLabel: '${_countFor('ONGOING')} tests live',
                ),
                _browseCard(
                  keyName: 'PYQ',
                  icon: Icons.description_rounded,
                  iconColor: const Color(0xFF3B82F6),
                  pillColor: const Color(0xFF2563EB),
                  title: 'Previous Year Tests',
                  subtitle: 'Real past exam papers',
                  countLabel: '${_countFor('PYQ')} tests',
                ),
                _browseCard(
                  keyName: 'PAST',
                  icon: Icons.history_rounded,
                  iconColor: const Color(0xFFA855F7),
                  pillColor: const Color(0xFF7C3AED),
                  title: 'Past Tests',
                  subtitle: 'Attempt anytime at your pace',
                  countLabel: '${_countFor('PAST')} tests',
                ),
                _browseCard(
                  keyName: 'EDUCATOR',
                  icon: Icons.school_rounded,
                  iconColor: const Color(0xFF10B981),
                  pillColor: const Color(0xFF0D9488),
                  title: 'Educator Tests',
                  subtitle: 'Handpicked by top educators',
                  countLabel: '${_countFor('EDUCATOR')} tests',
                ),
                _browseCard(
                  keyName: 'SERIES',
                  icon: Icons.emoji_events_rounded,
                  iconColor: const Color(0xFFF59E0B),
                  pillColor: const Color(0xFF2563EB),
                  title: 'Test Series',
                  subtitle: 'Structured full-length series',
                  countLabel: '${_countFor('SERIES')} tests',
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Live Exam Cards Section
            Text(
              _selectedCategory == 'ALL'
                  ? 'Available Exams (${filtered.length})'
                  : '$_selectedCategory Tests (${filtered.length})',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.titleText(context),
              ),
            ),
            const SizedBox(height: 10),

            if (_loading)
              const Padding(
                padding: EdgeInsets.all(28),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.card(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.cardOutline(context)),
                ),
                child: Column(
                  children: [
                    Text(
                      _error!,
                      style: TextStyle(color: AppColors.subText(context)),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: _loadExams,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              )
            else if (filtered.isEmpty)
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppColors.card(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.cardOutline(context)),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.quiz_outlined,
                      size: 40,
                      color: AppColors.subText(context),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'No tests in this category yet',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.titleText(context),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Enroll in a batch from the Store to unlock live CBT tests & mock series.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.subText(context),
                      ),
                    ),
                  ],
                ),
              )
            else
              ...filtered.map((ex) {
                final title = (ex['title'] ?? 'CBT Exam').toString();
                final status = (ex['status'] ?? 'ACTIVE').toString();
                final dur = ex['durationMinutes'] ?? ex['duration'] ?? 60;
                final totalMarks = ex['totalMarks'] ?? 100;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.card(context),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.cardOutline(context)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.royalBlue.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.quiz_rounded,
                          color: AppColors.royalBlue,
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
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                                color: AppColors.titleText(context),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '$status · $dur min · $totalMarks marks',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.subText(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () => _startExam(ex),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.royalBlue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Start',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
      // Sticky Purple-Blue Gradient Promo Bar (Screen 4 bottom)
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF2563EB), Color(0xFF6D28D9)],
          ),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Unlock all batches & mock test series',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () =>
                    Navigator.of(context).pushNamed(AppRouter.publicStore),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.navyPrimary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  'Explore Store',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pillToggle(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active ? AppColors.royalBlue : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 13.5,
            color: active ? Colors.white : AppColors.subText(context),
          ),
        ),
      ),
    );
  }

  Widget _browseCard({
    required String keyName,
    required IconData icon,
    required Color iconColor,
    required Color pillColor,
    required String title,
    required String subtitle,
    required String countLabel,
  }) {
    final selected = _selectedCategory == keyName;
    return GestureDetector(
      onTap: () => setState(
        () => _selectedCategory = selected ? 'ALL' : keyName,
      ),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.card(context),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? AppColors.royalBlue
                : AppColors.cardOutline(context),
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: iconColor.withValues(alpha: 0.35)),
              ),
              child: Icon(icon, size: 20, color: iconColor),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 14,
                color: AppColors.titleText(context),
              ),
            ),
            const SizedBox(height: 3),
            Expanded(
              child: Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  color: AppColors.subText(context),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: pillColor,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                countLabel,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CbtExamRunnerScreen extends StatefulWidget {
  const _CbtExamRunnerScreen({required this.exam});

  final Map<String, dynamic> exam;

  @override
  State<_CbtExamRunnerScreen> createState() => _CbtExamRunnerScreenState();
}

class _CbtExamRunnerScreenState extends State<_CbtExamRunnerScreen> {
  final Map<String, String> _answers = {};
  Timer? _timer;
  int _remainingSec = 1800;
  int _currentIndex = 0;
  bool _submitting = false;

  List<Map<String, dynamic>> get _questions {
    final raw = widget.exam['questions'];
    if (raw is List) {
      return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return const [];
  }

  @override
  void initState() {
    super.initState();
    final dur = widget.exam['durationSeconds'];
    _remainingSec = dur is num ? dur.toInt() : 1800;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_remainingSec <= 1) {
        t.cancel();
        _submitAttempt(autoSubmitted: true);
      } else if (mounted) {
        setState(() => _remainingSec--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatTimer(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _saveProgress() async {
    try {
      await StudentPortalApi.saveExamProgress(
        examId: widget.exam['id'].toString(),
        answers: _answers,
        remainingSeconds: _remainingSec,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('Progress saved to server.'))),
      );
    } catch (_) {}
  }

  Future<void> _submitAttempt({bool autoSubmitted = false}) async {
    if (_submitting) return;
    setState(() => _submitting = true);
    _timer?.cancel();
    try {
      await StudentPortalApi.submitExamAttempt(
        examId: widget.exam['id'].toString(),
        answers: _answers,
        autoSubmittedByProctor: autoSubmitted,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.t('Exam submitted successfully!')),
          backgroundColor: AppColors.walletPillBg,
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      setState(() => _submitting = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(StudentPortalApi.errorMessage(e)),
          backgroundColor: AppColors.badgeRed,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final qs = _questions;
    if (qs.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(context.t('CBT Exam'))),
        body: Center(child: Text(context.t('No questions in this exam.'))),
      );
    }
    final q = qs[_currentIndex];
    final qId = q['id'].toString();
    final qType = (q['questionType'] ?? 'MCQ_SINGLE').toString();
    final options = q['options'] is List
        ? (q['options'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : const <Map<String, dynamic>>[];

    return Scaffold(
      backgroundColor: AppColors.scaffold(context),
      appBar: AppBar(
        title: Text((widget.exam['title'] ?? 'CBT Exam').toString()),
        backgroundColor: AppColors.navyPrimary,
        foregroundColor: Colors.white,
        actions: [
          Center(
            child: Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: _remainingSec < 120
                    ? AppColors.badgeRed
                    : Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _formatTimer(_remainingSec),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  'Question ${_currentIndex + 1} of ${qs.length}',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.subText(context),
                  ),
                ),
                const Spacer(),
                Text(
                  '${q['marks'] ?? 1} Marks',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.royalBlue,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: SingleChildScrollView(
                child: Container(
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
                        (q['prompt'] ?? '').toString(),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.titleText(context),
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (qType == 'SHORT_ANSWER' || options.isEmpty)
                        TextFormField(
                          key: ValueKey(qId),
                          initialValue: _answers[qId] ?? '',
                          maxLines: 4,
                          onChanged: (v) => _answers[qId] = v,
                          decoration: InputDecoration(
                            hintText: context.t('Type your answer here...'),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        )
                      else
                        ...options.map((opt) {
                          final optId = opt['id'].toString();
                          final selected = _answers[qId] == optId;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => setState(() => _answers[qId] = optId),
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? AppColors.softBlueBg
                                      : AppColors.scaffold(context),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: selected
                                        ? AppColors.royalBlue
                                        : AppColors.cardOutline(context),
                                    width: selected ? 1.8 : 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      selected
                                          ? Icons.radio_button_checked_rounded
                                          : Icons.radio_button_off_rounded,
                                      color: selected
                                          ? AppColors.royalBlue
                                          : AppColors.subText(context),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        (opt['text'] ?? '').toString(),
                                        style: TextStyle(
                                          fontWeight: selected
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          color: AppColors.titleText(context),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                if (_currentIndex > 0)
                  OutlinedButton(
                    onPressed: () => setState(() => _currentIndex--),
                    child: Text(context.t('Previous')),
                  ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: _saveProgress,
                  child: Text(context.t('Save')),
                ),
                const Spacer(),
                if (_currentIndex < qs.length - 1)
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.navyPrimary,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => setState(() => _currentIndex++),
                    child: Text(context.t('Next')),
                  )
                else
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.walletPillBg,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: _submitting ? null : () => _submitAttempt(),
                    child: _submitting
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(context.t('Submit Exam')),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
