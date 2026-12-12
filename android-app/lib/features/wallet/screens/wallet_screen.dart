import 'package:material_ui/material_ui.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../../../app/app_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localization.dart';
import '../../../core/services/student_portal_api.dart';
import '../../../shared/widgets/app_drawer.dart';
import '../../../shared/widgets/saampark_ui_kit.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({
    super.key,
    this.onThemeModeChanged,
  });

  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  late final Razorpay _razorpay;

  bool _loading = true;
  bool _processingPayment = false;
  bool _autoSheetOpened = false;

  double _walletBalance = 0;
  double _reservedBalance = 0;
  List<Map<String, dynamic>> _redemptions = const [];
  List<Map<String, dynamic>> _enrollments = const [];
  List<Map<String, dynamic>> _courses = const [];

  String? _activeEnrollmentId;
  int _activeInstallmentSeq = 1;
  String? _activeOrderId;

  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _onPaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _onPaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _onExternalWallet);
    _loadWalletData();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_autoSheetOpened) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is Map && args['enrollmentId'] != null) {
        _autoSheetOpened = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _openInstallmentCheckoutSheet(
            enrollmentId: args['enrollmentId'].toString(),
            installmentSequenceNumber: (args['installmentSequenceNumber'] is num)
                ? (args['installmentSequenceNumber'] as num).toInt()
                : 1,
            courseTitle: (args['courseTitle'] ?? 'Course Installment').toString(),
            amount: (args['amount'] is num)
                ? (args['amount'] as num).toDouble()
                : double.tryParse((args['amount'] ?? '0').toString()) ?? 0,
          );
        });
      } else if (args is Map && args['quickBuyCourse'] is Map) {
        _autoSheetOpened = true;
        final courseMap = Map<String, dynamic>.from(args['quickBuyCourse'] as Map);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _initiateCoursePlanEnrollment(courseMap);
        });
      }
    }
  }

  @override
  void dispose() {
    _razorpay.clear();
    super.dispose();
  }

  Future<void> _loadWalletData() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        StudentPortalApi.fetchRouteData('/wallet')
            .catchError((_) => const <Map<String, dynamic>>[]),
        StudentPortalApi.fetchRouteData('/redeem-wallet')
            .catchError((_) => const <Map<String, dynamic>>[]),
        StudentPortalApi.fetchRouteData('/enrollments')
            .catchError((_) => const <Map<String, dynamic>>[]),
        StudentPortalApi.fetchRouteData('/courses')
            .catchError((_) => const <Map<String, dynamic>>[]),
      ]);

      if (!mounted) return;
      final wallet =
          results[0].isNotEmpty ? results[0].first : const <String, dynamic>{};

      double parseNum(dynamic raw) {
        if (raw is num) return raw.toDouble();
        if (raw is String) return double.tryParse(raw) ?? 0;
        return 0;
      }

      setState(() {
        _walletBalance =
            parseNum(wallet['availableBalance'] ?? wallet['balance']);
        _reservedBalance = parseNum(wallet['reservedBalance']);
        _redemptions = results[1];
        _enrollments = results[2];
        _courses = results[3];
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? AppColors.badgeRed : AppColors.navyPrimary,
      ),
    );
  }

  // -------------------- RAZORPAY HANDLERS --------------------

  Future<void> _startRazorpayCheckout({
    required String enrollmentId,
    required int installmentSequenceNumber,
    required String courseTitle,
    required double baseAmount,
    bool useWallet = false,
  }) async {
    setState(() => _processingPayment = true);
    try {
      final order = await StudentPortalApi.createRazorpayOrder(
        enrollmentId: enrollmentId,
        installmentSequenceNumber: installmentSequenceNumber,
        useWalletBalance: useWallet,
      );

      // If wallet balance covered 100% of the installment on backend
      if (order['paidViaWallet'] == true) {
        _showSnack('Installment paid completely using Wallet balance!');
        await _loadWalletData();
        return;
      }

      final orderId =
          (order['providerOrderId'] ?? order['orderId'] ?? '').toString();
      final keyId =
          (order['razorpayKeyId'] ?? order['keyId'] ?? '').toString();
      final amountPaise = order['amountInPaise'] is num
          ? (order['amountInPaise'] as num).toInt()
          : (baseAmount.clamp(1, 999999) * 100).round();

      if (orderId.isEmpty || keyId.isEmpty) {
        _showSnack('Payment order initialized on server. Refreshing status...');
        await _loadWalletData();
        return;
      }

      _activeEnrollmentId = enrollmentId;
      _activeInstallmentSeq = installmentSequenceNumber;
      _activeOrderId = orderId;

      final options = <String, dynamic>{
        'key': keyId,
        'amount': amountPaise,
        'order_id': orderId,
        'name': 'Saampark Institute Private Limited',
        'description': '$courseTitle · Installment #$installmentSequenceNumber',
        'currency': (order['currency'] ?? 'INR').toString(),
        'prefill': {
          'name': (order['studentName'] ?? '').toString(),
          'email': (order['studentEmail'] ?? '').toString(),
          'contact': (order['studentPhone'] ?? '').toString(),
        },
        'theme': {'color': '#173B7A'},
        'retry': {'enabled': true, 'max_count': 2},
      };

      _razorpay.open(options);
    } catch (e) {
      _showSnack(StudentPortalApi.errorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _processingPayment = false);
    }
  }

  Future<void> _onPaymentSuccess(PaymentSuccessResponse response) async {
    final enrollmentId = _activeEnrollmentId;
    if (enrollmentId == null || enrollmentId.isEmpty) return;

    setState(() => _processingPayment = true);
    try {
      await StudentPortalApi.verifyRazorpayPayment(
        enrollmentId: enrollmentId,
        installmentSequenceNumber: _activeInstallmentSeq,
        razorpayOrderId: response.orderId ?? _activeOrderId ?? '',
        razorpayPaymentId: response.paymentId ?? '',
        razorpaySignature: response.signature ?? '',
      );
      _showSnack('Payment verified! Installment marked PAID & GST Invoice issued.');
      await _loadWalletData();
    } catch (e) {
      _showSnack(
        'Payment captured (${response.paymentId}), verification pending: ${StudentPortalApi.errorMessage(e)}',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _processingPayment = false);
    }
  }

  void _onPaymentError(PaymentFailureResponse response) {
    _showSnack(
      response.message ?? 'Payment cancelled or failed.',
      isError: true,
    );
  }

  void _onExternalWallet(ExternalWalletResponse response) {
    _showSnack('External wallet selected: ${response.walletName ?? ''}');
  }

  // -------------------- INSTALLMENT CHECKOUT SHEET --------------------

  void _openInstallmentCheckoutSheet({
    required String enrollmentId,
    required int installmentSequenceNumber,
    required String courseTitle,
    required double amount,
  }) {
    bool useWallet = _walletBalance > 0;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            // Backend uses 18% GST-inclusive pricing (SAC 999293)
            final taxableValue = amount / 1.18;
            final gstIncluded = amount - taxableValue;
            final walletApplied = useWallet
                ? (_walletBalance < amount ? _walletBalance : amount)
                : 0.0;
            final netPayable = (amount - walletApplied).clamp(0.0, double.infinity);

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: Container(
                padding: const EdgeInsets.fromLTRB(22, 14, 22, 26),
                decoration: BoxDecoration(
                  color: AppColors.card(ctx),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                ),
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
                    const SizedBox(height: 16),
                    Text(
                      'Razorpay Installment Checkout',
                      style: TextStyle(
                        fontSize: 18.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.titleText(ctx),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$courseTitle · Installment #$installmentSequenceNumber',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.royalBlue,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Wallet Toggle
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.tileGreenBg.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.walletPillBg.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.account_balance_wallet_rounded,
                            color: AppColors.walletPillBg,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Use Wallet Balance (₹${_walletBalance.toStringAsFixed(0)})',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.titleText(ctx),
                                  ),
                                ),
                                Text(
                                  walletApplied > 0
                                      ? 'Deducts ₹${walletApplied.toStringAsFixed(2)} from wallet'
                                      : 'No wallet balance available',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.subText(ctx),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: useWallet,
                            activeThumbColor: AppColors.walletPillBg,
                            onChanged: _walletBalance > 0
                                ? (v) => setSheet(() => useWallet = v)
                                : null,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // GST-Inclusive Tax Invoice Preview (SAC 999293)
                    _PriceRow(
                      label: 'Taxable Fee Value',
                      value: '₹${taxableValue.toStringAsFixed(2)}',
                    ),
                    _PriceRow(
                      label: 'GST Included (18% · SAC 999293)',
                      value: '₹${gstIncluded.toStringAsFixed(2)}',
                    ),
                    _PriceRow(
                      label: 'Gross Installment Amount',
                      value: '₹${amount.toStringAsFixed(2)}',
                    ),
                    if (walletApplied > 0)
                      _PriceRow(
                        label: 'Wallet Credit Applied',
                        value: '- ₹${walletApplied.toStringAsFixed(2)}',
                        valueColor: AppColors.walletPillBg,
                      ),
                    const Divider(height: 18),
                    _PriceRow(
                      label: 'Net Payable Now',
                      value: '₹${netPayable.toStringAsFixed(2)}',
                      bold: true,
                    ),

                    const SizedBox(height: 18),

                    Container(
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(26),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(26),
                          onTap: () {
                            Navigator.of(ctx).pop();
                            _startRazorpayCheckout(
                              enrollmentId: enrollmentId,
                              installmentSequenceNumber:
                                  installmentSequenceNumber,
                              courseTitle: courseTitle,
                              baseAmount: amount,
                              useWallet: useWallet,
                            );
                          },
                          child: Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  netPayable <= 0
                                      ? 'Complete via Wallet'
                                      : 'Pay ₹${netPayable.toStringAsFixed(0)} via Razorpay',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 18,
                                  color: Colors.white,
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
            );
          },
        );
      },
    );
  }

  // -------------------- UPI REDEMPTION SHEET --------------------

  void _openRedeemSheet() {
    final amountCtrl = TextEditingController();
    final upiCtrl = TextEditingController();
    bool busy = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Redeem Wallet to UPI',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.titleText(ctx),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Available Balance: ₹${_walletBalance.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.subText(ctx),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: amountCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: context.t('Amount (INR)'),
                      prefixIcon: Icon(Icons.currency_rupee_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: upiCtrl,
                    decoration: InputDecoration(
                      labelText: context.t('UPI ID'),
                      hintText: 'student@upi',
                      prefixIcon: Icon(Icons.account_balance_outlined),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: busy
                        ? null
                        : () async {
                            final amt = double.tryParse(amountCtrl.text.trim()) ?? 0;
                            final upi = upiCtrl.text.trim();
                            if (amt <= 0 || amt > _walletBalance || !upi.contains('@')) {
                              _showSnack(
                                'Enter a valid amount within balance and UPI ID.',
                                isError: true,
                              );
                              return;
                            }
                            setSheet(() => busy = true);
                            try {
                              await StudentPortalApi.requestUpiRedemption(
                                amount: amt,
                                upiId: upi,
                              );
                              if (!ctx.mounted) return;
                              Navigator.of(ctx).pop();
                              _showSnack('UPI redemption request submitted!');
                              await _loadWalletData();
                            } catch (e) {
                              _showSnack(
                                StudentPortalApi.errorMessage(e),
                                isError: true,
                              );
                            } finally {
                              setSheet(() => busy = false);
                            }
                          },
                    child: Text(busy ? 'Submitting...' : 'Request UPI Payout'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  List<Map<String, dynamic>> _extractCoursePlans(Map<String, dynamic> course) {
    if (course['paymentPlanTemplates'] is List &&
        (course['paymentPlanTemplates'] as List).isNotEmpty) {
      return (course['paymentPlanTemplates'] as List)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    final summary = course['paymentPlansSummary'];
    if (summary is Map && summary['plans'] is List) {
      return (summary['plans'] as List)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    final payOpts = course['paymentOptions'];
    if (payOpts is Map && payOpts['plans'] is List) {
      return (payOpts['plans'] as List)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return const [];
  }

  Future<void> _initiateCoursePlanEnrollment(Map<String, dynamic> course) async {
    var plans = _extractCoursePlans(course);
    final courseId = (course['id'] ?? '').toString();
    final courseTitle = (course['title'] ?? 'Course').toString();

    if (plans.isEmpty && courseId.isNotEmpty) {
      setState(() => _processingPayment = true);
      try {
        final full = await StudentPortalApi.getCourseDetail(courseId);
        plans = _extractCoursePlans(full);
      } catch (_) {
        // ignore
      } finally {
        if (mounted) setState(() => _processingPayment = false);
      }
    }

    if (plans.isEmpty) {
      _showSnack('No active payment plan configured for this course yet.');
      return;
    }

    if (plans.length == 1) {
      await _enrollAndOpenCheckout(
        courseId: courseId,
        courseTitle: courseTitle,
        planId: (plans.first['id'] ?? '').toString(),
      );
      return;
    }

    if (!mounted) return;
    String selectedPlanId = (plans.first['id'] ?? '').toString();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.cardOutline(context),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Simple Checkout',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.titleText(context),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      courseTitle,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.subText(context),
                      ),
                    ),
                    const SizedBox(height: 14),
                    ...plans.map((p) {
                      final pid = (p['id'] ?? '').toString();
                      final pname = (p['name'] ?? 'Fee Plan').toString();
                      final ptype = (p['planType'] ?? 'FULL').toString();
                      final pamt = (p['totalAmount'] ?? p['totalPriceInr'] ?? '0').toString();
                      final instCount = p['installmentCount'] ?? 1;
                      final active = selectedPlanId == pid;
                      return GestureDetector(
                        onTap: () => setSheet(() => selectedPlanId = pid),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.royalBlue.withValues(alpha: 0.10)
                                : AppColors.scaffold(context),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: active
                                  ? AppColors.royalBlue
                                  : AppColors.cardOutline(context),
                              width: active ? 1.6 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                active
                                    ? Icons.radio_button_checked_rounded
                                    : Icons.radio_button_off_rounded,
                                color: active
                                    ? AppColors.royalBlue
                                    : AppColors.subText(context),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      pname,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14,
                                        color: AppColors.titleText(context),
                                      ),
                                    ),
                                    Text(
                                      ptype == 'INSTALLMENT'
                                          ? '$instCount Easy Installments · incl. 18% GST'
                                          : 'One-Time Full Payment · incl. 18% GST',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.subText(context),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '₹$pamt',
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15.5,
                                  color: AppColors.titleText(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _enrollAndOpenCheckout(
                          courseId: courseId,
                          courseTitle: courseTitle,
                          planId: selectedPlanId,
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.royalBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Continue to Pay',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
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

  Future<void> _enrollAndOpenCheckout({
    required String courseId,
    required String courseTitle,
    required String planId,
  }) async {
    setState(() => _processingPayment = true);
    try {
      final enr = await StudentPortalApi.initiateEnrollment(
        courseId: courseId,
        paymentPlanTemplateId: planId,
      );
      if (!mounted) return;
      final enrId = (enr['id'] ?? '').toString();
      final installments = enr['installments'] is List
          ? (enr['installments'] as List).whereType<Map>().toList()
          : const [];
      final firstInst = installments.isNotEmpty ? installments.first : null;
      final amt = double.tryParse(
            (firstInst?['amount'] ?? enr['purchasedPriceSnapshot'] ?? '0')
                .toString(),
          ) ??
          0;
      await _loadWalletData();
      if (!mounted || enrId.isEmpty) return;
      _openInstallmentCheckoutSheet(
        enrollmentId: enrId,
        installmentSequenceNumber: 1,
        courseTitle: courseTitle,
        amount: amt,
      );
    } catch (e) {
      _showSnack(StudentPortalApi.errorMessage(e), isError: true);
    } finally {
      if (mounted) setState(() => _processingPayment = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Extract all pending / overdue installments across student enrollments
    final dueInstallments = <Map<String, dynamic>>[];
    for (final enr in _enrollments) {
      final title = (enr['courseTitle'] ??
              (enr['course'] is Map ? enr['course']['title'] : 'Course'))
          .toString();
      final enrId = (enr['id'] ?? '').toString();
      final insts = enr['installments'] is List
          ? (enr['installments'] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
          : <Map<String, dynamic>>[];
      for (final inst in insts) {
        final st = (inst['status'] ?? '').toString().toUpperCase();
        if (st == 'PENDING' || st == 'OVERDUE') {
          dueInstallments.add({
            ...inst,
            'enrollmentId': enrId,
            'courseTitle': title,
          });
        }
      }
    }

    return Scaffold(
      backgroundColor: AppColors.scaffold(context),
      appBar: AppBar(
        title: Text(context.t('Fees, Installments & Wallet')),
        actions: [
          IconButton(
            tooltip: context.t('Payment History'),
            icon: const Icon(Icons.receipt_long_outlined),
            onPressed: () =>
                Navigator.of(context).pushNamed(AppRouter.paymentHistory),
          ),
        ],
      ),
      drawer: AppDrawer(
        currentRoute: AppRouter.wallet,
        onThemeModeChanged: widget.onThemeModeChanged,
        walletBalance: _walletBalance,
      ),
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: _loadWalletData,
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // Wallet Balance Hero Card
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: AppColors.headerGradient,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Available Wallet Balance',
                              style: TextStyle(
                                color: Color(0xFFDCE7FF),
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '₹${_walletBalance.toStringAsFixed(2)}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 30,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (_reservedBalance > 0) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Reserved for payout: ₹${_reservedBalance.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  color: Color(0xFFDCE7FF),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: FilledButton.icon(
                                    style: ButtonStyle(
                                      backgroundColor:
                                          WidgetStateProperty.resolveWith((states) {
                                        if (states.contains(WidgetState.disabled)) {
                                          return const Color(0xFFF59E0B)
                                              .withValues(alpha: 0.42);
                                        }
                                        return const Color(0xFFF59E0B);
                                      }),
                                      foregroundColor:
                                          WidgetStateProperty.resolveWith((states) {
                                        if (states.contains(WidgetState.disabled)) {
                                          return Colors.white.withValues(alpha: 0.92);
                                        }
                                        return const Color(0xFF0B132B);
                                      }),
                                      side: WidgetStateProperty.all(
                                        const BorderSide(
                                          color: Color(0xFFFBBF24),
                                          width: 1.2,
                                        ),
                                      ),
                                    ),
                                    onPressed: _walletBalance > 0
                                        ? _openRedeemSheet
                                        : () => _showSnack(
                                              'Add or earn wallet balance to redeem via UPI.',
                                            ),
                                    icon: const Icon(
                                      Icons.currency_rupee_rounded,
                                      size: 18,
                                    ),
                                    label: Text(
                                      context.t('Redeem UPI'),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.white,
                                      side: const BorderSide(
                                        color: Colors.white54,
                                      ),
                                    ),
                                    onPressed: () => Navigator.of(context)
                                        .pushNamed(AppRouter.paymentHistory),
                                    icon: const Icon(
                                      Icons.receipt_long_outlined,
                                      size: 18,
                                    ),
                                    label: Text(context.t('GST Invoices')),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 22),

                      // Pending / Overdue Installments Section
                      SaamparkSectionHeader(
                        title: 'Due Installments (${dueInstallments.length})',
                      ),
                      const SizedBox(height: 10),

                      if (dueInstallments.isEmpty)
                        SaamparkCard(
                          child: Row(
                            children: [
                              const Icon(
                                Icons.check_circle_outline_rounded,
                                color: AppColors.walletPillBg,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'All enrolled installments are up to date!',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.subText(context),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        ...dueInstallments.map((inst) {
                          final seq = (inst['sequenceNumber'] is num)
                              ? (inst['sequenceNumber'] as num).toInt()
                              : 1;
                          final amt =
                              double.tryParse((inst['amount'] ?? '0').toString()) ??
                                  0;
                          final isOverdue = (inst['status'] ?? '')
                                  .toString()
                                  .toUpperCase() ==
                              'OVERDUE';
                          final dueDate = (inst['dueAt'] ?? '').toString();

                          return SaamparkCard(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              inst['courseTitle'].toString(),
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.titleText(
                                                  context,
                                                ),
                                              ),
                                            ),
                                          ),
                                          if (isOverdue)
                                            const SaamparkStatusPill(
                                              label: 'OVERDUE',
                                              backgroundColor:
                                                  AppColors.badgeRed,
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Installment #$seq · ₹${amt.toStringAsFixed(0)} ${dueDate.length >= 10 ? "· Due ${dueDate.substring(0, 10)}" : ""}',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: AppColors.subText(context),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                FilledButton(
                                  onPressed: () =>
                                      _openInstallmentCheckoutSheet(
                                    enrollmentId:
                                        inst['enrollmentId'].toString(),
                                    installmentSequenceNumber: seq,
                                    courseTitle: inst['courseTitle'].toString(),
                                    amount: amt,
                                  ),
                                  child: Text(context.t('Pay Now')),
                                ),
                              ],
                            ),
                          );
                        }),

                      const SizedBox(height: 22),

                      // Available Courses to Enroll
                      if (_courses.isNotEmpty) ...[
                        SaamparkSectionHeader(
                          title: context.t('Enroll in a New Course'),
                        ),
                        const SizedBox(height: 10),
                        ..._courses.take(4).map((c) {
                          final title = (c['title'] ?? 'Course').toString();
                          final plans = c['paymentPlanTemplates'] is List
                              ? (c['paymentPlanTemplates'] as List)
                                  .whereType<Map>()
                                  .toList()
                              : const [];
                          final planPrice = plans.isNotEmpty
                              ? (plans.first['totalAmount'] ??
                                      c['basePrice'] ??
                                      c['price'] ??
                                      '0')
                                  .toString()
                              : (c['basePrice'] ?? c['price'] ?? '0').toString();
                          return SaamparkCard(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        title,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.titleText(context),
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        'Fee: ₹$planPrice (incl. 18% GST)',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: AppColors.subText(context),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                OutlinedButton(
                                  onPressed: () =>
                                      _initiateCoursePlanEnrollment(c),
                                  child: Text(context.t('Enroll')),
                                ),
                              ],
                            ),
                          );
                        }),
                        const SizedBox(height: 14),
                      ],

                      // Recent UPI Redemptions
                      if (_redemptions.isNotEmpty) ...[
                        SaamparkSectionHeader(title: context.t('UPI Payout Requests')),
                        const SizedBox(height: 10),
                        ..._redemptions.map((r) {
                          final st = (r['status'] ?? 'REQUESTED').toString();
                          return SaamparkCard(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '₹${r['amount'] ?? 0} → ${r['upiIdMasked'] ?? r['upiId'] ?? 'UPI'}',
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.titleText(context),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        (r['requestedAt'] ?? '').toString(),
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: AppColors.subText(context),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                SaamparkStatusPill(
                                  label: st,
                                  backgroundColor: st == 'PAID'
                                      ? AppColors.walletPillBg
                                      : AppColors.royalBlue,
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ],
                  ),
          ),
          if (_processingPayment)
            Container(
              color: Colors.black.withValues(alpha: 0.35),
              child: const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({
    required this.label,
    required this.value,
    this.bold = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool bold;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: bold ? 14.5 : 13,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
                color: bold
                    ? AppColors.titleText(context)
                    : AppColors.subText(context),
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: bold ? 15.5 : 13.5,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
              color: valueColor ?? AppColors.titleText(context),
            ),
          ),
        ],
      ),
    );
  }
}
