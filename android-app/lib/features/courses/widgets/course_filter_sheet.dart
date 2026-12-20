import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';

class CourseFilterSelection {
  const CourseFilterSelection({
    this.level = 'All',
    this.language = 'All',
    this.enrollment = 'All',
    this.status = 'All',
  });

  final String level;
  final String language;
  final String enrollment;
  final String status;

  int get activeCount {
    int count = 0;
    if (level != 'All') count++;
    if (language != 'All') count++;
    if (enrollment != 'All') count++;
    if (status != 'All') count++;
    return count;
  }

  CourseFilterSelection copyWith({
    String? level,
    String? language,
    String? enrollment,
    String? status,
  }) {
    return CourseFilterSelection(
      level: level ?? this.level,
      language: language ?? this.language,
      enrollment: enrollment ?? this.enrollment,
      status: status ?? this.status,
    );
  }
}

Future<CourseFilterSelection?> showCourseFilterSheet(
  BuildContext context, {
  required CourseFilterSelection initial,
}) {
  return showModalBottomSheet<CourseFilterSelection>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _CourseFilterSheetBody(initial: initial),
  );
}

class _CourseFilterSheetBody extends StatefulWidget {
  const _CourseFilterSheetBody({required this.initial});

  final CourseFilterSelection initial;

  @override
  State<_CourseFilterSheetBody> createState() => _CourseFilterSheetBodyState();
}

class _CourseFilterSheetBodyState extends State<_CourseFilterSheetBody> {
  static const List<String> _categories = [
    'Level',
    'Language',
    'Enrollment',
    'Statuses',
  ];

  static const Map<String, List<String>> _options = {
    'Level': ['All', 'Beginner', 'Intermediate', 'Advanced'],
    'Language': ['All', 'English', 'Hinglish', 'Bengali', 'Hindi'],
    'Enrollment': ['All', 'Enrolled', 'Available'],
    'Statuses': ['All', 'Ongoing', 'Completed'],
  };

  String _activeCategory = 'Level';
  late CourseFilterSelection _current;

  @override
  void initState() {
    super.initState();
    _current = widget.initial;
  }

  String _selectedValueFor(String category) {
    switch (category) {
      case 'Level':
        return _current.level;
      case 'Language':
        return _current.language;
      case 'Enrollment':
        return _current.enrollment;
      case 'Statuses':
        return _current.status;
      default:
        return 'All';
    }
  }

  void _updateValue(String category, String value) {
    setState(() {
      switch (category) {
        case 'Level':
          _current = _current.copyWith(level: value);
          break;
        case 'Language':
          _current = _current.copyWith(language: value);
          break;
        case 'Enrollment':
          _current = _current.copyWith(enrollment: value);
          break;
        case 'Statuses':
          _current = _current.copyWith(status: value);
          break;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentOptions = _options[_activeCategory] ?? const ['All'];
    final selectedVal = _selectedValueFor(_activeCategory);

    return Container(
      height: MediaQuery.of(context).size.height * 0.65,
      decoration: BoxDecoration(
        color: AppColors.card(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 16, 14),
            child: Row(
              children: [
                Text(
                  'Sort & Filter Options',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.titleText(context),
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () {
                    setState(() => _current = const CourseFilterSelection());
                  },
                  child: const Text(
                    'Clear filters',
                    style: TextStyle(
                      color: AppColors.badgeRed,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: AppColors.cardOutline(context)),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 128,
                  color: isDark
                      ? AppColors.background
                      : const Color(0xFFF1F5F9),
                  child: ListView.builder(
                    itemCount: _categories.length,
                    itemBuilder: (_, i) {
                      final cat = _categories[i];
                      final active = cat == _activeCategory;
                      final hasVal = _selectedValueFor(cat) != 'All';
                      return InkWell(
                        onTap: () => setState(() => _activeCategory = cat),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 16,
                          ),
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.card(context)
                                : Colors.transparent,
                            border: active
                                ? const Border(
                                    left: BorderSide(
                                      color: AppColors.royalBlue,
                                      width: 3,
                                    ),
                                  )
                                : null,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  cat,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: active
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: active
                                        ? AppColors.titleText(context)
                                        : AppColors.subText(context),
                                  ),
                                ),
                              ),
                              if (hasVal)
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: const BoxDecoration(
                                    color: AppColors.royalBlue,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    itemCount: currentOptions.length,
                    itemBuilder: (_, i) {
                      final opt = currentOptions[i];
                      final selected = opt == selectedVal;
                      return ListTile(
                        onTap: () => _updateValue(_activeCategory, opt),
                        leading: Icon(
                          selected
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_unchecked_rounded,
                          color: selected
                              ? AppColors.royalBlue
                              : AppColors.subText(context),
                        ),
                        title: Text(
                          opt,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: AppColors.titleText(context),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: AppColors.cardOutline(context)),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Close',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(_current),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.royalBlue,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Apply',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
