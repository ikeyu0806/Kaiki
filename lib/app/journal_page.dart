import 'dart:async';
import 'dart:ui' show AppExitResponse;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../features/journal/draft.dart';
import '../features/journal/journal_store.dart';
import '../features/journal/widgets/day_list.dart';
import '../features/journal/widgets/journal_sheet.dart';
import '../features/records/gather.dart';
import '../features/records/widgets/records_panel.dart';
import '../shared/calendar/dates.dart';
import '../shared/records/records.dart';
import '../shared/theme/palette.dart';
import '../shared/utils/paths.dart';
import '../shared/widgets/washi.dart';
import 'settings.dart';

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
      if (!quiet) _say('保存しました  ${tildePath(path, widget.settings.home)}');
    } catch (e) {
      _say('保存できませんでした: $e');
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
                Expanded(
                  child: JournalSheet(
                    day: _day,
                    text: _text,
                    focusNode: _editorFocus,
                    scroll: _scroll,
                    dirty: _dirty,
                    fromFile: _fromFile,
                    flash: _flash,
                    onCopy: _copy,
                    onSave: _save,
                  ),
                ),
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
}
