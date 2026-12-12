import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;

import 'package:material_ui/material_ui.dart';

import '../core/localization/app_localization.dart';
import '../core/theme/app_theme.dart';
import '../features/auth/screens/splash_screen.dart';
import 'app_router.dart';

class SaamparkApp extends StatefulWidget {
  const SaamparkApp({super.key});

  @override
  State<SaamparkApp> createState() => _SaamparkAppState();
}

class _SaamparkAppState extends State<SaamparkApp> {
  ThemeMode _themeMode = ThemeMode.light;

  @override
  void initState() {
    super.initState();
    AppLocaleController.instance.load();
  }

  void _handleThemeModeChanged(ThemeMode mode) {
    if (!mounted) return;
    setState(() {
      _themeMode = mode;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppLocaleController.instance,
      builder: (context, _) {
        return MaterialApp(
          title: 'Saampark Institute',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: _themeMode,
          themeAnimationDuration: const Duration(milliseconds: 250),
          locale: AppLocaleController.instance.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: SplashScreen(
            onThemeModeChanged: _handleThemeModeChanged,
          ),
          onGenerateRoute: (settings) {
            return AppRouter.onGenerateRoute(
              settings,
              onThemeModeChanged: _handleThemeModeChanged,
            );
          },
        );
      },
    );
  }
}
