import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../../shared/records/records.dart';

/// Claude Code sessions you spoke in on one day, read from the transcripts
/// under `~/.claude/projects/<folder>/<session>.jsonl`.
class ClaudeSource {
  ClaudeSource(this.projectsDir);

  final String projectsDir;

  Future<List<GuestSession>> sessionsOn(DateTime day) async {
    final dir = Directory(projectsDir);
    if (!await dir.exists()) return const [];
    final files = <File>[];
    await for (final project in dir.list(followLinks: false)) {
      if (project is! Directory) continue;
      try {
        await for (final f in project.list(followLinks: false)) {
          if (f is File && f.path.endsWith('.jsonl')) files.add(f);
        }
      } catch (_) {}
    }
    final sessions = <GuestSession>[];
    for (final f in files) {
      // A transcript last written before the day can't hold that day.
      try {
        if ((await f.lastModified()).isBefore(day)) continue;
      } catch (_) {
        continue;
      }
      final s = await readSession(f, day);
      if (s != null) sessions.add(s);
    }
    return sessions;
  }

  /// One transcript's activity on [day], or null if you said nothing then.
  static Future<GuestSession?> readSession(File file, DateTime day) async {
    final lines = file
        .openRead()
        .transform(utf8.decoder)
        .transform(const LineSplitter());
    return summarize(
      await lines.toList(),
      day,
      fallbackId: p.basenameWithoutExtension(file.path),
    );
  }

  static GuestSession? summarize(
    Iterable<String> lines,
    DateTime day, {
    String fallbackId = '',
  }) {
    final next = day.add(const Duration(days: 1));
    String? title, firstPrompt, cwd, id;
    DateTime? start, end;
    var prompts = 0;

    for (final line in lines) {
      // Most lines are tool traffic; only decode the ones we need.
      final isTitle = line.contains('"custom-title"');
      final isUser = line.contains('"type":"user"');
      if (!isTitle && !isUser) continue;
      Map<String, dynamic> d;
      try {
        final decoded = jsonDecode(line);
        if (decoded is! Map<String, dynamic>) continue;
        d = decoded;
      } catch (_) {
        continue;
      }
      if (d['type'] == 'custom-title') {
        final t = d['customTitle'];
        if (t is String && t.trim().isNotEmpty) title = t.trim();
        continue;
      }
      if (d['type'] != 'user' || d['isMeta'] == true || d['isSidechain'] == true) {
        continue;
      }
      final text = _promptText(d['message']);
      if (text == null) continue;
      final ts = DateTime.tryParse(d['timestamp'] as String? ?? '')?.toLocal();
      if (ts == null || ts.isBefore(day) || !ts.isBefore(next)) continue;

      prompts++;
      start ??= ts;
      end = ts;
      firstPrompt ??= text;
      cwd ??= d['cwd'] as String?;
      id ??= d['sessionId'] as String?;
    }
    if (prompts == 0 || cwd == null) return null;
    return GuestSession(
      guest: 'Claude Code',
      id: id ?? fallbackId,
      cwd: cwd,
      title: title ?? oneLine(firstPrompt ?? ''),
      start: start!,
      end: end!,
      prompts: prompts,
    );
  }

  /// What you typed, or null for tool results, commands and reminders.
  static String? _promptText(Object? message) {
    if (message is! Map) return null;
    final content = message['content'];
    String? text;
    if (content is String) {
      text = content;
    } else if (content is List) {
      for (final part in content) {
        if (part is Map && part['type'] == 'tool_result') return null;
        if (part is Map && part['type'] == 'text' && part['text'] is String) {
          text = part['text'] as String;
          break;
        }
      }
    }
    text = text?.trim();
    if (text == null || text.isEmpty || text.startsWith('<')) return null;
    if (text.startsWith('[Request interrupted')) return null;
    return text;
  }
}

/// The first line, cut to [max] characters.
String oneLine(String text, {int max = 40}) {
  final first = text.trim().split('\n').first.trim();
  return first.length > max ? '${first.substring(0, max)}…' : first;
}
