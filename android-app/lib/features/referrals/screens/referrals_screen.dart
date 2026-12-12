import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localization.dart';
import '../../../core/services/student_portal_api.dart';

class ReferralsScreen extends StatefulWidget {
  const ReferralsScreen({super.key, this.onThemeModeChanged});

  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  State<ReferralsScreen> createState() => _ReferralsScreenState();
}

class _ReferralsScreenState extends State<ReferralsScreen> {
  bool _loading = true;
  String? _myCode;
  List<Map<String, dynamic>> _items = const [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final data = await StudentPortalApi.getReferralSummary();
      if (!mounted) return;
      final rawItems = data['items'];
      setState(() {
        _myCode = data['myReferralCode']?.toString();
        _items = rawItems is List
            ? rawItems
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList()
            : const [];
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final code = (_myCode != null && _myCode!.isNotEmpty) ? _myCode! : 'SAAMPARK';

    return Scaffold(
      backgroundColor: AppColors.scaffold(context),
      appBar: AppBar(
        title: Text(context.t('Refer & Earn')),
        backgroundColor: AppColors.navyPrimary,
        foregroundColor: Colors.white,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: AppColors.headerGradient,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'Your Referral Code',
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                        const SizedBox(height: 8),
                        SelectableText(
                          code,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: const BorderSide(color: Colors.white54),
                              ),
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: code));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(context.t('Referral code copied!'))),
                                );
                              },
                              icon: const Icon(Icons.copy_rounded, size: 18),
                              label: Text(context.t('Copy')),
                            ),
                            const SizedBox(width: 12),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.walletPillBg,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () {
                                Share.share(
                                  'Join Saampark Institute Private Limited using my referral code $code to get rewards on your first course!',
                                );
                              },
                              icon: const Icon(Icons.share_rounded, size: 18),
                              label: Text(context.t('Share')),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    '${context.t('My Referrals')} (${_items.length})',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.titleText(context),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_items.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: AppColors.card(context),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        'No referrals yet. Share your code with friends to earn wallet rewards!',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.subText(context)),
                      ),
                    )
                  else
                    ..._items.map((r) => Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.card(context),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.cardOutline(context)),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      (r['referredName'] ?? 'Friend').toString(),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.titleText(context),
                                      ),
                                    ),
                                    Text(
                                      (r['referredEmail'] ?? '').toString(),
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
                                    '₹${r['rewardAmountSnapshot'] ?? 0}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.walletPillBg,
                                    ),
                                  ),
                                  Text(
                                    (r['status'] ?? 'ATTRIBUTED').toString(),
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.subText(context),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        )),
                ],
              ),
            ),
    );
  }
}
