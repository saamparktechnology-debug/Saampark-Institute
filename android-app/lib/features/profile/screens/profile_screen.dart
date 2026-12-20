import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localization.dart';
import '../../../core/services/student_portal_api.dart';
import '../../../core/storage/token_storage.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.onThemeModeChanged});

  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _gradeCtrl = TextEditingController();
  final _guardianCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _stateCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  final _goalCtrl = TextEditingController();

  bool _loading = true;
  bool _saving = false;
  String _email = '';
  List<dynamic> _sessions = const [];

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _gradeCtrl.dispose();
    _guardianCtrl.dispose();
    _cityCtrl.dispose();
    _stateCtrl.dispose();
    _pinCtrl.dispose();
    _goalCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() => _loading = true);
    try {
      Map<String, dynamic> p = const {};
      List<dynamic> sessions = const [];
      try {
        p = await StudentPortalApi.getProfile();
      } catch (_) {}
      try {
        sessions = await StudentPortalApi.listActiveSessions();
      } catch (_) {}
      if (!mounted) return;

      final user = p['user'] is Map
          ? Map<String, dynamic>.from(p['user'] as Map)
          : p;
      final student = p['studentProfile'] is Map
          ? Map<String, dynamic>.from(p['studentProfile'] as Map)
          : p;

      setState(() {
        _email = (user['email'] ?? p['email'] ?? '').toString();
        _nameCtrl.text = (user['fullName'] ?? p['fullName'] ?? '').toString();
        _phoneCtrl.text = (user['phone'] ?? p['phone'] ?? '').toString();
        _gradeCtrl.text = (student['gradeLevel'] ?? '').toString();
        _guardianCtrl.text = (student['guardianName'] ?? '').toString();
        _cityCtrl.text = (student['city'] ?? '').toString();
        _stateCtrl.text = (student['state'] ?? '').toString();
        _pinCtrl.text = (student['pinCode'] ?? '').toString();
        _goalCtrl.text = (student['careerGoal'] ?? '').toString();
        _sessions = sessions;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveProfile() async {
    setState(() => _saving = true);
    try {
      final payload = <String, dynamic>{
        if (_nameCtrl.text.trim().length >= 2) 'fullName': _nameCtrl.text.trim(),
        if (_phoneCtrl.text.trim().length >= 8) 'phone': _phoneCtrl.text.trim(),
        if (_gradeCtrl.text.trim().isNotEmpty) 'gradeLevel': _gradeCtrl.text.trim(),
        if (_guardianCtrl.text.trim().isNotEmpty) 'guardianName': _guardianCtrl.text.trim(),
        if (_cityCtrl.text.trim().isNotEmpty) 'city': _cityCtrl.text.trim(),
        if (_stateCtrl.text.trim().isNotEmpty) 'state': _stateCtrl.text.trim(),
        if (_pinCtrl.text.trim().isNotEmpty) 'pinCode': _pinCtrl.text.trim(),
        if (_goalCtrl.text.trim().isNotEmpty) 'careerGoal': _goalCtrl.text.trim(),
      };
      await StudentPortalApi.updateProfile(payload);
      if (_nameCtrl.text.trim().isNotEmpty) {
        await TokenStorage.saveUserProfile(
          fullName: _nameCtrl.text.trim(),
          email: _email.isNotEmpty ? _email : null,
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.t('Profile updated successfully!')),
          backgroundColor: AppColors.walletPillBg,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(StudentPortalApi.errorMessage(e)),
          backgroundColor: AppColors.badgeRed,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _openChangePasswordDialog() {
    final currCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    bool busy = false;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(context.t('Change Password')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: currCtrl,
                obscureText: true,
                decoration: InputDecoration(labelText: context.t('Current Password')),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: newCtrl,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: context.t('New Password (8+ chars, 1 Uppercase, 1 Number)'),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(context.t('Cancel')),
            ),
            ElevatedButton(
              onPressed: busy
                  ? null
                  : () async {
                      setDlg(() => busy = true);
                      try {
                        await StudentPortalApi.changePassword(
                          currentPassword: currCtrl.text,
                          newPassword: newCtrl.text,
                        );
                        if (ctx.mounted) Navigator.of(ctx).pop();
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(context.t('Password changed successfully!')),
                            backgroundColor: AppColors.walletPillBg,
                          ),
                        );
                      } catch (e) {
                        if (ctx.mounted) setDlg(() => busy = false);
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(StudentPortalApi.errorMessage(e)),
                            backgroundColor: AppColors.badgeRed,
                          ),
                        );
                      }
                    },
              child: Text(context.t('Update')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold(context),
      appBar: AppBar(
        title: Text(context.t('My Profile & Security')),
        backgroundColor: AppColors.navyPrimary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: context.t('Change Password'),
            icon: const Icon(Icons.lock_reset_rounded),
            onPressed: _openChangePasswordDialog,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadProfile,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _field(context.t('Full Name'), _nameCtrl),
                  if (_email.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        'Email: $_email',
                        style: TextStyle(color: AppColors.subText(context)),
                      ),
                    ),
                  _field(context.t('Phone / WhatsApp'), _phoneCtrl),
                  _field(context.t('Class / Grade Level'), _gradeCtrl),
                  _field(context.t('Guardian Name'), _guardianCtrl),
                  Row(
                    children: [
                      Expanded(child: _field(context.t('City'), _cityCtrl)),
                      const SizedBox(width: 10),
                      Expanded(child: _field(context.t('State'), _stateCtrl)),
                    ],
                  ),
                  _field(context.t('PIN Code'), _pinCtrl),
                  _field(context.t('Career Goal'), _goalCtrl),
                  const SizedBox(height: 6),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.navyPrimary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _saving ? null : _saveProfile,
                    child: _saving
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(context.t('Save Profile Changes')),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Text(
                        '${context.t('Active Device Sessions')} (${_sessions.length})',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.titleText(context),
                        ),
                      ),
                      const Spacer(),
                      if (_sessions.length > 1)
                        TextButton(
                          onPressed: () async {
                            await StudentPortalApi.revokeOtherSessions();
                            _loadProfile();
                          },
                          child: Text(context.t('Revoke Others')),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ..._sessions.map((item) {
                    final s = item is Map ? item : const {};
                    final id = (s['id'] ?? '').toString();
                    final agent = (s['userAgent'] ?? 'Device Session').toString();
                    final isCurrent = s['isCurrent'] == true;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.card(context),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.cardOutline(context)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.devices_rounded, color: AppColors.royalBlue),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              agent,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          ),
                          if (isCurrent)
                            Chip(
                              label: Text(context.t('Current'), style: TextStyle(fontSize: 11)),
                            )
                          else
                            IconButton(
                              icon: const Icon(
                                Icons.logout_rounded,
                                color: AppColors.badgeRed,
                              ),
                              onPressed: () async {
                                await StudentPortalApi.revokeSession(id);
                                _loadProfile();
                              },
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

  Widget _field(String label, TextEditingController ctrl) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: ctrl,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: AppColors.card(context),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}
