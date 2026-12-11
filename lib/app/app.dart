import 'package:material_ui/material_ui.dart';

import '../shared/theme/palette.dart';
import '../shared/theme/theme.dart';
import 'journal_page.dart';
import 'settings.dart';

class KaikiApp extends StatelessWidget {
  const KaikiApp({super.key, required this.settings});

  final KaikiSettings settings;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kaiki',
      debugShowCheckedModeBanner: false,
      theme: buildKaikiTheme(KaikiPalette.day),
      darkTheme: buildKaikiTheme(KaikiPalette.night),
      home: JournalPage(settings: settings),
    );
  }
}
