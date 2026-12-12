import 'package:material_ui/material_ui.dart';

import '../../../app/app_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localization.dart';
import '../../../shared/widgets/app_logo.dart';
import '../services/auth_service.dart';

class StudentRegisterScreen extends StatefulWidget {
  const StudentRegisterScreen({super.key});

  @override
  State<StudentRegisterScreen> createState() => _StudentRegisterScreenState();
}

class _StudentRegisterScreenState extends State<StudentRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _whatsappController = TextEditingController();
  final _referralCodeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _hidePassword = true;
  bool _hideConfirmPassword = true;
  bool _acceptedTerms = true;
  bool _isLoading = false;
  String? _errorBanner;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _whatsappController.dispose();
    _referralCodeController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  int _passwordStrength(String value) {
    if (value.isEmpty) return 0;
    int score = 0;
    if (value.length >= 8) score++;
    if (RegExp(r'[A-Z]').hasMatch(value) && RegExp(r'[a-z]').hasMatch(value)) {
      score++;
    }
    if (RegExp(r'[0-9]').hasMatch(value) &&
        RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(value)) {
      score++;
    }
    return score.clamp(1, 3);
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.navyPrimary,
      ),
    );
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false) || _isLoading) return;
    if (!_acceptedTerms) {
      setState(
            () => _errorBanner =
        'Please accept the Terms & Privacy Policy to create your account.',
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _errorBanner = null;
    });

    try {
      final rawPhone = _whatsappController.text.trim();
      final formattedPhone = rawPhone.isEmpty
          ? null
          : (rawPhone.startsWith('+') ? rawPhone : '+91$rawPhone');

      final combinedName =
          '${_firstNameController.text.trim()} ${_lastNameController.text.trim()}'
              .trim();
      final isOffline = await AuthService.registerStudent(
        fullName: combinedName,
        email: _emailController.text.trim(),
        password: _passwordController.text,
        whatsappNumber: formattedPhone,
        referralCode: _referralCodeController.text.trim(),
      );

      if (!mounted) return;
      if (isOffline) {
        _showMessage(context.tr('offline_mode_active'));
      } else {
        _showMessage('Account created! Welcome to Saampark Institute Private Limited.');
      }

      // Uses AppRouter so onThemeModeChanged stays intact
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRouter.dashboard,
            (_) => false,
      );
    } catch (error) {
      if (!mounted) return;
      final msg = AuthService.errorMessage(error);
      setState(() => _errorBanner = msg);
      _showMessage(msg);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = AppColors.scaffold(context);
    final strength = _passwordStrength(_passwordController.text);

    return Scaffold(
      backgroundColor: bgColor,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Royal Navy Curved Header + Overlapping AppLogo (Reference UI)
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.bottomCenter,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(36),
                    bottomRight: Radius.circular(36),
                  ),
                  child: SizedBox(
                    height: 205,
                    width: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          'assets/images/campus_banner.png',
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                          errorBuilder: (_, _, _) => Image.asset(
                            'assets/images/campus_banner.jpg',
                            fit: BoxFit.cover,
                            alignment: Alignment.topCenter,
                            errorBuilder: (_, _, _) => Container(
                              decoration: const BoxDecoration(
                                gradient: AppColors.headerGradient,
                              ),
                            ),
                          ),
                        ),
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withValues(alpha: 0.45),
                                AppColors.navyPrimary.withValues(alpha: 0.45),
                              ],
                            ),
                          ),
                        ),
                        SafeArea(
                    child: Stack(
                      children: [
                        Positioned(
                          left: 8,
                          top: 4,
                          child: IconButton(
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              color: Colors.white,
                            ),
                            onPressed: () => Navigator.of(context).maybePop(),
                          ),
                        ),
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.only(bottom: 14),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Create Account',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 23,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Join Saampark Institute Learning Portal',
                                  style: TextStyle(
                                    color: Color(0xFFDCE7FF),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  bottom: -38,
                  child: Container(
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
                        'assets/images/logo_register.png',
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const AppLogo(size: 62),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 46),

            // Brand Tagline
            const Text(
              'Saampark Institute Private Limited',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.navyPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Learn · Connect · Grow',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                fontStyle: FontStyle.italic,
                color: AppColors.subText(context),
              ),
            ),

            const SizedBox(height: 18),

            // Main Form Surface
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.card(context),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.cardOutline(context)),
                  boxShadow: isDark
                      ? null
                      : [
                    BoxShadow(
                      color: AppColors.navyPrimary.withValues(alpha: 0.06),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_errorBanner != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.badgeRed.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.badgeRed.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                size: 18,
                                color: AppColors.badgeRed,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _errorBanner!,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.badgeRed,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],

                      Row(
                        children: [
                          Expanded(
                            child: _buildInput(
                              context: context,
                              controller: _firstNameController,
                              label: 'First Name',
                              hint: 'First name',
                              icon: Icons.person_rounded,
                              textCapitalization: TextCapitalization.words,
                              validator: (v) =>
                                  (v == null || v.trim().isEmpty)
                                      ? 'Enter first name'
                                      : null,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _buildInput(
                              context: context,
                              controller: _lastNameController,
                              label: 'Last Name',
                              hint: 'Last name',
                              icon: Icons.person_outline_rounded,
                              textCapitalization: TextCapitalization.words,
                              validator: (v) =>
                                  (v == null || v.trim().isEmpty)
                                      ? 'Enter last name'
                                      : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      _buildInput(
                        context: context,
                        controller: _emailController,
                        label: 'Institute / Personal Email',
                        hint: 'student@saampark.edu',
                        icon: Icons.mail_rounded,
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) => (v == null || !v.contains('@'))
                            ? 'Enter a valid email address'
                            : null,
                      ),
                      const SizedBox(height: 14),

                      _buildInput(
                        context: context,
                        controller: _whatsappController,
                        label: 'WhatsApp / Mobile Number',
                        hint: '9876543210',
                        icon: Icons.phone_android_rounded,
                        keyboardType: TextInputType.phone,
                        prefixText: '+91 ',
                        validator: (v) {
                          final digits =
                          (v ?? '').replaceAll(RegExp(r'[^0-9]'), '');
                          if (digits.isNotEmpty && digits.length < 10) {
                            return 'Enter a valid 10-digit mobile number';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      _buildInput(
                        context: context,
                        controller: _passwordController,
                        label: 'Password',
                        hint: 'Capital, number & special char (min 8)',
                        icon: Icons.lock_rounded,
                        obscureText: _hidePassword,
                        onChanged: (_) => setState(() {}),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _hidePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 20,
                            color: AppColors.subText(context),
                          ),
                          onPressed: () =>
                              setState(() => _hidePassword = !_hidePassword),
                        ),
                        validator: (v) {
                          final val = v ?? '';
                          if (val.length < 8) {
                            return 'Minimum 8 characters required';
                          }
                          if (!RegExp(r'[A-Z]').hasMatch(val)) {
                            return 'Include at least 1 capital letter';
                          }
                          if (!RegExp(r'[0-9]').hasMatch(val)) {
                            return 'Include at least 1 number';
                          }
                          if (!RegExp(r'[!@#$%^&*(),.?":{}|<>_\-+=~`\[\]\\;/]')
                              .hasMatch(val)) {
                            return 'Include at least 1 special character';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Password must include 1 capital letter, 1 number & 1 special character.',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.subText(context),
                        ),
                      ),

                      if (_passwordController.text.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            for (int i = 1; i <= 3; i++)
                              Expanded(
                                child: Container(
                                  height: 4,
                                  margin: EdgeInsets.only(right: i < 3 ? 6 : 0),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(4),
                                    color: i <= strength
                                        ? (strength == 1
                                        ? AppColors.badgeRed
                                        : strength == 2
                                        ? AppColors.orange
                                        : AppColors.walletPillBg)
                                        : AppColors.cardOutline(context),
                                  ),
                                ),
                              ),
                            const SizedBox(width: 10),
                            Text(
                              strength == 1
                                  ? 'Weak'
                                  : strength == 2
                                  ? 'Medium'
                                  : 'Strong',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: strength == 1
                                    ? AppColors.badgeRed
                                    : strength == 2
                                    ? AppColors.orange
                                    : AppColors.walletPillBg,
                              ),
                            ),
                          ],
                        ),
                      ],

                      const SizedBox(height: 14),

                      _buildInput(
                        context: context,
                        controller: _confirmPasswordController,
                        label: 'Confirm Password',
                        hint: 'Re-enter your password',
                        icon: Icons.lock_outline_rounded,
                        obscureText: _hideConfirmPassword,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _hideConfirmPassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 20,
                            color: AppColors.subText(context),
                          ),
                          onPressed: () => setState(
                                () => _hideConfirmPassword = !_hideConfirmPassword,
                          ),
                        ),
                        validator: (v) => (v != _passwordController.text)
                            ? 'Passwords do not match'
                            : null,
                      ),

                      const SizedBox(height: 16),

                      // Referral / Batch Code Highlight Box
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.background
                              : AppColors.tilePurpleBg.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.referralPillBg
                                .withValues(alpha: 0.28),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.card_giftcard_rounded,
                                  size: 17,
                                  color: AppColors.referralPillBg,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Referral / Batch Code',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.titleText(context),
                                  ),
                                ),
                                const Spacer(),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.referralPillBg,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Text(
                                    'Refer & Earn',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: _referralCodeController,
                              textCapitalization: TextCapitalization.characters,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.titleText(context),
                              ),
                              decoration: InputDecoration(
                                hintText: context.t('Optional referral or batch code'),
                                hintStyle: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.subText(context),
                                ),
                                filled: true,
                                fillColor: isDark
                                    ? AppColors.surface
                                    : Colors.white,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(
                                    color: AppColors.cardOutline(context),
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(
                                    color: AppColors.cardOutline(context),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 14),

                      // Terms Checkbox
                      Row(
                        children: [
                          SizedBox(
                            width: 24,
                            height: 24,
                            child: Checkbox(
                              value: _acceptedTerms,
                              activeColor: AppColors.navyPrimary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(5),
                              ),
                              onChanged: (v) =>
                                  setState(() => _acceptedTerms = v ?? false),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'I agree to Saampark Institute Private Limited Terms of Service & Privacy Policy.',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.subText(context),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      // Primary Gradient Pill Button (Reference UI)
                      Container(
                        height: 52,
                        decoration: BoxDecoration(
                          gradient: AppColors.primaryGradient,
                          borderRadius: BorderRadius.circular(26),
                          boxShadow: [
                            BoxShadow(
                              color:
                              AppColors.navyPrimary.withValues(alpha: 0.28),
                              blurRadius: 14,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(26),
                            onTap: _isLoading ? null : _submit,
                            child: Center(
                              child: _isLoading
                                  ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                                  : const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Create Student Account',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Icon(
                                    Icons.arrow_forward_rounded,
                                    color: Colors.white,
                                    size: 19,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Already have an account? ',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: AppColors.subText(context),
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.of(context).maybePop(),
                  child: Text(
                    'Sign In',
                    style: TextStyle(
                      fontSize: 13.5,
                      color: isDark
                          ? AppColors.royalBlue
                          : AppColors.navyPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }

  Widget _buildInput({
    required BuildContext context,
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    bool obscureText = false,
    TextInputType? keyboardType,
    TextCapitalization textCapitalization = TextCapitalization.none,
    String? prefixText,
    Widget? suffixIcon,
    String? Function(String?)? validator,
    ValueChanged<String>? onChanged,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: AppColors.titleText(context),
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          obscureText: obscureText,
          keyboardType: keyboardType,
          textCapitalization: textCapitalization,
          validator: validator,
          onChanged: onChanged,
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w500,
            color: AppColors.titleText(context),
          ),
          decoration: InputDecoration(
            hintText: hint,
            prefixText: prefixText,
            prefixStyle: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: AppColors.titleText(context),
            ),
            hintStyle: TextStyle(
              fontSize: 13.5,
              color: AppColors.subText(context).withValues(alpha: 0.75),
            ),
            prefixIcon: Icon(
              icon,
              size: 20,
              color: isDark ? AppColors.royalBlue : AppColors.navyPrimary,
            ),
            suffixIcon: suffixIcon,
            filled: true,
            fillColor: isDark ? AppColors.background : AppColors.lightInputFill,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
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
              borderSide: const BorderSide(
                color: AppColors.royalBlue,
                width: 1.5,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppColors.badgeRed),
            ),
          ),
        ),
      ],
    );
  }
}
