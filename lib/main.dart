import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'journal/settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = await KaikiSettings.load();
  runApp(KaikiApp(settings: settings));
}
