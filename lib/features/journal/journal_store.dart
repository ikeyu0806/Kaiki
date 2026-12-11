import 'dart:io';

import 'package:path/path.dart' as p;

import '../../shared/calendar/dates.dart';

/// Day-by-day Markdown files: `<journalDir>/<yyyy>/<yyyy-MM-dd>.md`.
class JournalStore {
  JournalStore(this.journalDir);

  final String journalDir;

  String pathFor(DateTime day) =>
      p.join(journalDir, day.year.toString(), '${dayKey(day)}.md');

  Future<String?> read(DateTime day) async {
    final f = File(pathFor(day));
    if (!await f.exists()) return null;
    return f.readAsString();
  }

  Future<String> write(DateTime day, String markdown) async {
    final f = File(pathFor(day));
    await f.parent.create(recursive: true);
    // Write next to it, then move, so a crash never leaves half a 会記.
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(markdown, flush: true);
    await tmp.rename(f.path);
    return f.path;
  }

  /// Every day that has a 会記, as 'yyyy-MM-dd'.
  Future<Set<String>> savedDays() async {
    final dir = Directory(journalDir);
    if (!await dir.exists()) return {};
    final days = <String>{};
    final pattern = RegExp(r'^\d{4}-\d{2}-\d{2}\.md$');
    await for (final e in dir.list(recursive: true, followLinks: false)) {
      final name = p.basename(e.path);
      if (e is File && pattern.hasMatch(name)) {
        days.add(name.substring(0, 10));
      }
    }
    return days;
  }
}
