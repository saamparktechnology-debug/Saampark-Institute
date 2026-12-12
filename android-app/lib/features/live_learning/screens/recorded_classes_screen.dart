import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localization.dart';
import '../../../core/services/student_portal_api.dart';

class RecordedClassesScreen extends StatefulWidget {
  const RecordedClassesScreen({super.key, this.onThemeModeChanged});

  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  State<RecordedClassesScreen> createState() => _RecordedClassesScreenState();
}

class _RecordedClassesScreenState extends State<RecordedClassesScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _recordings = const [];

  @override
  void initState() {
    super.initState();
    _loadRecordings();
  }

  Future<void> _loadRecordings() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await StudentPortalApi.fetchRouteData('/recorded-classes');
      if (!mounted) return;
      setState(() => _recordings = list);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = StudentPortalApi.errorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _watchRecording(Map<String, dynamic> rec) async {
    final ytId = (rec['youtubeVideoId'] ?? '').toString();
    final safeUrl = (rec['safeEmbedUrl'] ?? '').toString();
    final url = ytId.isNotEmpty
        ? 'https://www.youtube.com/watch?v=$ytId'
        : safeUrl;
    if (url.isEmpty) return;
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  Future<void> _markCompleted(Map<String, dynamic> rec) async {
    final id = (rec['id'] ?? '').toString();
    final dur = rec['durationSeconds'] is num
        ? (rec['durationSeconds'] as num).toInt()
        : 600;
    try {
      await StudentPortalApi.saveRecordingProgress(
        recordingId: id,
        lastPositionSeconds: dur,
        watchedSeconds: dur,
        completed: true,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.t('Watch progress marked as completed!')),
          backgroundColor: AppColors.walletPillBg,
        ),
      );
      _loadRecordings();
    } catch (e) {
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
    return Scaffold(
      backgroundColor: AppColors.scaffold(context),
      appBar: AppBar(
        title: Text(context.t('Recorded Classes')),
        backgroundColor: AppColors.navyPrimary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadRecordings,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : RefreshIndicator(
                  onRefresh: _loadRecordings,
                  child: _recordings.isEmpty
                      ? ListView(
                          padding: const EdgeInsets.all(24),
                          children: [
                            Container(
                              padding: const EdgeInsets.all(28),
                              decoration: BoxDecoration(
                                color: AppColors.card(context),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Text(
                                'No recorded classes published yet.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: AppColors.subText(context)),
                              ),
                            ),
                          ],
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _recordings.length,
                          itemBuilder: (ctx, i) {
                            final r = _recordings[i];
                            final title = (r['title'] ?? 'Class Recording').toString();
                            final course = (r['courseTitle'] ?? r['courseCode'] ?? '').toString();
                            final durMin = ((r['durationSeconds'] is num
                                        ? (r['durationSeconds'] as num).toInt()
                                        : 0) /
                                    60)
                                .round();
                            final progress = r['myWatchProgress'] is Map
                                ? Map<String, dynamic>.from(r['myWatchProgress'] as Map)
                                : null;
                            final completed = progress?['completed'] == true;
                            final pct = progress?['completionPercent'] ?? 0;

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
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: AppColors.tilePurpleBg,
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: const Icon(
                                          Icons.play_circle_fill_rounded,
                                          color: AppColors.referralPillBg,
                                          size: 26,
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
                                                fontSize: 15,
                                                fontWeight: FontWeight.w800,
                                                color: AppColors.titleText(context),
                                              ),
                                            ),
                                            Text(
                                              '$course${durMin > 0 ? ' · $durMin min' : ''} · $pct% watched',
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
                                  const SizedBox(height: 12),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      if (!completed)
                                        TextButton(
                                          onPressed: () => _markCompleted(r),
                                          child: Text(context.t('Mark Watched')),
                                        ),
                                      const SizedBox(width: 8),
                                      ElevatedButton.icon(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.navyPrimary,
                                          foregroundColor: Colors.white,
                                        ),
                                        onPressed: () => _watchRecording(r),
                                        icon: const Icon(Icons.play_arrow_rounded, size: 18),
                                        label: Text(context.t('Watch Video')),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
    );
  }
}
