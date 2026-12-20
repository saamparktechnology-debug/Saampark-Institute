import 'package:material_ui/material_ui.dart';

import '../../../app/app_router.dart';
import '../../../core/localization/app_localization.dart';
import '../../../core/services/permission_service.dart';
import '../../../core/storage/token_storage.dart';
import '../../../shared/widgets/app_logo.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.onThemeModeChanged});

  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _openNextScreen();
  }

  Future<void> _openNextScreen() async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    await PermissionService.requestInitialPermissions();
    final token = await TokenStorage.getAccessToken();
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(
      token == null || token.isEmpty ? AppRouter.login : AppRouter.dashboard,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppLogo(size: 108, borderRadius: 26, showShadow: true),
            const SizedBox(height: 20),
            Text(
              context.tr('app_name'),
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              context.tr('splash_tagline'),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 28),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          ],
        ),
      ),
    );
  }
}
