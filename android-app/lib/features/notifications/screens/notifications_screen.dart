import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localization.dart';
import '../../../core/services/student_portal_api.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, this.onThemeModeChanged});

  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  bool _loading = true;
  List<Map<String, dynamic>> _notifications = const [];
  List<Map<String, dynamic>> _announcements = const [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        StudentPortalApi.fetchRouteData('/notifications')
            .catchError((_) => const <Map<String, dynamic>>[]),
        StudentPortalApi.listAnnouncements()
            .catchError((_) => const <Map<String, dynamic>>[]),
      ]);
      if (!mounted) return;
      setState(() {
        _notifications = results[0];
        _announcements = results[1];
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold(context),
      appBar: AppBar(
        title: Text(context.t('Updates & Announcements')),
        backgroundColor: AppColors.navyPrimary,
        foregroundColor: Colors.white,
        actions: [
          TextButton(
            onPressed: () async {
              await StudentPortalApi.markAllNotificationsRead();
              _loadData();
            },
            child: Text(context.t('Read All'), style: TextStyle(color: Colors.white)),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: [
            Tab(text: '${context.t('Notifications')} (${_notifications.length})'),
            Tab(text: '${context.t('Announcements')} (${_announcements.length})'),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                RefreshIndicator(
                  onRefresh: _loadData,
                  child: _notifications.isEmpty
                      ? ListView(
                          padding: const EdgeInsets.all(24),
                          children: [
                            Center(child: Text(context.t('No notifications right now.'))),
                          ],
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _notifications.length,
                          itemBuilder: (ctx, i) {
                            final n = _notifications[i];
                            final id = (n['id'] ?? '').toString();
                            final unread = n['isRead'] != true && n['readAt'] == null;
                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              decoration: BoxDecoration(
                                color: AppColors.card(context),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: unread
                                      ? AppColors.royalBlue
                                      : AppColors.cardOutline(context),
                                ),
                              ),
                              child: ListTile(
                                onTap: unread && id.isNotEmpty
                                    ? () async {
                                        await StudentPortalApi.markNotificationRead(id);
                                        _loadData();
                                      }
                                    : null,
                                title: Text(
                                  (n['title'] ?? 'Notification').toString(),
                                  style: TextStyle(
                                    fontWeight: unread ? FontWeight.w800 : FontWeight.w600,
                                    color: AppColors.titleText(context),
                                  ),
                                ),
                                subtitle: Text(
                                  (n['body'] ?? n['message'] ?? '').toString(),
                                  style: TextStyle(color: AppColors.subText(context)),
                                ),
                                trailing: id.isNotEmpty
                                    ? IconButton(
                                        icon: const Icon(Icons.delete_outline_rounded, size: 20),
                                        onPressed: () async {
                                          await StudentPortalApi.deleteNotification(id);
                                          _loadData();
                                        },
                                      )
                                    : null,
                              ),
                            );
                          },
                        ),
                ),
                RefreshIndicator(
                  onRefresh: _loadData,
                  child: _announcements.isEmpty
                      ? ListView(
                          padding: const EdgeInsets.all(24),
                          children: [
                            Center(child: Text(context.t('No institute announcements yet.'))),
                          ],
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _announcements.length,
                          itemBuilder: (ctx, i) {
                            final a = _announcements[i];
                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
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
                                    (a['title'] ?? 'Announcement').toString(),
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.titleText(context),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    (a['body'] ?? '').toString(),
                                    style: TextStyle(color: AppColors.subText(context)),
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
  }
}
