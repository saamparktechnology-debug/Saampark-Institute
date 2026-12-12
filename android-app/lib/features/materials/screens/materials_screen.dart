import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/app_localization.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/student_portal_api.dart';

class MaterialsScreen extends StatefulWidget {
  const MaterialsScreen({super.key, this.onThemeModeChanged});

  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  State<MaterialsScreen> createState() => _MaterialsScreenState();
}

class _MaterialsScreenState extends State<MaterialsScreen> {
  static const List<String> _categories = [
    'ALL',
    'NOTES',
    'SYLLABUS',
    'WORKSHEET',
    'QUESTION_PAPER',
    'FORMULA_SHEET',
    'SLIDES',
    'REFERENCE_BOOK',
  ];

  bool _loading = true;
  String? _error;
  String _selectedCategory = 'ALL';
  String _query = '';
  List<Map<String, dynamic>> _materials = const [];

  @override
  void initState() {
    super.initState();
    _loadMaterials();
  }

  Future<void> _loadMaterials() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await StudentPortalApi.listAccessibleMaterials(
        category: _selectedCategory,
      );
      if (!mounted) return;
      setState(() => _materials = list);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = StudentPortalApi.errorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _resolveUrl(String raw) {
    if (raw.startsWith('http://') || raw.startsWith('https://')) return raw;
    final base = AppConstants.baseUrl.replaceFirst(RegExp(r'/api/v1/?$'), '');
    if (raw.startsWith('/')) return '$base$raw';
    return '$base/$raw';
  }

  Future<void> _openMaterial(Map<String, dynamic> item) async {
    try {
      String url = (item['signedDownloadUrl'] ?? item['previewUrl'] ?? '').toString();
      if (url.isEmpty && item['id'] != null) {
        final info = await StudentPortalApi.getMaterialDownloadInfo(item['id'].toString());
        url = (info['signedDownloadUrl'] ?? info['downloadUrl'] ?? '').toString();
      }
      if (url.isEmpty) {
        _snack('Download link not available for this file.', isError: true);
        return;
      }
      final uri = Uri.parse(_resolveUrl(url));
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) _snack('Could not open PDF/file link.', isError: true);
    } catch (e) {
      _snack(StudentPortalApi.errorMessage(e), isError: true);
    }
  }

  void _snack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? AppColors.badgeRed : AppColors.navyPrimary,
      ),
    );
  }

  String _formatBytes(dynamic bytes) {
    final b = bytes is num ? bytes.toDouble() : (double.tryParse('$bytes') ?? 0);
    if (b <= 0) return 'PDF / File';
    if (b < 1024 * 1024) return '${(b / 1024).toStringAsFixed(0)} KB';
    return '${(b / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _materials.where((m) {
      if (_query.isEmpty) return true;
      final t = (m['title'] ?? '').toString().toLowerCase();
      final f = (m['fileName'] ?? '').toString().toLowerCase();
      final c = (m['courseTitle'] ?? '').toString().toLowerCase();
      return t.contains(_query) || f.contains(_query) || c.contains(_query);
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.scaffold(context),
      appBar: AppBar(
        title: Text(context.t('Materials & PDF Library')),
        backgroundColor: AppColors.navyPrimary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadMaterials,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: context.t('Search notes, PDFs, question papers...'),
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: AppColors.card(context),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: AppColors.cardOutline(context)),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: _categories.map((cat) {
                final active = _selectedCategory == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(cat.replaceAll('_', ' ')),
                    selected: active,
                    selectedColor: AppColors.navyPrimary,
                    labelStyle: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: active ? Colors.white : AppColors.titleText(context),
                    ),
                    onSelected: (_) {
                      setState(() => _selectedCategory = cat);
                      _loadMaterials();
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Text(_error!))
                    : RefreshIndicator(
                        onRefresh: _loadMaterials,
                        child: filtered.isEmpty
                            ? ListView(
                                padding: const EdgeInsets.all(24),
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(28),
                                    decoration: BoxDecoration(
                                      color: AppColors.card(context),
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                    child: Text(
                                      'No study materials available yet for your enrolled courses.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: AppColors.subText(context),
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.all(16),
                                itemCount: filtered.length,
                                itemBuilder: (ctx, i) {
                                  final m = filtered[i];
                                  final title = (m['title'] ?? 'Study File').toString();
                                  final course = (m['courseTitle'] ?? m['courseCode'] ?? '').toString();
                                  final cat = (m['category'] ?? 'NOTES').toString();
                                  final size = _formatBytes(m['sizeBytes']);

                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 12),
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: AppColors.card(context),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: AppColors.cardOutline(context),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 48,
                                          height: 48,
                                          decoration: BoxDecoration(
                                            color: AppColors.tileBlueBg,
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: const Icon(
                                            Icons.picture_as_pdf_rounded,
                                            color: AppColors.royalBlue,
                                            size: 26,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                title,
                                                style: TextStyle(
                                                  fontSize: 14.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.titleText(context),
                                                ),
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                '${course.isNotEmpty ? '$course · ' : ''}${cat.replaceAll('_', ' ')} · $size',
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  color: AppColors.subText(context),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: context.t('Download / Open'),
                                          onPressed: () => _openMaterial(m),
                                          icon: const Icon(
                                            Icons.download_rounded,
                                            color: AppColors.navyPrimary,
                                          ),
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
