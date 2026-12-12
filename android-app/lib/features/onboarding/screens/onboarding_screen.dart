import 'package:material_ui/material_ui.dart';

import '../../../app/app_router.dart';
import '../../../core/localization/app_localization.dart';
import '../../../shared/widgets/app_logo.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key, this.onThemeModeChanged});

  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(26, 18, 26, 24),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  tooltip: context.tr('change_theme'),
                  onPressed: () => onThemeModeChanged?.call(
                    theme.brightness == Brightness.dark ? ThemeMode.light : ThemeMode.dark,
                  ),
                  icon: Icon(theme.brightness == Brightness.dark
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined),
                ),
              ),
              const Spacer(),
              const AppLogo(size: 168, borderRadius: 38, showShadow: true),
              const SizedBox(height: 34),
              Text(
                context.tr('onboarding_title'),
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 12),
              Text(
                context.tr('onboarding_subtitle'),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(color: colors.onSurfaceVariant, height: 1.5),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(
                  onPressed: () => Navigator.pushReplacementNamed(context, AppRouter.login),
                  child: Text(context.tr('get_started')),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                context.tr('app_name'),
                style: theme.textTheme.labelLarge?.copyWith(color: colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
