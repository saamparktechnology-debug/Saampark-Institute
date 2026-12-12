import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localization.dart';
import '../../../core/services/student_portal_api.dart';

class ExamResultsScreen extends StatefulWidget {
  const ExamResultsScreen({super.key, this.onThemeModeChanged});

  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  State<ExamResultsScreen> createState() => _ExamResultsScreenState();
}

class _ExamResultsScreenState extends State<ExamResultsScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _analytics = const {};
  Map<String, dynamic> _examPerf = const {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        StudentPortalApi.getStudentPerformanceAnalytics()
            .catchError((_) => const <String, dynamic>{}),
        StudentPortalApi.getExamPerformance()
            .catchError((_) => const <String, dynamic>{}),
      ]);
      if (!mounted) return;
      setState(() {
        _analytics = results[0];
        _examPerf = results[1];
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = StudentPortalApi.errorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final kpis = _analytics['kpis'] is Map
        ? Map<String, dynamic>.from(_analytics['kpis'] as Map)
        : const <String, dynamic>{};
    final examTrend = _analytics['examTrend'] is List
        ? (_analytics['examTrend'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : const <Map<String, dynamic>>[];
    final courseCards = _examPerf['courseProgressCards'] is List
        ? (_examPerf['courseProgressCards'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : const <Map<String, dynamic>>[];
    final weakAreas = _analytics['weakAreas'] is List
        ? (_analytics['weakAreas'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : const <Map<String, dynamic>>[];

    return Scaffold(
      backgroundColor: AppColors.scaffold(context),
      appBar: AppBar(
        title: Text(context.t('Performance & Results')),
        backgroundColor: AppColors.navyPrimary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadData,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : RefreshIndicator(
                  onRefresh: _loadData,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 1.55,
                        children: [
                          _kpiCard(
                            context,
                            context.t('Overall Score'),
                            '${kpis['overallScorePercent'] ?? 0}%',
                            AppColors.royalBlue,
                          ),
                          _kpiCard(
                            context,
                            context.t('Attendance'),
                            '${kpis['attendancePercent'] ?? 0}%',
                            AppColors.walletPillBg,
                          ),
                          _kpiCard(
                            context,
                            context.t('Exam Average'),
                            '${kpis['examAveragePercent'] ?? 0}%',
                            AppColors.referralPillBg,
                          ),
                          _kpiCard(
                            context,
                            context.t('Assignments'),
                            '${kpis['assignmentCompletionPercent'] ?? 0}%',
                            AppColors.orange,
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      if (courseCards.isNotEmpty) ...[
                        Text(
                          'Course Eligibility & Progress',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.titleText(context),
                          ),
                        ),
                        const SizedBox(height: 10),
                        ...courseCards.map((c) {
                          final eligible = c['eligibleForCertificate'] == true;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.card(context),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.cardOutline(context)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        (c['courseTitle'] ?? 'Course').toString(),
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.titleText(context),
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: eligible
                                            ? AppColors.tileGreenBg
                                            : AppColors.tileOrangeBg,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        eligible ? context.t('Cert Eligible') : context.t('In Progress'),
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: eligible
                                              ? AppColors.walletPillBg
                                              : AppColors.orange,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Attendance: ${c['attendancePercent']}%  ·  Best Exam: ${c['bestExamPercent']}%  ·  Assignment Avg: ${c['assignmentAvgPercent']}%',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.subText(context),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                        const SizedBox(height: 14),
                      ],
                      Text(
                        'Recent Exam Results',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.titleText(context),
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (examTrend.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppColors.card(context),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            'No evaluated exam attempts yet.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.subText(context)),
                          ),
                        )
                      else
                        ...examTrend.map((e) {
                          final passed = e['passed'] == true;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.card(context),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.cardOutline(context)),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        (e['examTitle'] ?? 'Exam').toString(),
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.titleText(context),
                                        ),
                                      ),
                                      Text(
                                        '${e['courseCode'] ?? ''}  ·  Score: ${e['score']}/${e['totalMarks']}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.subText(context),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '${e['percentage']}%',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: passed
                                        ? AppColors.walletPillBg
                                        : AppColors.badgeRed,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      if (weakAreas.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Text(
                          'Focus Areas & Recommendations',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.titleText(context),
                          ),
                        ),
                        const SizedBox(height: 10),
                        ...weakAreas.map((w) => Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: AppColors.tileOrangeBg,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${w['label']} (${w['courseCode']})',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.orange,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    (w['recommendation'] ?? '').toString(),
                                    style: const TextStyle(fontSize: 12.5),
                                  ),
                                ],
                              ),
                            )),
                      ],
                    ],
                  ),
                ),
    );
  }

  Widget _kpiCard(BuildContext context, String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardOutline(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.subText(context),
            ),
          ),
        ],
      ),
    );
  }
}
