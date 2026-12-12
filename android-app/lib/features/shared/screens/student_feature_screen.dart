import 'package:material_ui/material_ui.dart';

import '../../../core/localization/app_localization.dart';
import '../../../core/services/student_portal_api.dart';
import 'student_screen_catalog.dart';

class StudentFeatureScreen extends StatefulWidget {
  const StudentFeatureScreen({
    super.key,
    required this.definition,
    this.onThemeModeChanged,
    this.initialItems,
  });

  final StudentScreenDefinition definition;
  final ValueChanged<ThemeMode>? onThemeModeChanged;
  final List<Map<String, dynamic>>? initialItems;

  @override
  State<StudentFeatureScreen> createState() => _StudentFeatureScreenState();
}

class _StudentFeatureScreenState extends State<StudentFeatureScreen> {
  List<Map<String, dynamic>> _items = const [];
  bool _isLoading = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();

    if (widget.initialItems != null) {
      _items = widget.initialItems!;
      _isLoading = false;
    } else {
      _loadData();
    }
  }

  Future<void> _loadData() async {
    if (widget.definition.route == '/settings') return;

    setState(() {
      _isLoading = true;
      _errorText = null;
    });

    try {
      final data = await StudentPortalApi.fetchRouteData(
        widget.definition.route,
      );

      if (!mounted) return;

      setState(() {
        _items = data;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorText = StudentPortalApi.errorMessage(error);
        _isLoading = false;
      });
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _openCreateTicketDialog() async {
    final subjectCtrl = TextEditingController();
    final descCtrl = TextEditingController();

    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.tr('create_support_ticket')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: subjectCtrl,
              decoration: const InputDecoration(labelText: 'Subject'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descCtrl,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Submit'),
          ),
        ],
      ),
    );

    if (submitted == true &&
        subjectCtrl.text.trim().isNotEmpty &&
        descCtrl.text.trim().isNotEmpty) {
      try {
        await StudentPortalApi.createSupportTicket(
          subject: subjectCtrl.text,
          description: descCtrl.text,
        );

        _showSnack('Support ticket created successfully.');
        _loadData();
      } catch (e) {
        _showSnack(StudentPortalApi.errorMessage(e));
      }
    }

    subjectCtrl.dispose();
    descCtrl.dispose();
  }

  Future<void> _openRedeemDialog() async {
    final amountCtrl = TextEditingController();
    final upiCtrl = TextEditingController();

    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.tr('request_upi_redemption')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Amount (INR)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: upiCtrl,
              decoration: const InputDecoration(
                labelText: 'UPI ID (e.g. name@upi)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Request'),
          ),
        ],
      ),
    );

    final amount = double.tryParse(amountCtrl.text.trim());

    if (submitted == true &&
        amount != null &&
        amount > 0 &&
        upiCtrl.text.trim().isNotEmpty) {
      try {
        await StudentPortalApi.requestUpiRedemption(
          amount: amount,
          upiId: upiCtrl.text,
        );

        _showSnack('UPI redemption request submitted.');
        _loadData();
      } catch (e) {
        _showSnack(StudentPortalApi.errorMessage(e));
      }
    }

    amountCtrl.dispose();
    upiCtrl.dispose();
  }

  Future<void> _openAttendanceCodeDialog(String sessionId) async {
    final codeCtrl = TextEditingController();

    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Submit Attendance Code'),
        content: TextField(
          controller: codeCtrl,
          decoration: const InputDecoration(labelText: 'Enter session code'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Mark Present'),
          ),
        ],
      ),
    );

    if (submitted == true && codeCtrl.text.trim().isNotEmpty) {
      try {
        await StudentPortalApi.submitAttendanceCode(sessionId, codeCtrl.text);

        _showSnack('Attendance marked successfully!');
        _loadData();
      } catch (e) {
        _showSnack(StudentPortalApi.errorMessage(e));
      }
    }

    codeCtrl.dispose();
  }

  String _pickTitle(Map<String, dynamic> item) {
    for (final key in [
      'title',
      'subject',
      'courseTitle',
      'fullName',
      'name',
      'certificateNumber',
      'upiId',
      'referralCode',
      'code',
    ]) {
      final val = item[key];

      if (val is String && val.trim().isNotEmpty) {
        return val.trim();
      }
    }

    if (item['course'] is Map && item['course']['title'] is String) {
      return item['course']['title'] as String;
    }

    if (item['availableBalance'] != null) {
      return 'Available Balance: ₹${item['availableBalance']}';
    }

    if (item['averageScorePercent'] != null) {
      return 'Average Score: ${item['averageScorePercent']}%';
    }

    return context.tr(widget.definition.title);
  }

  String _pickSubtitle(Map<String, dynamic> item) {
    final parts = <String>[];

    for (final key in [
      'status',
      'shortDescription',
      'description',
      'body',
      'email',
      'scheduledStartAt',
      'dueAt',
      'startsAt',
      'amount',
      'basePrice',
      'progressPercent',
      'category',
    ]) {
      final val = item[key];

      if (val != null && val.toString().trim().isNotEmpty) {
        if (key == 'amount' || key == 'basePrice') {
          parts.add('₹$val');
        } else if (key == 'progressPercent') {
          parts.add('$val%');
        } else {
          parts.add(val.toString().trim());
        }

        if (parts.length >= 2) break;
      }
    }

    return parts.join(' • ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final definition = widget.definition;
    final isSettings = definition.route == '/settings';

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr(definition.title)),
        actions: [
          if (!isSettings)
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _loadData,
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 27,
                    backgroundColor: colors.primary,
                    child: Icon(
                      definition.icon,
                      color: colors.onPrimary,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr(definition.title),
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: colors.onPrimaryContainer,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          context.tr(definition.subtitle),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onPrimaryContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            if (definition.actions.isNotEmpty) ...[
              Text(
                context.tr('quick_access'),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),

              ...definition.actions.map((actionKey) {
                final label = context.tr(actionKey);

                if (isSettings && actionKey == 'light_theme') {
                  return _ActionTile(
                    icon: Icons.light_mode_outlined,
                    title: label,
                    onTap: () =>
                        widget.onThemeModeChanged?.call(ThemeMode.light),
                  );
                }

                if (isSettings && actionKey == 'dark_theme') {
                  return _ActionTile(
                    icon: Icons.dark_mode_outlined,
                    title: label,
                    onTap: () =>
                        widget.onThemeModeChanged?.call(ThemeMode.dark),
                  );
                }

                if (isSettings && actionKey == 'system_default') {
                  return _ActionTile(
                    icon: Icons.brightness_auto_outlined,
                    title: label,
                    onTap: () =>
                        widget.onThemeModeChanged?.call(ThemeMode.system),
                  );
                }

                return _ActionTile(
                  icon: _actionIcon(actionKey),
                  title: label,
                  onTap: () async {
                    if (actionKey == 'create_support_ticket') {
                      await _openCreateTicketDialog();
                    } else if (actionKey == 'request_upi_redemption') {
                      await _openRedeemDialog();
                    } else if (definition.route == '/notifications' &&
                        actionKey == 'all') {
                      try {
                        await StudentPortalApi.markAllNotificationsRead();

                        _showSnack('All notifications marked as read.');
                        _loadData();
                      } catch (e) {
                        _showSnack(StudentPortalApi.errorMessage(e));
                      }
                    } else {
                      _loadData();
                    }
                  },
                );
              }),

              const SizedBox(height: 22),
            ],

            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_errorText != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    children: [
                      Icon(
                        Icons.cloud_off_rounded,
                        size: 42,
                        color: colors.error,
                      ),
                      const SizedBox(height: 10),
                      Text(_errorText!, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      FilledButton.tonal(
                        onPressed: _loadData,
                        child: Text(context.tr('try_again')),
                      ),
                    ],
                  ),
                ),
              )
            else if (_items.isNotEmpty)
              ..._items.map((item) {
                final title = _pickTitle(item);
                final subtitle = _pickSubtitle(item);
                final itemId = item['id']?.toString();

                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: colors.primary.withValues(alpha: 0.14),
                      child: Icon(
                        definition.icon,
                        color: colors.primary,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: subtitle.isNotEmpty
                        ? Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          )
                        : null,
                    trailing:
                        definition.route == '/attendance' && itemId != null
                        ? FilledButton.tonal(
                            onPressed: () => _openAttendanceCodeDialog(itemId),
                            child: const Text('Code'),
                          )
                        : const Icon(Icons.chevron_right_rounded),
                  ),
                );
              })
            else
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 28,
                  ),
                  child: Column(
                    children: [
                      Icon(
                        definition.icon,
                        size: 48,
                        color: colors.onSurfaceVariant,
                      ),
                      const SizedBox(height: 13),
                      Text(
                        context.tr(definition.emptyTitle),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        context.tr(definition.emptyMessage),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 12),
            Text(
              context.tr('feature_account_notice'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _actionIcon(String actionKey) {
    final value = actionKey.toLowerCase();

    if (value.contains('search')) {
      return Icons.search_rounded;
    }

    if (value.contains('download') || value.contains('pdf')) {
      return Icons.download_outlined;
    }

    if (value.contains('history') || value.contains('previous')) {
      return Icons.history_rounded;
    }

    if (value.contains('create') || value.contains('request')) {
      return Icons.add_circle_outline_rounded;
    }

    if (value.contains('month') || value.contains('upcoming')) {
      return Icons.calendar_today_outlined;
    }

    if (value.contains('performance') || value.contains('result')) {
      return Icons.insights_outlined;
    }

    if (value.contains('conversation')) {
      return Icons.chat_bubble_outline_rounded;
    }

    return Icons.arrow_forward_rounded;
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 8),
    child: ListTile(
      leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    ),
  );
}
