import 'package:material_ui/material_ui.dart';

import '../../../app/app_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/student_portal_api.dart';

class PlanSelectionScreen extends StatefulWidget {
  const PlanSelectionScreen({super.key, this.onThemeModeChanged});

  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  State<PlanSelectionScreen> createState() => _PlanSelectionScreenState();
}

class _PlanSelectionScreenState extends State<PlanSelectionScreen> {
  bool _loading = true;
  bool _enrolling = false;
  bool _initialized = false;

  String _courseId = '';
  String _courseTitle = 'Saampark Batch';
  double _fallbackPrice = 1499.0;
  List<Map<String, dynamic>> _plans = const [];
  String? _selectedPlanId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is Map) {
        _courseId = (args['courseId'] ?? '').toString();
        _courseTitle = (args['courseTitle'] ?? 'Saampark Batch').toString();
        final rawPrice = args['price'];
        if (rawPrice is num && rawPrice > 0) {
          _fallbackPrice = rawPrice.toDouble();
        }
        if (args['paymentPlanTemplates'] is List) {
          _plans = (args['paymentPlanTemplates'] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      } else if (args is String) {
        _courseId = args;
      }
      _loadPlans();
    }
  }

  Future<void> _loadPlans() async {
    if (_courseId.isEmpty) {
      setState(() => _loading = false);
      return;
    }
    setState(() => _loading = true);
    try {
      final detail = await StudentPortalApi.getCourseDetail(_courseId);
      if (!mounted) return;
      if (detail['title'] is String && (detail['title'] as String).isNotEmpty) {
        _courseTitle = detail['title'] as String;
      }
      final rawBase = detail['basePrice'] ?? detail['price'];
      if (rawBase is num && rawBase > 0) {
        _fallbackPrice = rawBase.toDouble();
      } else if (rawBase is String) {
        final parsed = double.tryParse(rawBase);
        if (parsed != null && parsed > 0) _fallbackPrice = parsed;
      }
      if (detail['paymentPlanTemplates'] is List) {
        final fetchedPlans = (detail['paymentPlanTemplates'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        if (fetchedPlans.isNotEmpty) {
          _plans = fetchedPlans;
        }
      }
    } catch (_) {
      // Keep passed plans or offline fallback
    } finally {
      if (mounted) {
        if (_plans.isNotEmpty && _selectedPlanId == null) {
          _selectedPlanId = (_plans.first['id'] ?? '').toString();
        }
        setState(() => _loading = false);
      }
    }
  }

  double _parseAmount(dynamic raw, double fallback) {
    if (raw is num) return raw.toDouble();
    if (raw is String) return double.tryParse(raw) ?? fallback;
    return fallback;
  }

  List<Map<String, dynamic>> get _effectivePlans {
    if (_plans.isNotEmpty) return _plans;
    return [
      {
        'id': 'offline_full',
        'name': 'Full Payment Plan',
        'planType': 'FULL',
        'installmentCount': 1,
        'totalAmount': _fallbackPrice,
        'currency': 'INR',
        'gracePeriodDays': 0,
        'isOfflinePreview': true,
      },
    ];
  }

  Future<void> _continueWithPlan(Map<String, dynamic> plan) async {
    if (_enrolling) return;
    final planId = (plan['id'] ?? '').toString();
    final totalAmt = _parseAmount(plan['totalAmount'], _fallbackPrice);
    final isOfflinePreview = plan['isOfflinePreview'] == true;

    if (isOfflinePreview || _courseId.isEmpty || planId.isEmpty) {
      Navigator.of(context).pushNamed(
        AppRouter.checkout,
        arguments: {
          'courseId': _courseId,
          'courseTitle': _courseTitle,
          'amount': totalAmt,
        },
      );
      return;
    }

    setState(() => _enrolling = true);
    try {
      final enr = await StudentPortalApi.initiateEnrollment(
        courseId: _courseId,
        paymentPlanTemplateId: planId,
      );
      if (!mounted) return;
      final enrId = (enr['id'] ?? '').toString();
      final installments = enr['installments'] is List
          ? (enr['installments'] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
          : const <Map<String, dynamic>>[];
      final firstInst = installments.isNotEmpty ? installments.first : null;
      final firstAmt = _parseAmount(
        firstInst?['amount'] ?? enr['purchasedPriceSnapshot'],
        totalAmt,
      );
      final seq = (firstInst?['sequenceNumber'] is num)
          ? (firstInst!['sequenceNumber'] as num).toInt()
          : 1;

      Navigator.of(context).pushReplacementNamed(
        AppRouter.checkout,
        arguments: {
          'enrollmentId': enrId,
          'installmentSequenceNumber': seq,
          'courseTitle': _courseTitle,
          'amount': firstAmt,
        },
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(StudentPortalApi.errorMessage(e)),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.badgeRed,
        ),
      );
    } finally {
      if (mounted) setState(() => _enrolling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final plans = _effectivePlans;
    final selectedId = _selectedPlanId ?? (plans.first['id'] ?? '').toString();
    final activePlan = plans.firstWhere(
      (p) => (p['id'] ?? '').toString() == selectedId,
      orElse: () => plans.first,
    );
    final activeTotal = _parseAmount(activePlan['totalAmount'], _fallbackPrice);
    final cashbackHint = (activeTotal * 0.02).round().clamp(15, 250);

    return Scaffold(
      backgroundColor: const Color(0xFF0A0F1D),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0F1D),
        foregroundColor: Colors.white,
        centerTitle: true,
        title: const Text(
          'Choose A Plan',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                color: const Color(0xFF2B2110),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.monetization_on_rounded,
                      color: Color(0xFFF59E0B),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Use Saampark Wallet Cash or pay via Razorpay • Save up to ₹$cashbackHint',
                        style: const TextStyle(
                          color: Color(0xFFFDE68A),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                        children: [
                          Text(
                            _courseTitle,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ...plans.asMap().entries.map((entry) {
                            final idx = entry.key;
                            final plan = entry.value;
                            final id = (plan['id'] ?? '').toString();
                            final name =
                                (plan['name'] ?? 'Payment Plan').toString();
                            final planType =
                                (plan['planType'] ?? 'FULL').toString();
                            final instCount = (plan['installmentCount'] is num)
                                ? (plan['installmentCount'] as num).toInt()
                                : 1;
                            final graceDays = (plan['gracePeriodDays'] is num)
                                ? (plan['gracePeriodDays'] as num).toInt()
                                : 0;
                            final total = _parseAmount(
                              plan['totalAmount'],
                              _fallbackPrice,
                            );
                            final perInst =
                                instCount > 1 ? (total / instCount) : total;
                            final selected = id == selectedId;
                            final accent = planType == 'FULL'
                                ? AppColors.walletPillBg
                                : (idx == 1
                                    ? AppColors.royalBlue
                                    : const Color(0xFFD97706));
                            final badgeLabel = planType == 'FULL'
                                ? 'BEST VALUE • ONE-TIME'
                                : 'FLEXIBLE • $instCount INSTALLMENTS';

                            final features = <String>[
                              'Full Live + Recorded Classes Access',
                              'Study Materials, Notes & PDF Library',
                              'CBT Exams, Assignments & Analytics',
                              'AI Doubt Solver & Teacher Doubt Support',
                              if (instCount > 1)
                                'Pay ₹${perInst.toStringAsFixed(0)} × $instCount installments ($graceDays days grace)'
                              else
                                'Single GST-inclusive payment (SAC 999293)',
                            ];

                            return GestureDetector(
                              onTap: () => setState(() => _selectedPlanId = id),
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: selected ? accent : Colors.white24,
                                    width: selected ? 2.5 : 1,
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 6,
                                      ),
                                      color: accent,
                                      child: Text(
                                        '• $badgeLabel •',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.6,
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Icon(
                                                planType == 'FULL'
                                                    ? Icons.verified_rounded
                                                    : Icons
                                                        .calendar_month_rounded,
                                                color: accent,
                                                size: 24,
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  name,
                                                  style: const TextStyle(
                                                    fontSize: 17.5,
                                                    fontWeight: FontWeight.w800,
                                                    color: AppColors
                                                        .lightTextPrimary,
                                                  ),
                                                ),
                                              ),
                                              Text(
                                                '₹${total.toStringAsFixed(0)}',
                                                style: const TextStyle(
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.w900,
                                                  color: AppColors
                                                      .lightTextPrimary,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Icon(
                                                selected
                                                    ? Icons.check_circle_rounded
                                                    : Icons
                                                        .radio_button_unchecked_rounded,
                                                color: selected
                                                    ? AppColors.lightTextPrimary
                                                    : AppColors
                                                        .lightTextSecondary,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 12),
                                          Container(
                                            width: double.infinity,
                                            padding: const EdgeInsets.all(12),
                                            decoration: BoxDecoration(
                                              color: accent.withValues(
                                                alpha: 0.08,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                            ),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: features
                                                  .map(
                                                    (f) => Padding(
                                                      padding:
                                                          const EdgeInsets
                                                              .symmetric(
                                                        vertical: 4,
                                                      ),
                                                      child: Row(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: [
                                                          Icon(
                                                            Icons.check_rounded,
                                                            size: 16,
                                                            color: accent,
                                                          ),
                                                          const SizedBox(
                                                            width: 8,
                                                          ),
                                                          Expanded(
                                                            child: Text(
                                                              f,
                                                              style:
                                                                  const TextStyle(
                                                                fontSize: 13,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w600,
                                                                color: AppColors
                                                                    .lightTextPrimary,
                                                              ),
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  )
                                                  .toList(),
                                            ),
                                          ),
                                          if (selected) ...[
                                            const SizedBox(height: 14),
                                            SizedBox(
                                              width: double.infinity,
                                              height: 48,
                                              child: FilledButton(
                                                style: FilledButton.styleFrom(
                                                  backgroundColor:
                                                      const Color(0xFF1A222E),
                                                  foregroundColor: Colors.white,
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      12,
                                                    ),
                                                  ),
                                                ),
                                                onPressed: _enrolling
                                                    ? null
                                                    : () =>
                                                        _continueWithPlan(plan),
                                                child: Text(
                                                  _enrolling
                                                      ? 'Creating Enrollment...'
                                                      : 'Continue with $name',
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 14.5,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
              ),
            ],
          ),
          if (_enrolling)
            Container(
              color: Colors.black.withValues(alpha: 0.45),
              child: const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }
}
