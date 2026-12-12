import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localization.dart';
import '../../../core/services/student_portal_api.dart';

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key, this.onThemeModeChanged});

  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  static const List<String> _categories = [
    'STUDENT_QUERY',
    'PAYMENT_ISSUE',
    'ENROLLMENT_ISSUE',
    'COURSE_ISSUE',
    'LIVE_CLASS_ISSUE',
  ];

  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _tickets = const [];

  @override
  void initState() {
    super.initState();
    _loadTickets();
  }

  Future<void> _loadTickets() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await StudentPortalApi.fetchRouteData('/support');
      if (!mounted) return;
      setState(() => _tickets = list);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = StudentPortalApi.errorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openNewTicketSheet() {
    final subjectCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String category = 'STUDENT_QUERY';
    String priority = 'MEDIUM';
    bool busy = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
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
                  'Raise Support Ticket',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.titleText(ctx),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: InputDecoration(
                    labelText: context.t('Category'),
                    border: OutlineInputBorder(),
                  ),
                  items: _categories
                      .map((c) => DropdownMenuItem(
                            value: c,
                            child: Text(c.replaceAll('_', ' ')),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setSheet(() => category = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: subjectCtrl,
                  decoration: InputDecoration(
                    labelText: context.t('Subject (min 5 chars)'),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 4,
                  decoration: InputDecoration(
                    labelText: context.t('Describe your issue (min 10 chars)'),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.navyPrimary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: busy
                      ? null
                      : () async {
                          setSheet(() => busy = true);
                          try {
                            await StudentPortalApi.createSupportTicket(
                              subject: subjectCtrl.text,
                              description: descCtrl.text,
                              category: category,
                              priority: priority,
                            );
                            if (ctx.mounted) Navigator.of(ctx).pop();
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(context.t('Support ticket submitted!')),
                                backgroundColor: AppColors.walletPillBg,
                              ),
                            );
                            _loadTickets();
                          } catch (e) {
                            setSheet(() => busy = false);
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(StudentPortalApi.errorMessage(e)),
                                backgroundColor: AppColors.badgeRed,
                              ),
                            );
                          }
                        },
                  child: Text(context.t('Submit Ticket')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openTicketThread(Map<String, dynamic> ticket) {
    final replyCtrl = TextEditingController();
    final msgs = ticket['messages'] is List
        ? (ticket['messages'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : <Map<String, dynamic>>[];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          height: MediaQuery.of(ctx).size.height * 0.72,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.card(ctx),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                (ticket['subject'] ?? 'Ticket').toString(),
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.titleText(ctx),
                ),
              ),
              Text(
                '${ticket['ticketNumber'] ?? ''} · ${ticket['status'] ?? ''}',
                style: TextStyle(fontSize: 12, color: AppColors.subText(ctx)),
              ),
              const Divider(height: 18),
              Expanded(
                child: ListView(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: AppColors.softBlueBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text((ticket['description'] ?? '').toString()),
                    ),
                    ...msgs.map((m) => Container(
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: AppColors.scaffold(ctx),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.cardOutline(ctx)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${m['senderName'] ?? 'User'} (${m['senderRole'] ?? ''})',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.royalBlue,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text((m['message'] ?? '').toString()),
                            ],
                          ),
                        )),
                  ],
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: replyCtrl,
                      decoration: InputDecoration(
                        hintText: context.t('Write a reply...'),
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: () async {
                      if (replyCtrl.text.trim().length < 2) return;
                      try {
                        await StudentPortalApi.replyToSupportTicket(
                          ticketId: ticket['id'].toString(),
                          message: replyCtrl.text.trim(),
                        );
                        if (ctx.mounted) Navigator.of(ctx).pop();
                        if (!mounted) return;
                        _loadTickets();
                      } catch (e) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(StudentPortalApi.errorMessage(e)),
                            backgroundColor: AppColors.badgeRed,
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold(context),
      appBar: AppBar(
        title: Text(context.t('Help & Support')),
        backgroundColor: AppColors.navyPrimary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadTickets,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.navyPrimary,
        foregroundColor: Colors.white,
        onPressed: _openNewTicketSheet,
        icon: const Icon(Icons.add_rounded),
        label: Text(context.t('New Ticket')),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : RefreshIndicator(
                  onRefresh: _loadTickets,
                  child: _tickets.isEmpty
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
                                'No support tickets yet. Tap "New Ticket" if you need help.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: AppColors.subText(context)),
                              ),
                            ),
                          ],
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _tickets.length,
                          itemBuilder: (ctx, i) {
                            final t = _tickets[i];
                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                color: AppColors.card(context),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: AppColors.cardOutline(context),
                                ),
                              ),
                              child: ListTile(
                                onTap: () => _openTicketThread(t),
                                title: Text(
                                  (t['subject'] ?? 'Support Ticket').toString(),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.titleText(context),
                                  ),
                                ),
                                subtitle: Text(
                                  '${t['ticketNumber'] ?? ''} · ${(t['category'] ?? '').toString().replaceAll('_', ' ')}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.subText(context),
                                  ),
                                ),
                                trailing: Chip(
                                  label: Text(
                                    (t['status'] ?? 'OPEN').toString(),
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
    );
  }
}
