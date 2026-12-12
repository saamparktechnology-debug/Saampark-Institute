import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../app/app_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localization.dart';
import '../../../core/services/student_portal_api.dart';
import '../../../shared/widgets/app_drawer.dart';
import '../../../shared/widgets/saampark_ui_kit.dart';

class CertificatesScreen extends StatefulWidget {
  const CertificatesScreen({super.key, this.onThemeModeChanged});

  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  State<CertificatesScreen> createState() => _CertificatesScreenState();
}

class _CertificatesScreenState extends State<CertificatesScreen> {
  final TextEditingController _verifyCtrl = TextEditingController();
  bool _loading = true;
  bool _verifying = false;
  List<Map<String, dynamic>> _certificates = const [];
  Map<String, dynamic>? _verificationResult;
  String? _verifyError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _verifyCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final list = await StudentPortalApi.fetchRouteData('/certificates');
      if (!mounted) return;
      setState(() => _certificates = list);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _verifyNumber() async {
    final certNo = _verifyCtrl.text.trim();
    if (certNo.isEmpty) return;
    setState(() {
      _verifying = true;
      _verifyError = null;
      _verificationResult = null;
    });
    try {
      final res = await StudentPortalApi.verifyCertificate(certNo);
      if (!mounted) return;
      setState(() => _verificationResult = res);
    } catch (e) {
      if (!mounted) return;
      setState(() => _verifyError = StudentPortalApi.errorMessage(e));
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold(context),
      appBar: AppBar(
        title: Text(context.t('Certificates & Verification')),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _load,
          ),
        ],
      ),
      drawer: AppDrawer(
        currentRoute: AppRouter.certificates,
        onThemeModeChanged: widget.onThemeModeChanged,
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Public Certificate Number Verification
            SaamparkCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Verify Certificate Number',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.titleText(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Check authenticity via the official Saampark certificate verification API.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.subText(context),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _verifyCtrl,
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(
                            hintText: 'e.g. CERT-2026-0001',
                            prefixIcon: Icon(Icons.verified_outlined),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        height: 52,
                        child: FilledButton(
                          onPressed: _verifying ? null : _verifyNumber,
                          child: _verifying
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(context.t('Verify')),
                        ),
                      ),
                    ],
                  ),
                  if (_verifyError != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _verifyError!,
                      style: const TextStyle(
                        color: AppColors.red,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  if (_verificationResult != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.walletPillBg.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.walletPillBg.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.verified_rounded,
                                size: 18,
                                color: AppColors.walletPillBg,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'Verified Certificate',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.walletPillBg,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Student: ${_verificationResult!['studentName'] ?? _verificationResult!['recipientName'] ?? 'Verified'}',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.titleText(context),
                            ),
                          ),
                          Text(
                            'Course: ${_verificationResult!['courseTitle'] ?? 'Saampark Course'}',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppColors.subText(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 20),
            SaamparkSectionHeader(title: context.t('My Issued Certificates')),
            const SizedBox(height: 10),

            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_certificates.isEmpty)
              SaamparkCard(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  child: Center(
                    child: Text(
                      'No certificates issued yet. Complete your course requirements and 75%+ attendance to unlock.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.subText(context)),
                    ),
                  ),
                ),
              )
            else
              ..._certificates.map((cert) {
                final number =
                    (cert['certificateNumber'] ?? cert['id'] ?? 'CERT')
                        .toString();
                final course = cert['course'] is Map
                    ? (cert['course']['title'] ?? 'Course Certificate')
                    : (cert['courseTitle'] ?? 'Course Certificate');
                final status = (cert['status'] ?? 'ISSUED').toString();
                return SaamparkCard(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.tileOrangeBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.workspace_premium_rounded,
                              color: AppColors.orange,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  course.toString(),
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.titleText(context),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Certificate No: $number',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.subText(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SaamparkStatusPill(
                            label: status,
                            backgroundColor: AppColors.walletPillBg,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () {
                              Share.share('Saampark Institute Private Limited Certificate\nCourse: $course\nCertificate No: $number');
                            },
                            icon: const Icon(Icons.share_outlined, size: 17),
                            label: Text(context.t('Share')),
                          ),
                        ],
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
}
