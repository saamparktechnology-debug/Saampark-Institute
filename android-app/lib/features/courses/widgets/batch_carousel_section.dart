import 'package:material_ui/material_ui.dart';

import '../../../app/app_router.dart';
import '../../../core/constants/app_colors.dart';

class BatchCarouselItem {
  const BatchCarouselItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.language,
    required this.level,
    required this.price,
    required this.enrolled,
    this.paymentPlanTemplates = const [],
  });

  final String id;
  final String title;
  final String subtitle;
  final String category;
  final String language;
  final String level;
  final double price;
  final bool enrolled;
  final List<Map<String, dynamic>> paymentPlanTemplates;
}

class BatchCarouselSection extends StatefulWidget {
  const BatchCarouselSection({
    super.key,
    required this.title,
    required this.items,
    this.activeFilterCount = 0,
    this.onFilterTap,
  });

  final String title;
  final List<BatchCarouselItem> items;
  final int activeFilterCount;
  final VoidCallback? onFilterTap;

  @override
  State<BatchCarouselSection> createState() => _BatchCarouselSectionState();
}

class _BatchCarouselSectionState extends State<BatchCarouselSection> {
  late final PageController _pageController;
  int _activePage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.88);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final items = widget.items;
    if (items.isEmpty) return const SizedBox.shrink();

    final safePage = _activePage.clamp(0, items.length - 1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.title,
                style: TextStyle(
                  fontSize: 17.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.titleText(context),
                ),
              ),
            ),
            if (widget.onFilterTap != null)
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: widget.onFilterTap,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.card(context),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.cardOutline(context)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.activeFilterCount > 0
                            ? 'Filter (${widget.activeFilterCount})'
                            : 'Filter',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.titleText(context),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Icon(
                        Icons.tune_rounded,
                        size: 15,
                        color: AppColors.titleText(context),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 368,
          child: PageView.builder(
            controller: _pageController,
            padEnds: false,
            itemCount: items.length,
            onPageChanged: (index) => setState(() => _activePage = index),
            itemBuilder: (context, index) {
              final item = items[index];
              final mrp = (item.price * 1.85).roundToDouble();
              final savePct = mrp > item.price && item.price > 0
                  ? (((mrp - item.price) / mrp) * 100).round()
                  : 0;

              return Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.card(context),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.cardOutline(context)),
                    boxShadow: isDark
                        ? null
                        : [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Stack(
                        children: [
                          Container(
                            height: 118,
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Color(0xFF1D4ED8),
                                  Color(0xFF173B7A),
                                  Color(0xFF0F2B5C),
                                ],
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFBBF24),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    item.category,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Color(0xFF17243A),
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  item.title.toUpperCase(),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.3,
                                    height: 1.15,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Positioned(
                            top: 10,
                            right: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: item.enrolled
                                    ? AppColors.emeraldAccent
                                    : const Color(0xFF991B1B),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                item.enrolled ? 'ENROLLED' : 'NEW BATCH',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  _PillTag(label: item.language),
                                  _PillTag(label: item.level),
                                  const _PillTag(label: 'Full Syllabus'),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                item.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  height: 1.22,
                                  color: AppColors.titleText(context),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.subText(context),
                                ),
                              ),
                              const Spacer(),
                              Row(
                                children: [
                                  Text(
                                    '₹${item.price.toStringAsFixed(0)}',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w900,
                                      color: AppColors.titleText(context),
                                    ),
                                  ),
                                  if (savePct > 0) ...[
                                    const SizedBox(width: 7),
                                    Text(
                                      '₹${mrp.toStringAsFixed(0)}',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.subText(context),
                                        decoration: TextDecoration.lineThrough,
                                      ),
                                    ),
                                    const SizedBox(width: 7),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.emeraldAccent,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        'SAVE $savePct%',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: FilledButton(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: AppColors.royalBlue,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 10,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                      onPressed: () {
                                        if (item.enrolled) {
                                          Navigator.of(context).pushNamed(
                                            AppRouter.courseDetails,
                                            arguments: item.id,
                                          );
                                        } else {
                                          Navigator.of(context).pushNamed(
                                            AppRouter.planSelection,
                                            arguments: {
                                              'courseId': item.id,
                                              'courseTitle': item.title,
                                              'price': item.price,
                                              'paymentPlanTemplates':
                                                  item.paymentPlanTemplates,
                                            },
                                          );
                                        }
                                      },
                                      child: Text(
                                        item.enrolled
                                            ? 'Open Batch'
                                            : 'Buy now',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: OutlinedButton(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppColors.royalBlue,
                                        side: const BorderSide(
                                          color: AppColors.royalBlue,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 10,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                      onPressed: () =>
                                          Navigator.of(context).pushNamed(
                                        AppRouter.courseDetails,
                                        arguments: item.id,
                                      ),
                                      child: const Text(
                                        'View details',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.surfaceLight.withValues(alpha: 0.65)
                              : const Color(0xFFF8FAFC),
                          border: Border(
                            top: BorderSide(
                              color: AppColors.cardOutline(context),
                            ),
                          ),
                        ),
                        child: GestureDetector(
                          onTap: () => Navigator.of(context)
                              .pushNamed(AppRouter.support),
                          child: RichText(
                            textAlign: TextAlign.center,
                            text: TextSpan(
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.subText(context),
                              ),
                              children: const [
                                TextSpan(text: 'Have questions? '),
                                TextSpan(
                                  text: 'Talk to counsellor',
                                  style: TextStyle(
                                    color: AppColors.royalBlue,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        if (items.length > 1) ...[
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(items.length.clamp(0, 6), (i) {
              final active = i == safePage;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: active ? 16 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: active
                      ? AppColors.royalBlue
                      : AppColors.subText(context).withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(6),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }
}

class _PillTag extends StatelessWidget {
  const _PillTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.chipBg(context),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppColors.chipText(context),
        ),
      ),
    );
  }
}
