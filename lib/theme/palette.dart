import 'package:material_ui/material_ui.dart';

/// Kaiki's colors. They follow Temae and Chanoma (生成り・木肌・抹茶) so the
/// tools in the room feel like one family. [day] and [night] follow the system.
class KaikiPalette {
  const KaikiPalette({
    required this.brightness,
    required this.paper,
    required this.fiber,
    required this.ink,
    required this.seat,
    required this.surface,
    required this.border,
    required this.text,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.accentSoft,
    required this.accentText,
    required this.warning,
    required this.selection,
  });

  final Brightness brightness;

  /// 和紙: the window behind everything, with faint fibers.
  final Color paper;
  final Color fiber;

  /// 墨: headings, the brand, the dot on a day with a 会記.
  final Color ink;

  /// The selected day in the sidebar.
  final Color seat;

  /// The sheet you write on.
  final Color surface;
  final Color border;
  final Color text;
  final Color textSecondary;
  final Color textMuted;

  /// 抹茶.
  final Color accent;
  final Color accentSoft;
  final Color accentText;

  /// 柿: something unsaved.
  final Color warning;
  final Color selection;

  bool get isDark => brightness == Brightness.dark;

  static KaikiPalette of(BuildContext context) =>
      MediaQuery.platformBrightnessOf(context) == Brightness.dark ? night : day;

  static const KaikiPalette day = KaikiPalette(
    brightness: Brightness.light,
    paper: Color(0xFFEBE5D8),
    fiber: Color(0xFF8C7B60),
    ink: Color(0xFF2E2B26),
    seat: Color(0xFFF8F5EE),
    surface: Color(0xFFFAF7F0),
    border: Color(0xFFD9D0C0),
    text: Color(0xFF232A22),
    textSecondary: Color(0xFF524F49),
    textMuted: Color(0xFF85827B),
    accent: Color(0xFF9AAA8C),
    accentSoft: Color(0xFFDDE4D5),
    accentText: Color(0xFF33462C),
    warning: Color(0xFFA0642B),
    selection: Color(0xFFEFE3CC),
  );

  static const KaikiPalette night = KaikiPalette(
    brightness: Brightness.dark,
    paper: Color(0xFF191C18),
    fiber: Color(0xFFB8AE97),
    ink: Color(0xFFE6E1D3),
    seat: Color(0xFF2A2F28),
    surface: Color(0xFF262B25),
    border: Color(0xFF3A4138),
    text: Color(0xFFE3E6DC),
    textSecondary: Color(0xFFB4B8AC),
    textMuted: Color(0xFF8B9083),
    accent: Color(0xFF8FA27E),
    accentSoft: Color(0xFF34402F),
    accentText: Color(0xFFC9DDB6),
    warning: Color(0xFFE0A35C),
    selection: Color(0xFF4A4333),
  );
}
