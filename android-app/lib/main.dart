import 'package:material_ui/material_ui.dart';
import 'app/app.dart';
import 'core/localization/app_localization.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppLocaleController.instance.load();
  runApp(const SaamparkApp());
}
