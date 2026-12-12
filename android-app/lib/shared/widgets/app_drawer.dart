import 'package:material_ui/material_ui.dart';

import '../../app/app_router.dart';
import '../../core/constants/app_colors.dart';
import '../../core/localization/app_localization.dart';
import '../../features/auth/services/auth_service.dart';

class AppDrawer extends StatefulWidget {
  const AppDrawer({
    super.key,
    this.currentRoute = AppRouter.dashboard,
    this.onThemeModeChanged,
    this.studentName = 'Student',
    this.studentId = '---',
    this.walletBalance = 0,
    this.languageCode = 'EN',
  });

  final String currentRoute;
  final ValueChanged<ThemeMode>? onThemeModeChanged;
  final String studentName;
  final String studentId;
  final double walletBalance;
  final String languageCode;

  @override
  State<AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends State<AppDrawer> {
  bool _signingOut = false;

  String _activeLangBadge() {
    switch (AppLocaleController.instance.locale.languageCode) {
      case 'bn':
        return 'বাং';
      case 'hi':
        return 'हिं';
      default:
        return 'EN';
    }
  }

  void _openLanguagePicker(BuildContext context) {
    final current = AppLocaleController.instance.locale.languageCode;
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ctx.t('Choose Language'),
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.titleText(ctx),
                ),
              ),
              const SizedBox(height: 12),
              for (final item in const [
                ('en', 'English', 'EN'),
                ('bn', 'বাংলা (Bengali)', 'বাং'),
                ('hi', 'हिन्दी (Hindi)', 'हिं'),
              ])
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  selected: current == item.$1,
                  selectedTileColor: AppColors.softBlueBg,
                  leading: CircleAvatar(
                    radius: 16,
                    backgroundColor: current == item.$1
                        ? AppColors.navyPrimary
                        : AppColors.cardOutline(ctx),
                    child: Text(
                      item.$3,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: current == item.$1
                            ? Colors.white
                            : AppColors.titleText(ctx),
                      ),
                    ),
                  ),
                  title: Text(
                    item.$2,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  trailing: current == item.$1
                      ? const Icon(Icons.check_circle_rounded,
                          color: AppColors.navyPrimary)
                      : null,
                  onTap: () {
                    AppLocaleController.instance.setLanguage(item.$1);
                    Navigator.of(ctx).pop();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }


  void _navigate(BuildContext context, String route) {
    final navigator = Navigator.of(context);
    navigator.pop();
    if (route == widget.currentRoute) return;
    if (route == AppRouter.dashboard) {
      navigator.pushNamedAndRemoveUntil(route, (_) => false);
    } else {
      navigator.pushNamed(route);
    }
  }

  Future<void> _signOut(BuildContext context) async {
    if (_signingOut) return;
    setState(() => _signingOut = true);

    final navigator = Navigator.of(context, rootNavigator: true);
    try {
      await AuthService.logout();
    } catch (_) {
      // Redirect even if network call fails
    }

    navigator.pushNamedAndRemoveUntil(
      AppRouter.login,
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final formattedWallet = '₹${widget.walletBalance.toStringAsFixed(0)}';

    return Drawer(
      backgroundColor: isDark ? AppColors.surface : AppColors.lightSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              20,
              MediaQuery.of(context).padding.top + 18,
              20,
              20,
            ),
            decoration: const BoxDecoration(
              gradient: AppColors.headerGradient,
              borderRadius: BorderRadius.only(
                bottomRight: Radius.circular(30),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.94),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Icon(
                    Icons.person_outline_rounded,
                    size: 28,
                    color: AppColors.navyPrimary,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.studentName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'ID: ${widget.studentId}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFFCBD5E1),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
              children: [
                _DrawerTile(
                  icon: Icons.home_outlined,
                  selectedIcon: Icons.home_rounded,
                  label: context.t('Dashboard'),
                  selected: widget.currentRoute == AppRouter.dashboard,
                  onTap: () => _navigate(context, AppRouter.dashboard),
                ),
                _DrawerTile(
                  icon: Icons.menu_book_outlined,
                  selectedIcon: Icons.menu_book_rounded,
                  label: context.t('My Courses'),
                  selected: widget.currentRoute == AppRouter.courses,
                  onTap: () => _navigate(context, AppRouter.courses),
                ),
                _DrawerTile(
                  icon: Icons.ondemand_video_outlined,
                  selectedIcon: Icons.ondemand_video_rounded,
                  label: context.t('Live Classes'),
                  selected: widget.currentRoute == AppRouter.liveClasses,
                  onTap: () => _navigate(context, AppRouter.liveClasses),
                ),
                _DrawerTile(
                  icon: Icons.play_circle_outline_rounded,
                  selectedIcon: Icons.play_circle_rounded,
                  label: context.t('Recorded Classes'),
                  selected: widget.currentRoute == AppRouter.recordedClasses,
                  onTap: () => _navigate(context, AppRouter.recordedClasses),
                ),
                _DrawerTile(
                  icon: Icons.folder_outlined,
                  selectedIcon: Icons.folder_rounded,
                  label: context.t('Study Materials'),
                  selected: widget.currentRoute == AppRouter.materials,
                  onTap: () => _navigate(context, AppRouter.materials),
                ),
                _DrawerTile(
                  icon: Icons.assignment_outlined,
                  selectedIcon: Icons.assignment_rounded,
                  label: context.t('Assignments'),
                  selected: widget.currentRoute == AppRouter.assignments,
                  onTap: () => _navigate(context, AppRouter.assignments),
                ),
                _DrawerTile(
                  icon: Icons.fact_check_outlined,
                  selectedIcon: Icons.fact_check_rounded,
                  label: context.t('Exams & Results'),
                  selected: widget.currentRoute == AppRouter.exams,
                  onTap: () => _navigate(context, AppRouter.exams),
                ),
                _DrawerTile(
                  icon: Icons.workspace_premium_outlined,
                  selectedIcon: Icons.workspace_premium_rounded,
                  label: context.t('Certificates'),
                  selected: widget.currentRoute == AppRouter.certificates,
                  onTap: () => _navigate(context, AppRouter.certificates),
                ),
                _DrawerTile(
                  icon: Icons.how_to_reg_outlined,
                  selectedIcon: Icons.how_to_reg_rounded,
                  label: context.t('Attendance'),
                  selected: widget.currentRoute == AppRouter.attendance,
                  onTap: () => _navigate(context, AppRouter.attendance),
                ),
                _DrawerTile(
                  icon: Icons.auto_awesome_outlined,
                  selectedIcon: Icons.auto_awesome_rounded,
                  label: context.t('AI Doubt Solver'),
                  selected: widget.currentRoute == AppRouter.aiDoubts,
                  onTap: () => _navigate(context, AppRouter.aiDoubts),
                ),
                _DrawerTile(
                  icon: Icons.forum_outlined,
                  selectedIcon: Icons.forum_rounded,
                  label: context.t('Teacher Doubts'),
                  selected: widget.currentRoute == AppRouter.doubts,
                  onTap: () => _navigate(context, AppRouter.doubts),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 14, 12, 6),
                  child: Text(
                    context.t('ACCOUNT & SUPPORT'),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                      color: AppColors.subText(context),
                    ),
                  ),
                ),
                _DrawerTile(
                  icon: Icons.account_balance_wallet_outlined,
                  selectedIcon: Icons.account_balance_wallet_rounded,
                  label: context.t('Wallet'),
                  selected: widget.currentRoute == AppRouter.wallet,
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.walletPillBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      formattedWallet,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  onTap: () => _navigate(context, AppRouter.wallet),
                ),
                _DrawerTile(
                  icon: Icons.receipt_long_outlined,
                  selectedIcon: Icons.receipt_long_rounded,
                  label: context.t('Payment History'),
                  selected: widget.currentRoute == AppRouter.paymentHistory,
                  onTap: () => _navigate(context, AppRouter.paymentHistory),
                ),
                _DrawerTile(
                  icon: Icons.group_add_outlined,
                  selectedIcon: Icons.group_add_rounded,
                  label: context.t('Referral'),
                  selected: widget.currentRoute == AppRouter.referrals,
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.referralPillBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      context.t('Refer & Earn'),
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  onTap: () => _navigate(context, AppRouter.referrals),
                ),
                _DrawerTile(
                  icon: Icons.headset_mic_outlined,
                  selectedIcon: Icons.headset_mic_rounded,
                  label: context.t('Help & Support'),
                  selected: widget.currentRoute == AppRouter.support,
                  onTap: () => _navigate(context, AppRouter.support),
                ),
                _DrawerTile(
                  icon: Icons.settings_outlined,
                  selectedIcon: Icons.settings_rounded,
                  label: context.t('Settings'),
                  selected: widget.currentRoute == AppRouter.settings,
                  onTap: () => _navigate(context, AppRouter.settings),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Divider(height: 1),
                ),
                Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    dense: true,
                    visualDensity: VisualDensity.compact,
                    leading: Icon(
                      Icons.language_outlined,
                      size: 20,
                      color: AppColors.subText(context),
                    ),
                    title: Text(
                      context.t('Language'),
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.titleText(context),
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _activeLangBadge(),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.subText(context),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: AppColors.subText(context),
                        ),
                      ],
                    ),
                    onTap: () => _openLanguagePicker(context),
                  ),
                ),
                ListTile(
                  dense: true,
                  visualDensity: VisualDensity.compact,
                  leading: Icon(
                    Icons.dark_mode_outlined,
                    size: 20,
                    color: AppColors.subText(context),
                  ),
                  title: Text(
                    context.t('Dark Mode'),
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.titleText(context),
                    ),
                  ),
                  trailing: Switch(
                    value: isDark,
                    activeThumbColor: AppColors.royalBlue,
                    onChanged: (enabled) {
                      widget.onThemeModeChanged?.call(
                        enabled ? ThemeMode.dark : ThemeMode.light,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              decoration: BoxDecoration(
                color: isDark ? AppColors.surface : AppColors.lightSurface,
                border: Border(
                  top: BorderSide(color: AppColors.cardOutline(context)),
                ),
              ),
              child: Material(
                color: AppColors.badgeRed.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: _signingOut ? null : () => _signOut(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (_signingOut) ...[
                          const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.badgeRed,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            context.t('Signing Out...'),
                            style: TextStyle(
                              color: AppColors.badgeRed,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ] else ...[
                          const Icon(
                            Icons.logout_rounded,
                            size: 19,
                            color: AppColors.badgeRed,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            context.t('Sign Out'),
                            style: TextStyle(
                              color: AppColors.badgeRed,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DrawerTile extends StatelessWidget {
  const _DrawerTile({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.trailing,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final VoidCallback onTap;
  final bool selected;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeBg = isDark
        ? AppColors.royalBlue.withValues(alpha: 0.22)
        : AppColors.softBlueBg;
    final activeFg = isDark ? Colors.white : AppColors.navyPrimary;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: Material(
        color: selected ? activeBg : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          dense: true,
          visualDensity: VisualDensity.compact,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          leading: Icon(
            selected ? selectedIcon : icon,
            size: 20,
            color: selected ? activeFg : AppColors.subText(context),
          ),
          title: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              color: selected ? activeFg : AppColors.titleText(context),
            ),
          ),
          trailing: trailing,
          onTap: onTap,
        ),
      ),
    );
  }
}
