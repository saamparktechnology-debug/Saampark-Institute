import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';

class SaamparkSearchBar extends StatefulWidget {
  const SaamparkSearchBar({
    super.key,
    required this.onChanged,
    required this.onFilterChanged,
    this.hintText = 'Search courses, notes, classes...',
    this.filters = const [
      'All',
      'Courses',
      'Live Classes',
      'Materials',
      'Assignments',
    ],
    this.initialFilter = 'All',
  });

  final ValueChanged<String> onChanged;
  final ValueChanged<String> onFilterChanged;
  final String hintText;
  final List<String> filters;
  final String initialFilter;

  @override
  State<SaamparkSearchBar> createState() => _SaamparkSearchBarState();
}

class _SaamparkSearchBarState extends State<SaamparkSearchBar> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  late String _selectedFilter;
  bool _showFilters = false;

  @override
  void initState() {
    super.initState();
    _selectedFilter = widget.initialFilter;
    _focusNode.addListener(_handleFocusChange);
  }

  void _handleFocusChange() {
    if (_focusNode.hasFocus && !_showFilters) {
      setState(() => _showFilters = true);
    } else if (!_focusNode.hasFocus && _controller.text.isEmpty && _showFilters) {
      setState(() => _showFilters = false);
    }
  }

  void _clearSearch() {
    _controller.clear();
    widget.onChanged('');
    setState(() {
      _selectedFilter = widget.filters.first;
      if (!_focusNode.hasFocus) _showFilters = false;
    });
    widget.onFilterChanged(_selectedFilter);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: AppColors.card(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _focusNode.hasFocus
                  ? AppColors.royalBlue
                  : AppColors.cardOutline(context),
              width: _focusNode.hasFocus ? 1.5 : 1,
            ),
            boxShadow: isDark
                ? null
                : [
                    BoxShadow(
                      color: AppColors.navyPrimary.withValues(alpha: 0.05),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: TextField(
            controller: _controller,
            focusNode: _focusNode,
            onChanged: (value) {
              if (!_showFilters && value.isNotEmpty) {
                setState(() => _showFilters = true);
              } else {
                setState(() {});
              }
              widget.onChanged(value);
            },
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
              color: AppColors.titleText(context),
            ),
            decoration: InputDecoration(
              hintText: widget.hintText,
              hintStyle: TextStyle(
                fontSize: 13.5,
                color: AppColors.subText(context),
              ),
              prefixIcon: Icon(
                Icons.search_rounded,
                color: _focusNode.hasFocus
                    ? AppColors.royalBlue
                    : AppColors.subText(context),
              ),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_controller.text.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 19),
                      color: AppColors.subText(context),
                      onPressed: _clearSearch,
                    ),
                  IconButton(
                    icon: Icon(
                      Icons.tune_rounded,
                      size: 20,
                      color: _showFilters
                          ? AppColors.navyPrimary
                          : AppColors.subText(context),
                    ),
                    onPressed: () {
                      setState(() => _showFilters = !_showFilters);
                    },
                  ),
                ],
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              filled: false,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 14,
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          child: !_showFilters
              ? const SizedBox.shrink()
              : Padding(
            padding: const EdgeInsets.only(top: 10),
            child: SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: widget.filters.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final filter = widget.filters[index];
                  final isSelected = filter == _selectedFilter;

                  return GestureDetector(
                    onTap: () {
                      setState(() => _selectedFilter = filter);
                      widget.onFilterChanged(filter);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.navyPrimary
                            : AppColors.card(context),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.navyPrimary
                              : AppColors.cardOutline(context),
                        ),
                      ),
                      child: Center(
                        child: Text(
                          filter,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? Colors.white
                                : AppColors.subText(context),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}
