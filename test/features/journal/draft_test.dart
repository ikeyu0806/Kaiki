import 'package:flutter_test/flutter_test.dart';
import 'package:kaiki/features/journal/draft.dart';
import 'package:kaiki/shared/records/records.dart';

void main() {
  final day = DateTime(2026, 12, 9);

  group('draft', () {
    DayRecords records() => DayRecords.build(
      day: day,
      workspaceDir: '/w',
      commits: [
        Commit(
          repo: '/w/app',
          hash: '6ddd0d9abc',
          time: DateTime(2026, 12, 9, 12),
          subject: 'Edit files vim-style',
        ),
      ],
      guests: [
        GuestSession(
          guest: 'Claude Code',
          id: 's1',
          cwd: '/w/app/lib',
          title: 'エディタ',
          start: DateTime(2026, 12, 9, 10, 39),
          end: DateTime(2026, 12, 9, 12, 10),
          prompts: 14,
        ),
      ],
    );

    test('lays out seats, commits and guests', () {
      final md = buildDraft(records());
      expect(md, contains('date: 2026-12-09'));
      expect(md, contains('# 2026年12月9日（水）大雪'));
      expect(md, contains('### app'));
      expect(md, contains('- `6ddd0d9` Edit files vim-style'));
      expect(md, contains('- Claude Code「エディタ」10:39–12:10（依頼 14）'));
      expect(impressionOf(md), isNull);
    });

    test('keeps the 所感 when drafted again', () {
      final first = buildDraft(records())
          .replaceFirst(kImpressionPlaceholder, '静かな一日。\n二行目。');
      final again = buildDraft(records(), impression: impressionOf(first));
      expect(impressionOf(again), '静かな一日。\n二行目。');
    });
  });
}
