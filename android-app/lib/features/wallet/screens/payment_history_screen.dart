import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../app/app_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localization.dart';
import '../../../core/services/student_portal_api.dart';
import '../../../shared/widgets/app_drawer.dart';
import '../../../shared/widgets/saampark_ui_kit.dart';

class PaymentHistoryScreen extends StatefulWidget {
  const PaymentHistoryScreen({
    super.key,
    this.onThemeModeChanged,
  });

  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  State<PaymentHistoryScreen> createState() => _PaymentHistoryScreenState();
}

class _PaymentHistoryScreenState extends State<PaymentHistoryScreen> {
  bool _loading = true;
  String _filter = 'All'; // All, Paid, Pending
  List<Map<String, dynamic>> _payments = const [];

  @override
  void initState() {
    super.initState();
    _loadPayments();
  }

  Future<void> _loadPayments() async {
    setState(() => _loading = true);
    try {
      final list = await StudentPortalApi.fetchRouteData('/payment-history');
      if (!mounted) return;
      setState(() => _payments = list);
    } catch (_) {
      // Keep empty list cleanly on offline/error
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> get _filteredItems {
    if (_filter == 'All') return _payments;
    return _payments.where((p) {
      final st = (p['status'] ?? '').toString().toUpperCase();
      if (_filter == 'Paid') {
        return st == 'PAID' || st == 'SUCCESS' || st == 'CAPTURED';
      }
      return st == 'CREATED' ||
          st == 'PENDING' ||
          st == 'DUE' ||
          st == 'OVERDUE' ||
          st == 'AUTHORIZED';
    }).toList();
  }

  void _showGstInvoiceSheet(Map<String, dynamic> item) {
    final gst = item['gstInvoice'] is Map
        ? Map<String, dynamic>.from(item['gstInvoice'] as Map)
        : const <String, dynamic>{};
    final receiptNo = (item['receiptNumber'] ?? item['id'] ?? 'N/A').toString();
    final courseTitle = (item['courseTitle'] ?? 'Course Fee').toString();
    final amount = (item['amount'] ?? '0').toString();
    final stateCtrl = TextEditingController(
      text: (gst['placeOfSupplyState'] ?? 'West Bengal').toString(),
    );
    final gstinCtrl = TextEditingController(
      text: (gst['customerGstin'] ?? '').toString(),
    );
    bool savingGst = false;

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
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'GST Tax Invoice / Receipt',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.titleText(ctx),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _KvRow('Receipt No', receiptNo),
                    _KvRow('Course', courseTitle),
                    _KvRow('Provider', (item['provider'] ?? 'RAZORPAY').toString()),
                    _KvRow('Status', (item['status'] ?? 'CAPTURED').toString()),
                    if (gst.isNotEmpty) ...[
                      const Divider(height: 18),
                      _KvRow('SAC Code', (gst['sacCode'] ?? '999293').toString()),
                      _KvRow(
                        'Institute GSTIN',
                        (gst['instituteGstin'] ?? '-').toString(),
                      ),
                      _KvRow(
                        'Place of Supply',
                        (gst['placeOfSupplyState'] ?? '-').toString(),
                      ),
                      _KvRow(
                        'Taxable Value',
                        '₹${gst['taxableValueInr'] ?? amount}',
                      ),
                      if (gst['isIntraState'] == true) ...[
                        _KvRow(
                          'CGST (${gst['cgstRatePercent'] ?? 9}%)',
                          '₹${gst['cgstAmountInr'] ?? '0.00'}',
                        ),
                        _KvRow(
                          'SGST (${gst['sgstRatePercent'] ?? 9}%)',
                          '₹${gst['sgstAmountInr'] ?? '0.00'}',
                        ),
                      ] else
                        _KvRow(
                          'IGST (${gst['igstRatePercent'] ?? 18}%)',
                          '₹${gst['igstAmountInr'] ?? '0.00'}',
                        ),
                      _KvRow(
                        'Total Invoice',
                        '₹${gst['totalInvoiceAmountInr'] ?? amount}',
                        bold: true,
                      ),
                    ] else
                      _KvRow('Amount Paid', '₹$amount', bold: true),

                    const SizedBox(height: 14),
                    TextField(
                      controller: stateCtrl,
                      decoration: InputDecoration(
                        labelText: context.t('Place of Supply State'),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: gstinCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: InputDecoration(
                        labelText: context.t('Customer GSTIN (Optional)'),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Share.share('Saampark Institute Private Limited Tax Invoice\nReceipt: $receiptNo\nCourse: $courseTitle\nTotal: ₹$amount\nSAC: ${gst['sacCode'] ?? '999293'}');
                            },
                            icon: const Icon(Icons.share_outlined, size: 17),
                            label: Text(context.t('Share Receipt')),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            onPressed: savingGst
                                ? null
                                : () async {
                                    final txId = (item['id'] ?? '').toString();
                                    if (txId.isEmpty) return;
                                    setSheet(() => savingGst = true);
                                    try {
                                      await StudentPortalApi
                                          .updatePaymentGstDetails(
                                        transactionId: txId,
                                        placeOfSupplyState: stateCtrl.text,
                                        customerGstin: gstinCtrl.text,
                                      );
                                      if (!ctx.mounted) return;
                                      Navigator.of(ctx).pop();
                                      _loadPayments();
                                    } catch (e) {
                                      if (!mounted) return;
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            StudentPortalApi.errorMessage(e),
                                          ),
                                        ),
                                      );
                                    } finally {
                                      setSheet(() => savingGst = false);
                                    }
                                  },
                            child: Text(savingGst ? 'Saving...' : 'Update GST'),
                          ),
                        ),
                      ],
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
    final list = _filteredItems;

    return Scaffold(
      backgroundColor: AppColors.scaffold(context),
      appBar: AppBar(
        title: Text(context.t('Payment History')),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadPayments,
          ),
        ],
      ),
      drawer: AppDrawer(
        currentRoute: AppRouter.paymentHistory,
        onThemeModeChanged: widget.onThemeModeChanged,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: ['All', 'Paid', 'Pending'].map((tab) {
                final active = _filter == tab;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(tab),
                    selected: active,
                    onSelected: (_) => setState(() => _filter = tab),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadPayments,
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : list.isEmpty
                      ? ListView(
                          padding: const EdgeInsets.all(24),
                          children: [
                            SaamparkCard(
                              child: Column(
                                children: [
                                  const Icon(
                                    Icons.receipt_long_outlined,
                                    size: 40,
                                    color: AppColors.navyPrimary,
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    'No payment transactions yet.',
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.titleText(context),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Your verified Razorpay payments and GST tax invoices will appear here.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.subText(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                          itemCount: list.length,
                          itemBuilder: (_, i) {
                            final item = list[i];
                            final status =
                                (item['status'] ?? 'CAPTURED').toString();
                            final isPaid = status == 'CAPTURED' ||
                                status == 'PAID' ||
                                status == 'SUCCESS';
                            final seq = item['installmentSequenceNumber'];
                            final created =
                                (item['createdAt'] ?? '').toString();

                            return SaamparkCard(
                              margin: const EdgeInsets.only(bottom: 10),
                              onTap: () => _showGstInvoiceSheet(item),
                              child: Row(
                                children: [
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: (isPaid
                                              ? AppColors.walletPillBg
                                              : AppColors.orange)
                                          .withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      isPaid
                                          ? Icons.receipt_long_rounded
                                          : Icons.schedule_rounded,
                                      color: isPaid
                                          ? AppColors.walletPillBg
                                          : AppColors.orange,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          (item['courseTitle'] ?? 'Course Fee')
                                              .toString(),
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.titleText(context),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${seq != null ? "Installment #$seq · " : ""}${created.length >= 10 ? created.substring(0, 10) : status}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: AppColors.subText(context),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        '₹${item['amount'] ?? 0}',
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.titleText(context),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      SaamparkStatusPill(
                                        label: status,
                                        backgroundColor: isPaid
                                            ? AppColors.walletPillBg
                                            : AppColors.orange,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KvRow extends StatelessWidget {
  const _KvRow(this.k, this.v, {this.bold = false});

  final String k;
  final String v;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              k,
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.subText(context),
              ),
            ),
          ),
          Text(
            v,
            style: TextStyle(
              fontSize: bold ? 14 : 12.5,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              color: AppColors.titleText(context),
            ),
          ),
        ],
      ),
    );
  }
}
