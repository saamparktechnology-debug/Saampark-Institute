import 'package:material_ui/material_ui.dart';

import '../../shared/screens/student_screen_catalog.dart';
import '../../shared/screens/student_feature_screen.dart';

class ClassDetailsScreen extends StatelessWidget {
  const ClassDetailsScreen({super.key, this.onThemeModeChanged});

  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  Widget build(BuildContext context) {
    final definition = StudentScreenCatalog.byRoute('/class-details')!;
    return StudentFeatureScreen(
      definition: definition,
      onThemeModeChanged: onThemeModeChanged,
    );
  }
}
