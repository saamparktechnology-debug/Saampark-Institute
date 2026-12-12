import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localization.dart';
import '../../../core/services/student_portal_api.dart';

class LiveClassesScreen extends StatefulWidget {
  const LiveClassesScreen({super.key, this.onThemeModeChanged});

  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  State<LiveClassesScreen> createState() => _LiveClassesScreenState();
}

class _LiveClassesScreenState extends State<LiveClassesScreen> {
  bool _loading = true;
  String? _error;
  String _filter = 'ALL';
  String? _joiningId;
  List<Map<String, dynamic>> _classes = const [];

  @override
  void initState() {
    super.initState();
    _loadClasses();
  }

  Future<void> _loadClasses() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await StudentPortalApi.fetchRouteData('/live-classes');
      if (!mounted) return;
      setState(() => _classes = list);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = StudentPortalApi.errorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _joinClass(Map<String, dynamic> item) async {
    final id = (item['id'] ?? '').toString();
    if (id.isEmpty) return;
    setState(() => _joiningId = id);
    try {
      final ticket = await StudentPortalApi.getLiveClassJoinToken(id);
      String joinUrl = (ticket['embedUrl'] ??
              ticket['youtubeEmbedUrl'] ??
              '')
          .toString();
      if (joinUrl.isEmpty) {
        final domain = (ticket['jitsiDomain'] ?? 'meet.jit.si').toString();
        final room = (ticket['jitsiRoomName'] ?? ticket['providerRoomId'] ?? '').toString();
        if (room.isNotEmpty) {
          joinUrl = 'https://$domain/$room';
        }
      }
      if (joinUrl.isEmpty) {
        _snack('Live room link is not ready yet.', isError: true);
        return;
      }
      final ok = await launchUrl(
        Uri.parse(joinUrl),
        mode: LaunchMode.externalApplication,
      );
      if (!ok) _snack('Could not launch live class URL.', isError: true);
    } catch (e) {
      _snack(StudentPortalApi.errorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _joiningId = null);
    }
  }

  void _snack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? AppColors.badgeRed : AppColors.navyPrimary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _classes.where((c) {
      if (_filter == 'ALL') return true;
      return (c['status'] ?? '').toString().toUpperCase() == _filter;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.scaffold(context),
      appBar: AppBar(
        title: Text(context.t('Live Classes')),
        backgroundColor: AppColors.navyPrimary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadClasses,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['ALL', 'LIVE', 'SCHEDULED', 'ENDED'].map((f) {
                  final active = _filter == f;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(context.t(f)),
                      selected: active,
                      selectedColor: AppColors.navyPrimary,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: active ? Colors.white : AppColors.titleText(context),
                      ),
                      onSelected: (_) => setState(() => _filter = f),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Text(_error!))
                    : RefreshIndicator(
                        onRefresh: _loadClasses,
                        child: filtered.isEmpty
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
                                      'No live classes found in "$_filter".',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(color: AppColors.subText(context)),
                                    ),
                                  ),
                                ],
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.all(16),
                                itemCount: filtered.length,
                                itemBuilder: (ctx, i) {
                                  final c = filtered[i];
                                  final id = (c['id'] ?? '').toString();
                                  final title = (c['title'] ?? 'Live Class').toString();
                                  final course = (c['courseTitle'] ?? c['courseCode'] ?? '').toString();
                                  final teacher = (c['teacherName'] ?? '').toString();
                                  final status = (c['status'] ?? 'SCHEDULED').toString().toUpperCase();
                                  final start = (c['scheduledStartAt'] ?? '').toString().replaceFirst('T', ' ');
                                  final isLive = status == 'LIVE';
                                  final canJoin = status == 'LIVE' || status == 'SCHEDULED';

                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 12),
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: AppColors.card(context),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: isLive
                                            ? AppColors.badgeRed
                                            : AppColors.cardOutline(context),
                                        width: isLive ? 1.5 : 1,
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
                                                horizontal: 10,
                                                vertical: 4,
                                              ),
                                              decoration: BoxDecoration(
                                                color: isLive
                                                    ? AppColors.badgeRed
                                                    : AppColors.softBlueBg,
                                                borderRadius: BorderRadius.circular(12),
                                              ),
                                              child: Text(
                                                status,
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: isLive
                                                      ? Colors.white
                                                      : AppColors.navyPrimary,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '$course${teacher.isNotEmpty ? ' · $teacher' : ''}',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: AppColors.subText(context),
                                          ),
                                        ),
                                        if (start.isNotEmpty) ...[
                                          const SizedBox(height: 4),
                                          Text(
                                            'Starts: ${start.length > 16 ? start.substring(0, 16) : start}',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: AppColors.subText(context),
                                            ),
                                          ),
                                        ],
                                        if (canJoin) ...[
                                          const SizedBox(height: 12),
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.end,
                                            children: [
                                              ElevatedButton.icon(
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: isLive
                                                      ? AppColors.badgeRed
                                                      : AppColors.navyPrimary,
                                                  foregroundColor: Colors.white,
                                                ),
                                                onPressed: _joiningId == id
                                                    ? null
                                                    : () => _joinClass(c),
                                                icon: const Icon(Icons.videocam_rounded, size: 18),
                                                label: Text(
                                                  _joiningId == id
                                                      ? context.t('Joining...')
                                                      : (isLive ? context.t('Join Live Now') : context.t('Join Room')),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ],
                                    ),
                                  );
                                },
                              ),
                      ),
          ),
        ],
      ),
    );
  }
}
