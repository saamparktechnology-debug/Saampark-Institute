import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:permission_handler/permission_handler.dart';

class AppPermissionItem {
  const AppPermissionItem({
    required this.key,
    required this.permission,
    required this.titleKey,
    required this.subtitleKey,
  });

  final String key;
  final Permission permission;
  final String titleKey;
  final String subtitleKey;
}

class PermissionService {
  PermissionService._();

  static const _storage = FlutterSecureStorage();
  static const _requestedKey = 'initial_permissions_requested_v1';

  static final List<AppPermissionItem> requiredPermissions = [
    AppPermissionItem(
      key: 'notification',
      permission: Permission.notification,
      titleKey: 'perm_notifications',
      subtitleKey: 'perm_notifications_desc',
    ),
    AppPermissionItem(
      key: 'location',
      permission: Permission.locationWhenInUse,
      titleKey: 'perm_location',
      subtitleKey: 'perm_location_desc',
    ),
    AppPermissionItem(
      key: 'camera',
      permission: Permission.camera,
      titleKey: 'perm_camera',
      subtitleKey: 'perm_camera_desc',
    ),
    AppPermissionItem(
      key: 'microphone',
      permission: Permission.microphone,
      titleKey: 'perm_microphone',
      subtitleKey: 'perm_microphone_desc',
    ),
  ];

  static bool get _isMobilePlatform {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  /// Automatically requests phone permissions once when the app is first installed.
  static Future<void> requestInitialPermissions() async {
    if (!_isMobilePlatform) return;
    try {
      final alreadyRequested = await _storage.read(key: _requestedKey);
      if (alreadyRequested == 'true') return;

      await requiredPermissions.map((e) => e.permission).toList().request();
      await _storage.write(key: _requestedKey, value: 'true');
    } catch (_) {
      // Never block app startup if a platform does not support a permission.
    }
  }

  static Future<Map<String, PermissionStatus>> getStatuses() async {
    final result = <String, PermissionStatus>{};
    if (!_isMobilePlatform) {
      for (final item in requiredPermissions) {
        result[item.key] = PermissionStatus.granted;
      }
      return result;
    }
    for (final item in requiredPermissions) {
      try {
        result[item.key] = await item.permission.status;
      } catch (_) {
        result[item.key] = PermissionStatus.denied;
      }
    }
    return result;
  }

  static Future<PermissionStatus> requestPermission(Permission permission) async {
    if (!_isMobilePlatform) return PermissionStatus.granted;
    final status = await permission.request();
    if (status.isPermanentlyDenied) {
      await openAppSettings();
    }
    return status;
  }

  static Future<void> openSystemSettings() async {
    if (!_isMobilePlatform) return;
    await openAppSettings();
  }
}
