import 'package:material_ui/material_ui.dart';

import '../../../app/app_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localization.dart';
import '../services/auth_service.dart';

enum _LoginMode { password, otp }

class StudentLoginScreen extends StatefulWidget {
  const StudentLoginScreen({
    super.key,
    this.onThemeModeChanged,
  });

  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  State<StudentLoginScreen> createState() => _StudentLoginScreenState();
}

class _StudentLoginScreenState extends State<StudentLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();

  _LoginMode _loginMode = _LoginMode.password;
  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _isSendingOtp = false;
  bool _otpSent = false;
  String? _errorText;
  String? _infoText;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleSendOtp() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() {
        _errorText = 'Please enter a valid email address first.';
        _infoText = null;
      });
      return;
    }

    setState(() {
      _isSendingOtp = true;
      _errorText = null;
      _infoText = null;
    });

    try {
      final msg = await AuthService.sendOtp(email: email, purpose: 'LOGIN');
      if (!mounted) return;
      setState(() {
        _otpSent = true;
        _infoText = msg;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorText = AuthService.errorMessage(e));
    } finally {
      if (mounted) setState(() => _isSendingOtp = false);
    }
  }

  Future<void> _handleSignIn() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isLoading = true;
      _errorText = null;
      _infoText = null;
    });

    try {
      final bool isOffline;
      if (_loginMode == _LoginMode.password) {
        isOffline = await AuthService.login(
          email: _emailCtrl.text.trim(),
          password: _passwordCtrl.text,
        );
      } else {
        isOffline = await AuthService.loginWithOtp(
          email: _emailCtrl.text.trim(),
          otp: _otpCtrl.text.trim(),
        );
      }

      if (!mounted) return;
      if (isOffline) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Server unreachable — signed in using Offline Mode.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }

      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRouter.dashboard,
            (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorText = AuthService.errorMessage(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _openForgotPasswordSheet() {
    final resetEmailCtrl = TextEditingController(text: _emailCtrl.text.trim());
    final resetOtpCtrl = TextEditingController();
    final newPassCtrl = TextEditingController();
    bool otpRequested = false;
    bool busy = false;
    bool hideNewPass = true;
    String? sheetError;
    String? sheetInfo;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final isDark = Theme.of(ctx).brightness == Brightness.dark;
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surface : AppColors.lightSurface,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(24, 14, 24, 28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Reset Password',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.titleText(ctx),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      otpRequested
                          ? 'Enter the 6-digit OTP and choose a new password.'
                          : 'We will send a 6-digit verification OTP to your registered email/WhatsApp.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.subText(ctx),
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (sheetError != null) ...[
                      _StatusBanner(message: sheetError!, isError: true),
                      const SizedBox(height: 12),
                    ],
                    if (sheetInfo != null) ...[
                      _StatusBanner(message: sheetInfo!, isError: false),
                      const SizedBox(height: 12),
                    ],
                    _StyledField(
                      controller: resetEmailCtrl,
                      hintText: context.t('Registered email address'),
                      icon: Icons.mail_rounded,
                      keyboardType: TextInputType.emailAddress,
                      enabled: !otpRequested,
                    ),
                    if (otpRequested) ...[
                      const SizedBox(height: 12),
                      _StyledField(
                        controller: resetOtpCtrl,
                        hintText: context.t('Enter 6-digit OTP'),
                        icon: Icons.pin_rounded,
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 12),
                      _StyledField(
                        controller: newPassCtrl,
                        hintText: context.t('New password (min 6 chars)'),
                        icon: Icons.lock_reset_rounded,
                        obscureText: hideNewPass,
                        suffix: IconButton(
                          icon: Icon(
                            hideNewPass
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 20,
                            color: AppColors.subText(ctx),
                          ),
                          onPressed: () =>
                              setSheetState(() => hideNewPass = !hideNewPass),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    _NavyGradientButton(
                      label: otpRequested ? 'Update Password' : 'Send OTP',
                      isLoading: busy,
                      onPressed: () async {
                        final email = resetEmailCtrl.text.trim();
                        if (email.isEmpty || !email.contains('@')) {
                          setSheetState(
                                () => sheetError = 'Enter a valid email address.',
                          );
                          return;
                        }

                        setSheetState(() {
                          busy = true;
                          sheetError = null;
                          sheetInfo = null;
                        });

                        try {
                          if (!otpRequested) {
                            final msg = await AuthService.sendOtp(
                              email: email,
                              purpose: 'RESET_PASSWORD',
                            );
                            setSheetState(() {
                              otpRequested = true;
                              sheetInfo = msg;
                            });
                          } else {
                            if (resetOtpCtrl.text.trim().length < 4) {
                              setSheetState(
                                    () => sheetError = 'Enter a valid OTP code.',
                              );
                              return;
                            }
                            if (newPassCtrl.text.length < 6) {
                              setSheetState(
                                    () => sheetError =
                                'Password must be at least 6 characters.',
                              );
                              return;
                            }
                            final msg = await AuthService.resetPasswordWithOtp(
                              email: email,
                              otp: resetOtpCtrl.text.trim(),
                              newPassword: newPassCtrl.text,
                            );
                            if (!ctx.mounted) return;
                            Navigator.of(ctx).pop();
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(msg),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          }
                        } catch (e) {
                          setSheetState(
                                () => sheetError = AuthService.errorMessage(e),
                          );
                        } finally {
                          setSheetState(() => busy = false);
                        }
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppColors.background : AppColors.lightSurface;

    return Scaffold(
      backgroundColor: surfaceColor,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Top Campus Cover + Curved Sheet Overlap
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.bottomCenter,
              children: [
                const _CampusCoverBanner(height: 235),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: -1,
                  child: Container(
                    height: 52,
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.elliptical(220, 56),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: -2,
                  child: _SaamparkBrandBadge(isDark: isDark),
                ),
              ],
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(24, 10, 24, 28),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Brand Title (Reference UI)
                    const Text(
                      'Saampark',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navyPrimary,
                        letterSpacing: -0.3,
                        height: 1.1,
                      ),
                    ),
                    const Text(
                      'Institute',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.walletPillBg,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Learn · Connect · Grow',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        fontStyle: FontStyle.italic,
                        color: isDark
                            ? AppColors.textSecondary
                            : AppColors.navyPrimary.withValues(alpha: 0.85),
                      ),
                    ),

                    const SizedBox(height: 22),

                    // Welcome Heading
                    Text(
                      'Welcome Back',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: isDark
                            ? AppColors.textPrimary
                            : AppColors.headerNavy,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Sign in to continue your learning journey',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: AppColors.subText(context),
                      ),
                    ),

                    const SizedBox(height: 18),

                    // Password / OTP Mode Toggle
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.surface
                            : AppColors.lightBackground,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.cardOutline(context),
                        ),
                      ),
                      child: Row(
                        children: [
                          _ModeTab(
                            label: 'Password',
                            selected: _loginMode == _LoginMode.password,
                            onTap: () => setState(() {
                              _loginMode = _LoginMode.password;
                              _errorText = null;
                              _infoText = null;
                            }),
                          ),
                          _ModeTab(
                            label: 'OTP Login',
                            selected: _loginMode == _LoginMode.otp,
                            onTap: () => setState(() {
                              _loginMode = _LoginMode.otp;
                              _errorText = null;
                              _infoText = null;
                            }),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    if (_errorText != null) ...[
                      _StatusBanner(message: _errorText!, isError: true),
                      const SizedBox(height: 12),
                    ],
                    if (_infoText != null) ...[
                      _StatusBanner(message: _infoText!, isError: false),
                      const SizedBox(height: 12),
                    ],

                    // Email Field
                    _StyledField(
                      controller: _emailCtrl,
                      hintText: context.t('Enter your email'),
                      icon: Icons.mail_rounded,
                      keyboardType: TextInputType.emailAddress,
                      validator: (v) {
                        final val = v?.trim() ?? '';
                        if (val.isEmpty) return 'Email is required';
                        if (!val.contains('@')) return 'Enter a valid email';
                        return null;
                      },
                    ),

                    const SizedBox(height: 14),

                    // Password OR OTP Input
                    if (_loginMode == _LoginMode.password) ...[
                      _StyledField(
                        controller: _passwordCtrl,
                        hintText: context.t('Enter your password'),
                        icon: Icons.lock_rounded,
                        obscureText: _obscurePassword,
                        validator: (v) {
                          if ((v ?? '').isEmpty) return 'Password is required';
                          return null;
                        },
                        suffix: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 20,
                            color: AppColors.subText(context),
                          ),
                          onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _openForgotPasswordSheet,
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 8,
                            ),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            'Forgot Password?',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.royalBlue,
                            ),
                          ),
                        ),
                      ),
                    ] else ...[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _StyledField(
                              controller: _otpCtrl,
                              hintText: context.t('Enter 6-digit OTP'),
                              icon: Icons.verified_user_rounded,
                              keyboardType: TextInputType.number,
                              validator: (v) {
                                final val = v?.trim() ?? '';
                                if (val.length < 4) {
                                  return 'Enter valid OTP';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          SizedBox(
                            height: 54,
                            child: ElevatedButton(
                              onPressed: _isSendingOtp ? null : _handleSendOtp,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.softBlueBg,
                                foregroundColor: AppColors.navyPrimary,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  side: const BorderSide(
                                    color: AppColors.royalBlue,
                                  ),
                                ),
                              ),
                              child: _isSendingOtp
                                  ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                                  : Text(
                                _otpSent ? 'Resend' : 'Send OTP',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                    ],

                    const SizedBox(height: 6),

                    // Primary Sign In Button (Reference UI Navy Pill)
                    _NavyGradientButton(
                      label: _loginMode == _LoginMode.password
                          ? 'Sign In'
                          : 'Verify & Sign In',
                      showArrow: true,
                      isLoading: _isLoading,
                      onPressed: _handleSignIn,
                    ),

                    const SizedBox(height: 18),

                    const SizedBox(height: 22),

                    // Register Now Footer
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          "Don't have an account? ",
                          style: TextStyle(
                            fontSize: 13.5,
                            color: AppColors.subText(context),
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.of(context)
                              .pushNamed(AppRouter.register),
                          child: const Text(
                            'Register Now',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.navyPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CampusCoverBanner extends StatelessWidget {
  const _CampusCoverBanner({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Optional real campus image if user adds assets/images/campus_banner.jpg
          Image.asset(
            'assets/images/campus_banner.png',
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            errorBuilder: (_, _, _) => Image.asset(
              'assets/images/campus_banner.jpg',
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              errorBuilder: (_, _, _) {
              // Clean built-in campus illustration fallback
              return Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFF5B9CF6),
                      Color(0xFF2563EB),
                      Color(0xFF153B8B),
                    ],
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      top: -30,
                      right: -20,
                      child: Container(
                        width: 140,
                        height: 140,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.12),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 36,
                      left: -35,
                      child: Container(
                        width: 110,
                        height: 110,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.08),
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.center,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 24),
                        child: Icon(
                          Icons.account_balance_rounded,
                          size: 86,
                          color: Colors.white.withValues(alpha: 0.25),
                        ),
                      ),
                    ),
                  ],
                ),
              );
              },
            ),
          ),
          // Top status-bar gradient only so campus photo stays bright for smooth merge with curved card
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.25),
                  Colors.transparent,
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SaamparkBrandBadge extends StatelessWidget {
  const _SaamparkBrandBadge({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 82,
      height: 82,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surface : Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(19),
        child: Image.asset(
          'assets/images/logo_login.png',
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Container(
            decoration: const BoxDecoration(
              gradient: AppColors.primaryGradient,
            ),
            child: const Icon(
              Icons.school_rounded,
              color: Colors.white,
              size: 38,
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  const _ModeTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.navyPrimary : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : AppColors.subText(context),
            ),
          ),
        ),
      ),
    );
  }
}

class _StyledField extends StatelessWidget {
  const _StyledField({
    required this.controller,
    required this.hintText,
    required this.icon,
    this.obscureText = false,
    this.keyboardType,
    this.validator,
    this.suffix,
    this.enabled = true,
  });

  final TextEditingController controller;
  final String hintText;
  final IconData icon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final Widget? suffix;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      validator: validator,
      enabled: enabled,
      style: TextStyle(
        fontSize: 14.5,
        fontWeight: FontWeight.w500,
        color: AppColors.titleText(context),
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(
          fontSize: 14,
          color: AppColors.subText(context).withValues(alpha: 0.75),
        ),
        prefixIcon: Icon(
          icon,
          size: 20,
          color: isDark ? AppColors.royalBlue : AppColors.navyPrimary,
        ),
        suffixIcon: suffix,
        filled: true,
        fillColor: isDark ? AppColors.surface : AppColors.lightInputFill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.cardOutline(context)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.cardOutline(context)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.royalBlue, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.badgeRed),
        ),
      ),
    );
  }
}

class _NavyGradientButton extends StatelessWidget {
  const _NavyGradientButton({
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.showArrow = false,
  });

  final String label;
  final VoidCallback onPressed;
  final bool isLoading;
  final bool showArrow;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 54,
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppColors.navyPrimary.withValues(alpha: 0.28),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(28),
          onTap: isLoading ? null : onPressed,
          child: Center(
            child: isLoading
                ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            )
                : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 0.2,
                  ),
                ),
                if (showArrow) ...[
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.message, required this.isError});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final color = isError ? AppColors.badgeRed : AppColors.walletPillBg;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(
            isError ? Icons.error_outline_rounded : Icons.check_circle_outline,
            size: 18,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
