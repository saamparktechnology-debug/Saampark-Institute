import 'package:material_ui/material_ui.dart';

import '../../../app/app_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localization.dart';
import '../../../core/services/student_portal_api.dart';
import '../../../shared/widgets/app_drawer.dart';
import '../../../shared/widgets/saampark_ui_kit.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key, this.onThemeModeChanged});

  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final TextEditingController _codeCtrl = TextEditingController();
  bool _loading = true;
  bool _submitting = false;
  String? _error;
  String? _selectedSessionId;
  List<Map<String, dynamic>> _sessions = const [];

  @override
  void initState() {
    super.initState();
    _loadSessions();
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSessions() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await StudentPortalApi.fetchRouteData('/attendance');
      if (!mounted) return;
      final open = list.where(_isOpenSession).toList();
      setState(() {
        _sessions = list;
        if (open.isNotEmpty) {
          _selectedSessionId = (open.first['id'] ?? '').toString();
        } else {
          _selectedSessionId = null;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = StudentPortalApi.errorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool _isOpenSession(Map<String, dynamic> s) {
    final status = (s['status'] ?? '').toString().toUpperCase();
    return status == 'OPEN' || status == 'ACTIVE';
  }

  bool _isMarkedPresent(Map<String, dynamic> s) {
    final myStatus = (s['myStatus'] ?? s['studentStatus'] ?? s['attendanceStatus'] ?? '')
        .toString()
        .toUpperCase();
    if (myStatus == 'PRESENT' || myStatus == 'LATE') return true;
    final records = s['records'];
    if (records is List && records.isNotEmpty) {
      final first = records.first;
      if (first is Map) {
        final st = (first['status'] ?? '').toString().toUpperCase();
        return st == 'PRESENT' || st == 'LATE';
      }
    }
    return false;
  }

  Future<void> _submitCode() async {
    final sessionId = _selectedSessionId;
    final code = _codeCtrl.text.trim();
    if (sessionId == null || sessionId.isEmpty) {
      _toast('No open attendance session selected.');
      return;
    }
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      _toast('Enter the 6-digit numeric attendance code.');
      return;
    }

    setState(() => _submitting = true);
    try {
      await StudentPortalApi.submitAttendanceCode(sessionId, code);
      if (!mounted) return;
      _codeCtrl.clear();
      _toast('Attendance marked successfully!');
      await _loadSessions();
    } catch (e) {
      if (!mounted) return;
      _toast(StudentPortalApi.errorMessage(e));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = _sessions.length;
    final attended = _sessions.where(_isMarkedPresent).length;
    final pct = total == 0 ? 0.0 : (attended / total) * 100.0;
    const minRequired = 75.0;
    final openSessions = _sessions.where(_isOpenSession).toList();

    return Scaffold(
      backgroundColor: AppColors.scaffold(context),
      appBar: AppBar(
        title: Text(context.t('Attendance Check-In')),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadSessions,
          ),
        ],
      ),
      drawer: AppDrawer(
        currentRoute: AppRouter.attendance,
        onThemeModeChanged: widget.onThemeModeChanged,
      ),
      body: RefreshIndicator(
        onRefresh: _loadSessions,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_error != null) ...[
                    SaamparkCard(
                      child: Text(
                        _error!,
                        style: const TextStyle(color: AppColors.red),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Overall Attendance Summary + Certificate Requirement
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: AppColors.headerGradient,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Overall Session Attendance',
                                    style: TextStyle(
                                      color: Color(0xFFDCE7FF),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${pct.toStringAsFixed(0)}%',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 30,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SaamparkStatusPill(
                              label: pct >= minRequired
                                  ? 'Certificate Eligible'
                                  : 'Min ${minRequired.toInt()}% Required',
                              backgroundColor: pct >= minRequired
                                  ? AppColors.walletPillBg
                                  : AppColors.orange,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: (pct / 100.0).clamp(0.0, 1.0),
                            minHeight: 8,
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.22),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '$attended of $total sessions attended · Minimum ${minRequired.toInt()}% required for course certificate.',
                          style: const TextStyle(
                            color: Color(0xFFDCE7FF),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // 6-Digit Attendance Code Submission Card
                  SaamparkCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Submit 6-Digit Class Code',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.titleText(context),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Select an open session and enter the 6-digit code shared by your teacher.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.subText(context),
                          ),
                        ),
                        const SizedBox(height: 14),
                        if (openSessions.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.softBlueBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'No open attendance sessions right now. Pull down to refresh when your teacher starts a session.',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppColors.navyPrimary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          )
                        else ...[
                          DropdownButtonFormField<String>(
                            initialValue: _selectedSessionId,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Open Attendance Session',
                              prefixIcon: Icon(Icons.class_outlined),
                            ),
                            items: openSessions.map((s) {
                              final id = (s['id'] ?? '').toString();
                              final course = s['course'] is Map
                                  ? (s['course']['title'] ?? 'Class Session')
                                  : (s['courseTitle'] ?? 'Class Session');
                              return DropdownMenuItem<String>(
                                value: id,
                                child: Text(
                                  course.toString(),
                                  maxLines: 1,
                                  softWrap: false,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                            onChanged: (v) =>
                                setState(() => _selectedSessionId = v),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _codeCtrl,
                            keyboardType: TextInputType.number,
                            maxLength: 6,
                            decoration: InputDecoration(
                              hintText: context.t('Enter 6-digit code (e.g. 482910)'),
                              prefixIcon: Icon(Icons.pin_outlined),
                              counterText: '',
                            ),
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: _submitting ? null : _submitCode,
                              icon: _submitting
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.check_circle_outline),
                              label: Text(
                                _submitting
                                    ? 'Verifying Code...'
                                    : 'Mark Attendance',
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),
                  SaamparkSectionHeader(title: context.t('Attendance History')),
                  const SizedBox(height: 10),

                  if (_sessions.isEmpty)
                    SaamparkCard(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Center(
                          child: Text(
                            'No attendance sessions recorded yet.',
                            style: TextStyle(color: AppColors.subText(context)),
                          ),
                        ),
                      ),
                    )
                  else
                    ..._sessions.map((s) {
                      final course = s['course'] is Map
                          ? (s['course']['title'] ?? 'Session')
                          : (s['courseTitle'] ?? 'Session');
                      final status = (s['status'] ?? 'CLOSED').toString();
                      final present = _isMarkedPresent(s);
                      final date = (s['createdAt'] ?? s['openedAt'] ?? '')
                          .toString();
                      return SaamparkCard(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: (present
                                        ? AppColors.walletPillBg
                                        : AppColors.softBlueBg)
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                present
                                    ? Icons.check_circle_rounded
                                    : Icons.schedule_rounded,
                                color: present
                                    ? AppColors.walletPillBg
                                    : AppColors.navyPrimary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    course.toString(),
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.titleText(context),
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    date.length >= 10
                                        ? date.substring(0, 10)
                                        : 'Session $status',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.subText(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SaamparkStatusPill(
                              label: present ? 'PRESENT' : status,
                              backgroundColor: present
                                  ? AppColors.walletPillBg
                                  : (_isOpenSession(s)
                                      ? AppColors.royalBlue
                                      : AppColors.scheduledText),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
      ),
    );
  }
}
