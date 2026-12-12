import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/localization/app_localization.dart';
import '../../../core/services/permission_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, this.onThemeModeChanged});

  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Map<String, PermissionStatus> _statuses = {};
  bool _loadingPermissions = true;

  @override
  void initState() {
    super.initState();
    _loadPermissions();
  }

  Future<void> _loadPermissions() async {
    final statuses = await PermissionService.getStatuses();
    if (!mounted) return;
    setState(() {
      _statuses = statuses;
      _loadingPermissions = false;
    });
  }

  Future<void> _requestPermission(AppPermissionItem item) async {
    await PermissionService.requestPermission(item.permission);
    await _loadPermissions();
  }

  IconData _permissionIcon(String key) {
    switch (key) {
      case 'notification':
        return Icons.notifications_outlined;
      case 'location':
        return Icons.location_on_outlined;
      case 'camera':
        return Icons.camera_alt_outlined;
      case 'microphone':
        return Icons.mic_none_outlined;
      default:
        return Icons.security_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = AppLocaleController.instance.locale.languageCode;

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('settings'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            context.tr('language'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(context.tr('choose_language')),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: locale,
                  isExpanded: true,
                  items: [
                    DropdownMenuItem(
                      value: 'en',
                      child: Text('🇬🇧  ${context.tr('english')}'),
                    ),
                    DropdownMenuItem(
                      value: 'hi',
                      child: Text('🇮🇳  ${context.tr('hindi')}'),
                    ),
                    DropdownMenuItem(
                      value: 'bn',
                      child: Text('🇮🇳  ${context.tr('bengali')}'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      AppLocaleController.instance.setLanguage(value);
                    }
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            context.tr('app_permissions'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(context.tr('permissions_subtitle')),
          const SizedBox(height: 12),
          Card(
            child: _loadingPermissions
                ? const Padding(
                    padding: EdgeInsets.all(20),
                    child: Center(child: CircularProgressIndicator()),
                  )
                : Column(
                    children: [
                      ...PermissionService.requiredPermissions.map((item) {
                        final granted = _statuses[item.key]?.isGranted ?? false;
                        return ListTile(
                          leading: Icon(_permissionIcon(item.key)),
                          title: Text(context.tr(item.titleKey)),
                          subtitle: Text(context.tr(item.subtitleKey)),
                          trailing: granted
                              ? Chip(
                                  label: Text(context.tr('perm_allowed')),
                                )
                              : FilledButton.tonal(
                                  onPressed: () => _requestPermission(item),
                                  child: Text(context.tr('perm_allow')),
                                ),
                        );
                      }),
                      ListTile(
                        leading: const Icon(Icons.settings_applications_outlined),
                        title: Text(context.tr('open_app_settings')),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: PermissionService.openSystemSettings,
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 24),
          Text(
            context.tr('appearance'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.light_mode_outlined),
                  title: Text(context.tr('light_theme')),
                  onTap: () => widget.onThemeModeChanged?.call(ThemeMode.light),
                ),
                ListTile(
                  leading: const Icon(Icons.dark_mode_outlined),
                  title: Text(context.tr('dark_theme')),
                  onTap: () => widget.onThemeModeChanged?.call(ThemeMode.dark),
                ),
                ListTile(
                  leading: const Icon(Icons.brightness_auto_outlined),
                  title: Text(context.tr('system_default')),
                  onTap: () => widget.onThemeModeChanged?.call(ThemeMode.system),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
