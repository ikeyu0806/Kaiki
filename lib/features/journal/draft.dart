import '../../shared/calendar/dates.dart';
import '../../shared/calendar/sekki.dart';
import '../../shared/records/records.dart';

const String kImpressionHeading = '## 所感';
const String kImpressionPlaceholder = '（ここに一日のひとこと）';

/// Builds the day's Markdown from what was gathered. [impression] keeps the
/// 所感 you already wrote when the draft is made again.
String buildDraft(DayRecords records, {String? impression}) {
  final day = records.day;
  final sekki = sekkiOf(day);
  final b = StringBuffer()
    ..writeln('---')
    ..writeln('date: ${dayKey(day)}')
    ..writeln('sekki: $sekki')
    ..writeln('---')
    ..writeln('# ${longDate(day)}$sekki')
    ..writeln()
    ..writeln(kImpressionHeading)
    ..writeln()
    ..writeln(
      impression == null || impression.trim().isEmpty
          ? kImpressionPlaceholder
          : impression.trim(),
    )
    ..writeln()
    ..writeln('## プロジェクト');

  if (records.isEmpty) {
    b
      ..writeln()
      ..writeln('この日の記録はありません。');
  }
  for (final seat in records.seats) {
    b
      ..writeln()
      ..writeln('### ${seat.name}');
    if (seat.commits.isNotEmpty) {
      b
        ..writeln()
        ..writeln('コミット');
      for (final c in seat.commits) {
        b.writeln('- `${c.shortHash}` ${c.subject}');
      }
    }
    if (seat.guests.isNotEmpty) {
      b
        ..writeln()
        ..writeln('AI');
      for (final g in seat.guests) {
        final span = hhmm(g.start) == hhmm(g.end)
            ? hhmm(g.start)
            : '${hhmm(g.start)}–${hhmm(g.end)}';
        b.writeln('- ${g.guest}「${g.title}」$span（依頼 ${g.prompts}）');
      }
    }
  }
  return b.toString();
}

/// The text under `## 所感`, up to the next `## ` heading.
String? impressionOf(String markdown) {
  final lines = markdown.split('\n');
  final start = lines.indexWhere((l) => l.trim() == kImpressionHeading);
  if (start < 0) return null;
  final body = <String>[];
  for (final l in lines.skip(start + 1)) {
    if (l.startsWith('## ') || l.startsWith('# ')) break;
    body.add(l);
  }
  final text = body.join('\n').trim();
  return text == kImpressionPlaceholder ? null : text;
}
