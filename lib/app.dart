import 'dart:async';
import 'dart:ui' show AppExitResponse;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'journal/dates.dart';
import 'journal/draft.dart';
import 'journal/journal_store.dart';
import 'journal/settings.dart';
import 'season/sekki.dart';
import 'sources/gather.dart';
import 'sources/records.dart';
import 'theme/palette.dart';
import 'theme/theme.dart';
import 'widgets/day_list.dart';
import 'widgets/records_panel.dart';
import 'widgets/washi.dart';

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

class JournalPage extends StatefulWidget {
  const JournalPage({super.key, required this.settings});

  final KaikiSettings settings;

  @override
  State<JournalPage> createState() => _JournalPageState();
}

class _JournalPageState extends State<JournalPage> {
  static const int _days = 60;

  late final JournalStore _store = JournalStore(widget.settings.journalDir);
  final _text = TextEditingController();
  final _editorFocus = FocusNode();
  final _scroll = ScrollController();
  late final AppLifecycleListener _lifecycle;

  late DateTime _today = dayOnly(DateTime.now());
  late DateTime _day = _today;
  Set<String> _saved = {};

  /// What's on disk (or the fresh draft): the text counts as changed when it
  /// differs from this.
  String _baseline = '';
  bool _fromFile = false;
  bool _dirty = false;

  final Map<String, DayRecords> _records = {};
  bool _gathering = false;
  String? _flash;
  Timer? _flashTimer;

  @override
  void initState() {
    super.initState();
    _text.addListener(_onTextChanged);
    _lifecycle = AppLifecycleListener(onExitRequested: _onExitRequested);
    _init();
  }

  Future<void> _init() async {
    _saved = await _store.savedDays();
    await _open(_day);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _flashTimer?.cancel();
    _text.dispose();
    _editorFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<AppExitResponse> _onExitRequested() async {
    if (_dirty) await _save(quiet: true);
    return AppExitResponse.exit;
  }

  void _onTextChanged() {
    final dirty = _text.text != _baseline;
    if (dirty != _dirty) setState(() => _dirty = dirty);
  }

  void _setText(String text) {
    _baseline = text;
    _text.value = TextEditingValue(
      text: text,
      selection: const TextSelection.collapsed(offset: 0),
    );
    _dirty = false;
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  // ── Days ────────────────────────────────────────────────────────────

  Future<void> _open(DateTime day, {bool regather = false}) async {
    if (_dirty) await _save(quiet: true);
    final now = dayOnly(DateTime.now());
    final text = await _store.read(day);
    if (!mounted) return;
    setState(() {
      _today = now;
      _day = day;
      _fromFile = text != null;
      _setText(text ?? '');
    });
    await _gather(day, force: regather);
  }

  Future<void> _gather(DateTime day, {bool force = false}) async {
    final key = dayKey(day);
    // Today keeps changing, so it's always gathered again.
    var records = force || day == _today ? null : _records[key];
    if (records == null) {
      setState(() => _gathering = true);
      records = await gatherDay(
        day: day,
        workspaceDir: widget.settings.workspaceDir,
        claudeProjectsDir: widget.settings.claudeProjectsDir,
      );
      _records[key] = records;
      if (!mounted) return;
      setState(() => _gathering = false);
    }
    // A day without a 会記 starts from the draft, until you write in it.
    if (_day == day && !_fromFile && !_dirty) {
      setState(() => _setText(buildDraft(records!)));
    } else {
      setState(() {});
    }
  }

  void _step(int days) {
    final next = _day.add(Duration(days: days));
    final oldest = _today.subtract(const Duration(days: _days - 1));
    if (next.isAfter(_today) || next.isBefore(oldest)) return;
    _open(DateTime(next.year, next.month, next.day));
  }

  // ── Actions ─────────────────────────────────────────────────────────

  Future<void> _save({bool quiet = false}) async {
    final text = _text.text;
    final day = _day;
    try {
      final path = await _store.write(day, text);
      _saved.add(dayKey(day));
      if (!mounted) return;
      if (_day == day) {
        setState(() {
          _baseline = text;
          _fromFile = true;
          _dirty = _text.text != text;
        });
      }
      if (!quiet) _say('残しました  ${tildePath(path, widget.settings.home)}');
    } catch (e) {
      _say('残せませんでした: $e');
    }
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _text.text));
    _say('Markdown をコピーしました');
  }

  void _redraft() {
    final records = _records[dayKey(_day)];
    if (records == null) return;
    final text = buildDraft(records, impression: impressionOf(_text.text));
    _text.value = TextEditingValue(
      text: text,
      selection: const TextSelection.collapsed(offset: 0),
    );
    _say('集めた記録から下書きを作り直しました（所感はそのまま）');
  }

  void _say(String message) {
    _flashTimer?.cancel();
    setState(() => _flash = message);
    _flashTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _flash = null);
    });
  }

  // ── Build ───────────────────────────────────────────────────────────

  Map<ShortcutActivator, VoidCallback> get _bindings => {
    const SingleActivator(LogicalKeyboardKey.keyS, meta: true): _save,
    const SingleActivator(LogicalKeyboardKey.keyC, meta: true, shift: true):
        _copy,
    const SingleActivator(LogicalKeyboardKey.keyR, meta: true): () =>
        _gather(_day, force: true),
    const SingleActivator(LogicalKeyboardKey.keyR, meta: true, shift: true):
        _redraft,
    const SingleActivator(LogicalKeyboardKey.bracketLeft, meta: true): () =>
        _step(-1),
    const SingleActivator(LogicalKeyboardKey.bracketRight, meta: true): () =>
        _step(1),
    const SingleActivator(LogicalKeyboardKey.keyT, meta: true): () =>
        _open(dayOnly(DateTime.now())),
  };

  @override
  Widget build(BuildContext context) {
    final p = KaikiPalette.of(context);
    return CallbackShortcuts(
      bindings: _bindings,
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: Washi(
            color: p.paper,
            fiber: p.fiber,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 196,
                  child: DayList(
                    today: _today,
                    count: _days,
                    selected: _day,
                    saved: _saved,
                    onSelect: _open,
                  ),
                ),
                Expanded(child: _sheet(p)),
                SizedBox(
                  width: 300,
                  child: RecordsPanel(
                    records: _records[dayKey(_day)],
                    gathering: _gathering,
                    home: widget.settings.home,
                    onRegather: () => _gather(_day, force: true),
                    onRedraft: _redraft,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sheet(KaikiPalette p) {
    final status = _dirty
        ? (_fromFile ? '未保存の変更があります' : '下書き（まだ残していません）')
        : (_fromFile ? '残してあります' : '下書き（まだ残していません）');
    final statusColor = _dirty || !_fromFile ? p.warning : p.textMuted;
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
                  longDate(_day),
                  style: minchoStyle(p.ink, fontSize: 22, letterSpacing: 1),
                ),
                const SizedBox(width: 12),
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(
                    sekkiOf(_day),
                    style: minchoStyle(p.accentText, fontSize: 14),
                  ),
                ),
                const Spacer(),
                _SheetButton(
                  label: 'コピー',
                  hint: '⌘⇧C',
                  onPressed: _copy,
                  palette: p,
                ),
                const SizedBox(width: 8),
                _SheetButton(
                  label: '残す',
                  hint: '⌘S',
                  onPressed: _save,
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
              controller: _text,
              focusNode: _editorFocus,
              scrollController: _scroll,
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
                _flash ?? status,
                style: TextStyle(
                  fontSize: 12,
                  color: _flash != null ? p.textSecondary : statusColor,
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
