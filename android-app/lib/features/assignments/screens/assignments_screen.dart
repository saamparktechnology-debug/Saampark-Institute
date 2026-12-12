import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localization.dart';
import '../../../core/services/student_portal_api.dart';

class AssignmentsScreen extends StatefulWidget {
  const AssignmentsScreen({super.key, this.onThemeModeChanged});

  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  State<AssignmentsScreen> createState() => _AssignmentsScreenState();
}

class _AssignmentsScreenState extends State<AssignmentsScreen> {
  bool _loading = true;
  String? _error;
  String _filter = 'ALL';
  List<Map<String, dynamic>> _assignments = const [];

  @override
  void initState() {
    super.initState();
    _loadAssignments();
  }

  Future<void> _loadAssignments() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await StudentPortalApi.fetchRouteData('/assignments');
      if (!mounted) return;
      setState(() => _assignments = list);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = StudentPortalApi.errorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openSubmitSheet(Map<String, dynamic> assignment) {
    final textCtrl = TextEditingController();
    String? pickedFileName;
    bool submitting = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                decoration: BoxDecoration(
                  color: AppColors.card(ctx),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Submit Assignment',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.titleText(ctx),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      (assignment['title'] ?? '').toString(),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.royalBlue,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: textCtrl,
                      maxLines: 5,
                      decoration: InputDecoration(
                        hintText: context.t('Write your solution, GitHub/Drive link, or notes (min 5 chars)...'),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final result = await FilePicker.platform.pickFiles();
                        if (result != null && result.files.isNotEmpty) {
                          setSheet(() => pickedFileName = result.files.first.name);
                        }
                      },
                      icon: const Icon(Icons.attach_file_rounded),
                      label: Text(
                        pickedFileName == null
                            ? 'Attach File Reference (Optional)'
                            : 'Attached: $pickedFileName',
                      ),
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.navyPrimary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: submitting
                          ? null
                          : () async {
                              if (textCtrl.text.trim().length < 5) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(context.t('Please enter at least 5 characters.')),
                                  ),
                                );
                                return;
                              }
                              setSheet(() => submitting = true);
                              try {
                                await StudentPortalApi.submitAssignment(
                                  assignmentId: assignment['id'].toString(),
                                  submissionText: textCtrl.text.trim(),
                                  fileName: pickedFileName,
                                );
                                if (ctx.mounted) Navigator.of(ctx).pop();
                                if (!mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(context.t('Assignment submitted successfully!')),
                                    backgroundColor: AppColors.walletPillBg,
                                  ),
                                );
                                _loadAssignments();
                              } catch (e) {
                                setSheet(() => submitting = false);
                                if (!mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(StudentPortalApi.errorMessage(e)),
                                    backgroundColor: AppColors.badgeRed,
                                  ),
                                );
                              }
                            },
                      child: submitting
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(context.t('Submit Solution')),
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

  @override
  Widget build(BuildContext context) {
    final filtered = _assignments.where((a) {
      final sub = a['mySubmission'];
      final subStatus = sub is Map ? (sub['status'] ?? '').toString() : 'PENDING';
      if (_filter == 'PENDING') return sub == null || subStatus == 'RESUBMIT_REQUESTED';
      if (_filter == 'SUBMITTED') return subStatus == 'SUBMITTED' || subStatus == 'LATE';
      if (_filter == 'GRADED') return subStatus == 'GRADED';
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.scaffold(context),
      appBar: AppBar(
        title: Text(context.t('Assignments')),
        backgroundColor: AppColors.navyPrimary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadAssignments,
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
                children: ['ALL', 'PENDING', 'SUBMITTED', 'GRADED'].map((f) {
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
                        onRefresh: _loadAssignments,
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
                                      'No assignments in "$_filter".',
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
                                  final a = filtered[i];
                                  final title = (a['title'] ?? 'Assignment').toString();
                                  final course = (a['courseTitle'] ?? a['courseCode'] ?? '').toString();
                                  final instructions = (a['instructions'] ?? '').toString();
                                  final maxMarks = (a['maxMarks'] ?? '100').toString();
                                  final dueAt = (a['dueAt'] ?? '').toString().split('T').first;
                                  final sub = a['mySubmission'] is Map
                                      ? Map<String, dynamic>.from(a['mySubmission'] as Map)
                                      : null;
                                  final status = sub != null
                                      ? (sub['status'] ?? 'SUBMITTED').toString()
                                      : 'PENDING';
                                  final canSubmit =
                                      sub == null || status == 'RESUBMIT_REQUESTED';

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
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w800,
                                                  color: AppColors.titleText(context),
                                                ),
                                              ),
                                            ),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 9,
                                                vertical: 4,
                                              ),
                                              decoration: BoxDecoration(
                                                color: status == 'GRADED'
                                                    ? AppColors.tileGreenBg
                                                    : status == 'PENDING'
                                                        ? AppColors.tileOrangeBg
                                                        : AppColors.softBlueBg,
                                                borderRadius: BorderRadius.circular(12),
                                              ),
                                              child: Text(
                                                status.replaceAll('_', ' '),
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: status == 'GRADED'
                                                      ? AppColors.walletPillBg
                                                      : status == 'PENDING'
                                                          ? AppColors.orange
                                                          : AppColors.navyPrimary,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '$course  ·  Max $maxMarks marks  ·  Due: $dueAt',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: AppColors.subText(context),
                                          ),
                                        ),
                                        if (instructions.isNotEmpty) ...[
                                          const SizedBox(height: 8),
                                          Text(
                                            instructions,
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              color: AppColors.titleText(context),
                                            ),
                                          ),
                                        ],
                                        if (sub != null && sub['marksAwarded'] != null) ...[
                                          const SizedBox(height: 10),
                                          Container(
                                            padding: const EdgeInsets.all(10),
                                            decoration: BoxDecoration(
                                              color: AppColors.tileGreenBg,
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                            child: Text(
                                              'Marks: ${sub['marksAwarded']} / $maxMarks${sub['feedback'] != null ? '\nFeedback: ${sub['feedback']}' : ''}',
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.walletPillBg,
                                              ),
                                            ),
                                          ),
                                        ],
                                        if (canSubmit) ...[
                                          const SizedBox(height: 12),
                                          Align(
                                            alignment: Alignment.centerRight,
                                            child: ElevatedButton.icon(
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: AppColors.navyPrimary,
                                                foregroundColor: Colors.white,
                                              ),
                                              onPressed: () => _openSubmitSheet(a),
                                              icon: const Icon(Icons.upload_rounded, size: 18),
                                              label: Text(
                                                status == 'RESUBMIT_REQUESTED'
                                                    ? context.t('Resubmit')
                                                    : context.t('Submit Assignment'),
                                              ),
                                            ),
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
