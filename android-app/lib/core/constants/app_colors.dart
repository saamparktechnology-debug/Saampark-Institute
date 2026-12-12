import 'package:material_ui/material_ui.dart';

class AppColors {
  AppColors._();

  // Saampark Stylish Design System — Core Brand Palette (Unacademy-inspired)
  static const Color navyPrimary = Color(0xFF132F66);
  static const Color royalBlue = Color(0xFF2563EB);
  static const Color midnightNavy = Color(0xFF0B132B);
  static const Color violetGlow = Color(0xFF7C3AED);
  static const Color amberGold = Color(0xFFF59E0B);
  static const Color deepNavy = Color(0xFF0B1F47);
  static const Color headerNavy = Color(0xFF132F66);
  static const Color softBlueBg = Color(0xFFEBF2FF);
  static const Color emeraldAccent = Color(0xFF08BD80);
  static const Color mintSoftBg = Color(0xFFE6F9F2);

  // Light Theme Surfaces
  static const Color lightBackground = Color(0xFFF6F8FC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightInputFill = Color(0xFFF1F5F9);
  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF64748B);
  static const Color lightNavBarBg = Color(0xFFFFFFFF);

  // Dark Theme Surfaces (Crisp, High-Contrast for Clear Typing)
  static const Color background = Color(0xFF0B132B);
  static const Color bgDeep = Color(0xFF070C17);
  static const Color bgTop = Color(0xFF111C33);
  static const Color surface = Color(0xFF131D3B);
  static const Color surfaceLight = Color(0xFF1E2C45);
  static const Color navBarBg = Color(0xFF101828);

  // Brand Primary & Semantic Accents
  static const Color primary = navyPrimary;
  static const Color secondary = royalBlue;

  static const Color blue = Color(0xFF2563EB);
  static const Color green = Color(0xFF08BD80);
  static const Color orange = Color(0xFFF59E0B);
  static const Color red = Color(0xFFEF4444);
  static const Color purple = Color(0xFF7C3AED);

  // Badges & Status Pills
  static const Color walletPillBg = Color(0xFF08BD80);
  static const Color referralPillBg = Color(0xFF7C3AED);
  static const Color verifiedGreen = Color(0xFF10B981);
  static const Color liveSoonBlue = Color(0xFF2563EB);
  static const Color scheduledBg = Color(0xFFE2E8F0);
  static const Color scheduledText = Color(0xFF64748B);
  static const Color badgeRed = Color(0xFFEF4444);

  // Quick Access Icon Tile Backgrounds
  static const Color tileBlueBg = Color(0xFFE8F1FF);
  static const Color tileGreenBg = Color(0xFFE6F9F2);
  static const Color tileOrangeBg = Color(0xFFFEF3E2);
  static const Color tilePurpleBg = Color(0xFFF3E8FF);

  // Dark Mode Text & Border (Pure crisp white for typed letters)
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFFA3B3C9);
  static const Color border = Color(0xFF283754);

  // Compatibility Aliases (existing screens won't break)
  static const Color primaryPurple = navyPrimary;
  static const Color lightPurple = royalBlue;
  static const Color scaffoldBg = background;
  static const Color cardBg = surface;
  static const Color cardBorder = border;
  static const Color accentGreen = Color(0xFF08BD80);
  static const Color accentRed = Color(0xFFEF4444);

  // Theme-aware helpers
  static Color scaffold(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? background
          : lightBackground;

  static Color card(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? surface
          : lightSurface;

  static Color inputFill(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? surfaceLight
          : lightInputFill;

  static Color cardOutline(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? border : lightBorder;

  static Color titleText(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? textPrimary
          : lightTextPrimary;

  static Color subText(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? textSecondary
          : lightTextSecondary;

  static Color chipBg(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF1F2E4A)
          : softBlueBg;

  static Color chipText(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFFDBEAFE)
          : navyPrimary;

  // Gradients
  static const LinearGradient screenBgGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [bgTop, background, bgDeep],
  );

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF2563EB), Color(0xFF132F66)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient headerGradient = LinearGradient(
    colors: [Color(0xFF132F66), Color(0xFF1E40AF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient welcomeBannerGradient = LinearGradient(
    colors: [Color(0xFF2563EB), Color(0xFF0EA5E9)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient emeraldGradient = LinearGradient(
    colors: [Color(0xFF059669), Color(0xFF08BD80)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient lavenderBannerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2563EB), Color(0xFF132F66)],
  );

  static const LinearGradient blueGradient = LinearGradient(
    colors: [Color(0xFF2563EB), Color(0xFF132F66)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient greenGradient = LinearGradient(
    colors: [Color(0xFF08BD80), Color(0xFF059669)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Study Resources 2x2 Grid Gradients
  static const LinearGradient resourcePurpleGradient = LinearGradient(
    colors: [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient resourceBlueGradient = LinearGradient(
    colors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient resourceGreenGradient = LinearGradient(
    colors: [Color(0xFF10B981), Color(0xFF047857)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient resourceOrangeGradient = LinearGradient(
    colors: [Color(0xFFF59E0B), Color(0xFFEA580C)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
