import 'package:material_ui/material_ui.dart';

import '../../../shared/calendar/dates.dart';
import '../../../shared/calendar/sekki.dart';
import '../../../shared/theme/palette.dart';
import '../../../shared/theme/theme.dart';
import '../../../shared/widgets/washi.dart';

/// The day's entry: its date, the Markdown, and whether it is saved.
class JournalSheet extends StatelessWidget {
  const JournalSheet({
    super.key,
    required this.day,
    required this.text,
    required this.focusNode,
    required this.scroll,
    required this.dirty,
    required this.fromFile,
    required this.flash,
    required this.onCopy,
    required this.onSave,
  });

  final DateTime day;
  final TextEditingController text;
  final FocusNode focusNode;
  final ScrollController scroll;

  /// Changed since it was read or drafted.
  final bool dirty;

  /// Read from a saved file, rather than a fresh draft.
  final bool fromFile;

  /// A passing message, shown instead of the status.
  final String? flash;
  final VoidCallback onCopy;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final p = KaikiPalette.of(context);
    final status = dirty
        ? (fromFile ? '未保存の変更があります' : '下書き（未保存）')
        : (fromFile ? '保存済み' : '下書き（未保存）');
    final statusColor = dirty || !fromFile ? p.warning : p.textMuted;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WindowDragArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 34, 20, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  longDate(day),
                  style: minchoStyle(p.ink, fontSize: 22, letterSpacing: 1),
                ),
                const SizedBox(width: 12),
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(
                    sekkiOf(day),
                    style: minchoStyle(p.accentText, fontSize: 14),
                  ),
                ),
                const Spacer(),
                _SheetButton(
                  label: 'コピー',
                  hint: '⌘⇧C',
                  onPressed: onCopy,
                  palette: p,
                ),
                const SizedBox(width: 8),
                _SheetButton(
                  label: '保存',
                  hint: '⌘S',
                  onPressed: onSave,
                  palette: p,
                  primary: true,
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: Container(
            margin: const EdgeInsets.fromLTRB(20, 0, 8, 0),
            decoration: BoxDecoration(
              color: p.surface,
              border: Border.all(color: p.border),
              borderRadius: BorderRadius.circular(6),
              boxShadow: [
                BoxShadow(
                  color: p.fiber.withValues(alpha: 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            padding: const EdgeInsets.fromLTRB(28, 20, 20, 20),
            child: TextField(
              controller: text,
              focusNode: focusNode,
              scrollController: scroll,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              // Hiragino Sans: Zen Kaku's backtick tucks under the next
              // letter, and Markdown here is full of them.
              style: TextStyle(
                fontFamily: 'Hiragino Sans',
                fontFamilyFallback: kUiFontFallback,
                fontSize: 14,
                height: 1.75,
                color: p.text,
              ),
              decoration: const InputDecoration.collapsed(hintText: ''),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 8, 20, 12),
          child: Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                flash ?? status,
                style: TextStyle(
                  fontSize: 12,
                  color: flash != null ? p.textSecondary : statusColor,
                ),
              ),
              const Spacer(),
              Text(
                '⌘[ ⌘] 前後の日   ⌘T 今日',
                style: TextStyle(fontSize: 11, color: p.textMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SheetButton extends StatelessWidget {
  const _SheetButton({
    required this.label,
    required this.hint,
    required this.onPressed,
    required this.palette,
    this.primary = false,
  });

  final String label;
  final String hint;
  final VoidCallback onPressed;
  final KaikiPalette palette;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Tooltip(
      message: hint,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          backgroundColor: primary ? p.accentSoft : Colors.transparent,
          foregroundColor: primary ? p.accentText : p.textSecondary,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          minimumSize: Size.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
            side: BorderSide(color: primary ? p.accent : p.border),
          ),
        ),
        child: Text(label, style: const TextStyle(fontSize: 13)),
      ),
    );
  }
}
