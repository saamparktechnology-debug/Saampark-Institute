import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/student_portal_api.dart';
import '../../../core/storage/token_storage.dart';

class _GoalOption {
  const _GoalOption({
    required this.name,
    this.categoryId,
    this.description,
    this.courseCount,
    this.icon = Icons.school_rounded,
  });

  final String name;
  final String? categoryId;
  final String? description;
  final int? courseCount;
  final IconData icon;
}

class GoalSelectionScreen extends StatefulWidget {
  const GoalSelectionScreen({super.key, this.currentGoal});

  final String? currentGoal;

  @override
  State<GoalSelectionScreen> createState() => _GoalSelectionScreenState();
}

class _GoalSelectionScreenState extends State<GoalSelectionScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  String _selectedGoal = TokenStorage.defaultGoal;
  bool _loading = true;
  String? _error;
  List<_GoalOption> _backendGoals = const [];

  static const List<_GoalOption> _fallbackGoals = [
    _GoalOption(name: 'CBSE Class 10', icon: Icons.menu_book_rounded),
    _GoalOption(name: 'CBSE Class 12', icon: Icons.school_rounded),
    _GoalOption(name: '11th - IIT JEE', icon: Icons.science_rounded),
    _GoalOption(name: 'NEET UG', icon: Icons.medical_services_outlined),
    _GoalOption(name: 'Programming & Tech', icon: Icons.code_rounded),
    _GoalOption(name: 'Spoken English', icon: Icons.record_voice_over_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final saved = widget.currentGoal ?? await TokenStorage.getSelectedGoal();
    if (mounted) setState(() => _selectedGoal = saved);
    await _loadCategories();
  }

  IconData _pickIcon(String name) {
    final n = name.toLowerCase();
    if (n.contains('jee') || n.contains('science') || n.contains('physics')) {
      return Icons.science_rounded;
    }
    if (n.contains('neet') || n.contains('med') || n.contains('bio')) {
      return Icons.medical_services_outlined;
    }
    if (n.contains('code') ||
        n.contains('python') ||
        n.contains('web') ||
        n.contains('tech') ||
        n.contains('computer')) {
      return Icons.code_rounded;
    }
    if (n.contains('data') || n.contains('excel') || n.contains('ai')) {
      return Icons.bar_chart_rounded;
    }
    if (n.contains('english') || n.contains('spoken') || n.contains('lang')) {
      return Icons.record_voice_over_rounded;
    }
    if (n.contains('bank') || n.contains('ssc') || n.contains('upsc')) {
      return Icons.account_balance_rounded;
    }
    return Icons.school_rounded;
  }

  Future<void> _loadCategories() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final raw = await StudentPortalApi.fetchCourseCategories();
      if (!mounted) return;
      final parsed = raw
          .map((c) {
            final name = (c['name'] ?? '').toString().trim();
            final id = (c['id'] ?? '').toString().trim();
            final countRaw = c['courseCount'];
            final count = countRaw is num ? countRaw.toInt() : null;
            return _GoalOption(
              name: name,
              categoryId: id.isEmpty ? null : id,
              description: (c['description'] ?? '').toString().trim(),
              courseCount: count,
              icon: _pickIcon(name),
            );
          })
          .where((g) => g.name.isNotEmpty)
          .toList();
      setState(() => _backendGoals = parsed);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = StudentPortalApi.errorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _selectGoal(_GoalOption goal) async {
    await TokenStorage.saveSelectedGoal(
      goal.name,
      categoryId: goal.categoryId,
    );
    if (!mounted) return;
    Navigator.of(context).pop(<String, dynamic>{
      'name': goal.name,
      'categoryId': goal.categoryId,
    });
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final source = _backendGoals.isNotEmpty ? _backendGoals : _fallbackGoals;
    final filtered = q.isEmpty
        ? source
        : source
            .where((g) =>
                g.name.toLowerCase().contains(q) ||
                (g.description ?? '').toLowerCase().contains(q))
            .toList();

    final popular = filtered.take(6).toList();

    return Scaffold(
      backgroundColor: AppColors.scaffold(context),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              18,
              MediaQuery.of(context).padding.top + 10,
              18,
              20,
            ),
            decoration: const BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(26),
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: Colors.white,
                      ),
                    ),
                    const Expanded(
                      child: Text(
                        'Select your goal',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Refresh',
                      onPressed: _loadCategories,
                      icon: const Icon(
                        Icons.refresh_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Top educators  •  Full syllabus coverage\nLive mentorship & doubt solving',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFFDCE7FF),
                    fontSize: 13,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _query = v),
                    style: const TextStyle(
                      fontSize: 14.5,
                      color: AppColors.lightTextPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search what do you want to crack',
                      hintStyle: const TextStyle(
                        fontSize: 14,
                        color: AppColors.lightTextSecondary,
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: AppColors.lightTextSecondary,
                      ),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              icon: const Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: AppColors.lightTextSecondary,
                              ),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _query = '');
                              },
                            )
                          : null,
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
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadCategories,
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                      children: [
                        Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                            color: AppColors.card(context),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _selectedGoal == TokenStorage.defaultGoal
                                  ? AppColors.royalBlue
                                  : AppColors.cardOutline(context),
                              width: _selectedGoal == TokenStorage.defaultGoal
                                  ? 1.5
                                  : 1,
                            ),
                          ),
                          child: ListTile(
                            leading: const Icon(
                              Icons.apps_rounded,
                              color: AppColors.royalBlue,
                            ),
                            title: Text(
                              'All Courses & Goals',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.titleText(context),
                              ),
                            ),
                            subtitle: Text(
                              'Show all published Saampark batches',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.subText(context),
                              ),
                            ),
                            trailing: Icon(
                              _selectedGoal == TokenStorage.defaultGoal
                                  ? Icons.check_circle_rounded
                                  : Icons.chevron_right_rounded,
                              color: _selectedGoal == TokenStorage.defaultGoal
                                  ? AppColors.royalBlue
                                  : AppColors.subText(context),
                            ),
                            onTap: () => _selectGoal(
                              _GoalOption(
                                name: TokenStorage.defaultGoal,
                                categoryId: null,
                              ),
                            ),
                          ),
                        ),
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Text(
                              'Showing offline goals ($_error)',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.subText(context),
                              ),
                            ),
                          ),
                        if (popular.isNotEmpty) ...[
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.card(context),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: AppColors.cardOutline(context),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _backendGoals.isNotEmpty
                                      ? 'Saampark Categories (${source.length})'
                                      : 'Popular Goals',
                                  style: TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.titleText(context),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                GridView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: popular.length,
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    crossAxisSpacing: 10,
                                    mainAxisSpacing: 10,
                                    childAspectRatio: 1.65,
                                  ),
                                  itemBuilder: (_, i) {
                                    final item = popular[i];
                                    final isSelected =
                                        item.name == _selectedGoal;
                                    return Material(
                                      color: isSelected
                                          ? AppColors.softBlueBg
                                          : AppColors.scaffold(context),
                                      borderRadius: BorderRadius.circular(14),
                                      clipBehavior: Clip.antiAlias,
                                      child: InkWell(
                                        onTap: () => _selectGoal(item),
                                        child: Container(
                                          padding: const EdgeInsets.all(11),
                                          decoration: BoxDecoration(
                                            borderRadius:
                                                BorderRadius.circular(14),
                                            border: Border.all(
                                              color: isSelected
                                                  ? AppColors.royalBlue
                                                  : AppColors.cardOutline(
                                                      context,
                                                    ),
                                              width: isSelected ? 1.5 : 1,
                                            ),
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Row(
                                                children: [
                                                  Icon(
                                                    item.icon,
                                                    size: 20,
                                                    color: isSelected
                                                        ? AppColors.royalBlue
                                                        : AppColors.navyPrimary,
                                                  ),
                                                  const Spacer(),
                                                  if (item.courseCount != null)
                                                    Text(
                                                      '${item.courseCount} courses',
                                                      style: TextStyle(
                                                        fontSize: 10.5,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: AppColors
                                                            .subText(context),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                              Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      item.name,
                                                      maxLines: 2,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        fontSize: 12.5,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: isSelected
                                                            ? AppColors
                                                                .navyPrimary
                                                            : AppColors
                                                                .titleText(
                                                                context,
                                                              ),
                                                      ),
                                                    ),
                                                  ),
                                                  Icon(
                                                    isSelected
                                                        ? Icons
                                                            .check_circle_rounded
                                                        : Icons
                                                            .chevron_right_rounded,
                                                    size: 16,
                                                    color: isSelected
                                                        ? AppColors.royalBlue
                                                        : AppColors.subText(
                                                            context,
                                                          ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (filtered.length > 6) ...[
                          const SizedBox(height: 14),
                          Container(
                            decoration: BoxDecoration(
                              color: AppColors.card(context),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: AppColors.cardOutline(context),
                              ),
                            ),
                            child: Column(
                              children: filtered.skip(6).map((item) {
                                final selected = item.name == _selectedGoal;
                                return ListTile(
                                  dense: true,
                                  leading: Icon(
                                    item.icon,
                                    size: 20,
                                    color: selected
                                        ? AppColors.royalBlue
                                        : AppColors.subText(context),
                                  ),
                                  title: Text(
                                    item.name,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: selected
                                          ? FontWeight.w700
                                          : FontWeight.w600,
                                      color: selected
                                          ? AppColors.royalBlue
                                          : AppColors.titleText(context),
                                    ),
                                  ),
                                  subtitle: item.courseCount != null
                                      ? Text('${item.courseCount} courses')
                                      : null,
                                  trailing: Icon(
                                    selected
                                        ? Icons.check_circle_rounded
                                        : Icons.chevron_right_rounded,
                                    size: 18,
                                    color: selected
                                        ? AppColors.royalBlue
                                        : AppColors.subText(context),
                                  ),
                                  onTap: () => _selectGoal(item),
                                );
                              }).toList(),
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
