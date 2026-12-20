import 'package:material_ui/material_ui.dart';

import '../../../app/app_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localization.dart';
import '../../../core/services/student_portal_api.dart';
import '../../../shared/widgets/app_drawer.dart';
import '../../../shared/widgets/saampark_ui_kit.dart';

class TeacherDoubtsScreen extends StatefulWidget {
  const TeacherDoubtsScreen({super.key, this.onThemeModeChanged});

  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  State<TeacherDoubtsScreen> createState() => _TeacherDoubtsScreenState();
}

class _TeacherDoubtsScreenState extends State<TeacherDoubtsScreen> {
  static const List<String> _statuses = [
    'ALL',
    'PENDING',
    'ASSIGNED',
    'IN_PROGRESS',
    'ANSWERED',
    'RESOLVED',
  ];

  String _selectedStatus = 'ALL';
  bool _loading = true;
  List<Map<String, dynamic>> _doubts = const [];
  List<Map<String, dynamic>> _courses = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        StudentPortalApi.listTeacherDoubts(status: _selectedStatus),
        StudentPortalApi.fetchRouteData('/enrollments'),
      ]);
      if (!mounted) return;
      setState(() {
        _doubts = results[0];
        _courses = results[1];
      });
    } catch (_) {
      // keep existing state
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Color _statusColor(String status) {
    switch (status.toUpperCase()) {
      case 'PENDING':
        return AppColors.orange;
      case 'ASSIGNED':
      case 'IN_PROGRESS':
        return AppColors.royalBlue;
      case 'ANSWERED':
      case 'RESOLVED':
        return AppColors.walletPillBg;
      default:
        return AppColors.scheduledText;
    }
  }

  void _openAskDoubtSheet() {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String? selectedCourseId = _courses.isNotEmpty
        ? (_courses.first['courseId'] ??
                (_courses.first['course'] is Map
                    ? _courses.first['course']['id']
                    : _courses.first['id']) ??
                '')
            .toString()
        : null;
    bool busy = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Ask a Teacher Doubt',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.titleText(ctx),
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (_courses.isNotEmpty) ...[
                    DropdownButtonFormField<String>(
                      initialValue: selectedCourseId,
                      decoration: InputDecoration(labelText: context.t('Course')),
                      items: _courses.map((e) {
                        final cid = (e['courseId'] ??
                                (e['course'] is Map ? e['course']['id'] : e['id']) ??
                                '')
                            .toString();
                        final cTitle = (e['course'] is Map
                                ? e['course']['title']
                                : e['title'] ?? 'Enrolled Course')
                            .toString();
                        return DropdownMenuItem(value: cid, child: Text(cTitle));
                      }).toList(),
                      onChanged: (v) => setSheetState(() => selectedCourseId = v),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextField(
                    controller: titleCtrl,
                    decoration: InputDecoration(
                      labelText: context.t('Doubt Title'),
                      hintText: 'e.g. Recursion base case confusion',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descCtrl,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: context.t('Describe your question'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: busy
                        ? null
                        : () async {
                            if (selectedCourseId == null ||
                                titleCtrl.text.trim().isEmpty ||
                                descCtrl.text.trim().isEmpty) {
                              return;
                            }
                            setSheetState(() => busy = true);
                            try {
                              await StudentPortalApi.createTeacherDoubt(
                                courseId: selectedCourseId!,
                                title: titleCtrl.text,
                                description: descCtrl.text,
                              );
                              if (!ctx.mounted) return;
                              Navigator.of(ctx).pop();
                              _load();
                            } catch (e) {
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    StudentPortalApi.errorMessage(e),
                                  ),
                                ),
                              );
                            } finally {
                              setSheetState(() => busy = false);
                            }
                          },
                    child: Text(busy ? 'Submitting...' : 'Submit Doubt'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _openConversationSheet(Map<String, dynamic> doubt) {
    final replyCtrl = TextEditingController();
    final doubtId = (doubt['id'] ?? '').toString();
    final messages = (doubt['messages'] is List)
        ? (doubt['messages'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : <Map<String, dynamic>>[];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                (doubt['title'] ?? 'Doubt Thread').toString(),
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.titleText(ctx),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                (doubt['description'] ?? '').toString(),
                style: TextStyle(fontSize: 13, color: AppColors.subText(ctx)),
              ),
              const SizedBox(height: 12),
              if (messages.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    'No replies yet. Add a follow-up message below.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.subText(ctx),
                    ),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 220),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: messages.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final m = messages[i];
                      return Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.chipBg(context),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          (m['body'] ?? m['message'] ?? '').toString(),
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.titleText(context),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: replyCtrl,
                      decoration: InputDecoration(
                        hintText: context.t('Write a reply...'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: () async {
                      if (replyCtrl.text.trim().isEmpty) return;
                      await StudentPortalApi.replyToTeacherDoubt(
                        doubtId: doubtId,
                        body: replyCtrl.text,
                      );
                      if (!ctx.mounted) return;
                      Navigator.of(ctx).pop();
                      _load();
                    },
                    icon: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold(context),
      appBar: AppBar(title: Text(context.t('Teacher Doubts'))),
      drawer: AppDrawer(
        currentRoute: AppRouter.doubts,
        onThemeModeChanged: widget.onThemeModeChanged,
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.navyPrimary,
        foregroundColor: Colors.white,
        onPressed: _openAskDoubtSheet,
        icon: const Icon(Icons.add_rounded),
        label: Text(context.t('Ask Doubt')),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              scrollDirection: Axis.horizontal,
              itemCount: _statuses.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final st = _statuses[i];
                final active = st == _selectedStatus;
                return ChoiceChip(
                  label: Text(st.replaceAll('_', ' ')),
                  selected: active,
                  onSelected: (_) {
                    setState(() => _selectedStatus = st);
                    _load();
                  },
                );
              },
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _doubts.isEmpty
                      ? Center(
                          child: Text(
                            'No doubts found. Tap "Ask Doubt" to submit a question.',
                            style: TextStyle(color: AppColors.subText(context)),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 84),
                          itemCount: _doubts.length,
                          itemBuilder: (_, i) {
                            final d = _doubts[i];
                            final status =
                                (d['status'] ?? 'PENDING').toString();
                            return SaamparkCard(
                              margin: const EdgeInsets.only(bottom: 10),
                              onTap: () => _openConversationSheet(d),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          (d['title'] ?? 'Doubt').toString(),
                                          style: TextStyle(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.titleText(context),
                                          ),
                                        ),
                                      ),
                                      SaamparkStatusPill(
                                        label: status.replaceAll('_', ' '),
                                        backgroundColor: _statusColor(status),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    (d['description'] ?? '').toString(),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.subText(context),
                                    ),
                                  ),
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
