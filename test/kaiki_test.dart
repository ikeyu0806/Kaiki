import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kaiki/journal/draft.dart';
import 'package:kaiki/journal/journal_store.dart';
import 'package:kaiki/season/sekki.dart';
import 'package:kaiki/sources/claude_source.dart';
import 'package:kaiki/sources/git_source.dart';
import 'package:kaiki/sources/records.dart';

void main() {
  final day = DateTime(2026, 12, 9);

  group('sekki', () {
    test('finds the 節気 a date falls in', () {
      expect(sekkiOf(DateTime(2026, 12, 9)), '大雪');
      expect(sekkiOf(DateTime(2026, 12, 21)), '冬至');
      expect(sekkiOf(DateTime(2027, 1, 2)), '冬至');
      expect(sekkiOf(DateTime(2027, 1, 5)), '小寒');
      expect(sekkiOf(DateTime(2026, 4, 4)), '清明');
    });
  });

  group('seatName', () {
    test('uses the folder right under the workspace', () {
      expect(seatName('/Users/me/workspace/app/lib', '/Users/me/workspace'), 'app');
      expect(seatName('/Users/me/workspace/app', '/Users/me/workspace'), 'app');
      expect(seatName('/tmp/scratch', '/Users/me/workspace'), 'scratch');
    });
  });

  group('git', () {
    test('keeps only commits authored on the day', () {
      final out = [
        'aaaaaaaaaa\x1f2026-12-09T10:00:00+09:00\x1fAdd a thing\x1e',
        '\nbbbbbbbbbb\x1f2026-12-08T23:00:00+09:00\x1fYesterday\x1e',
      ].join();
      final commits = GitSource.parseLog('/w/app', out, day);
      expect(commits.map((c) => c.subject), ['Add a thing']);
      expect(commits.single.shortHash, 'aaaaaaa');
    });
  });

  group('Claude Code', () {
    String user(String ts, Object content, {bool meta = false}) => jsonEncode({
      'type': 'user',
      'timestamp': ts,
      'cwd': '/Users/me/workspace/app',
      'sessionId': 's1',
      'isMeta': meta,
      'message': {'role': 'user', 'content': content},
    });

    test('summarizes the prompts you sent that day', () {
      final t1 = DateTime(2026, 12, 9, 10, 0).toUtc().toIso8601String();
      final t2 = DateTime(2026, 12, 9, 11, 30).toUtc().toIso8601String();
      final before = DateTime(2026, 12, 8, 22).toUtc().toIso8601String();
      final lines = [
        user(before, 'yesterday'),
        user(t1, 'Make a journal app\nwith details'),
        user(t1, [
          {'type': 'tool_result', 'content': 'ok'},
        ]),
        user(t1, '<command-name>/clear</command-name>'),
        user(t1, 'reminder', meta: true),
        jsonEncode({'type': 'assistant', 'timestamp': t1}),
        user(t2, [
          {'type': 'text', 'text': 'Now add tests'},
        ]),
      ];
      final s = ClaudeSource.summarize(lines, day)!;
      expect(s.prompts, 2);
      expect(s.title, 'Make a journal app');
      expect(s.start, DateTime(2026, 12, 9, 10, 0));
      expect(s.end, DateTime(2026, 12, 9, 11, 30));
      expect(s.cwd, '/Users/me/workspace/app');
    });

    test('prefers the custom title', () {
      final t = DateTime(2026, 12, 9, 10).toUtc().toIso8601String();
      final lines = [
        user(t, 'hello'),
        jsonEncode({'type': 'custom-title', 'customTitle': '会記を作る'}),
      ];
      expect(ClaudeSource.summarize(lines, day)!.title, '会記を作る');
    });

    test('is null when you said nothing that day', () {
      final t = DateTime(2026, 12, 10, 10).toUtc().toIso8601String();
      expect(ClaudeSource.summarize([user(t, 'hi')], day), isNull);
    });
  });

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
      final first = buildDraft(records()).replaceFirst(
        kImpressionPlaceholder,
        '静かな一日。\n二行目。',
      );
      final again = buildDraft(records(), impression: impressionOf(first));
      expect(impressionOf(again), '静かな一日。\n二行目。');
    });
  });

  group('JournalStore', () {
    test('writes, reads and lists days', () async {
      final dir = await Directory.systemTemp.createTemp('kaiki');
      addTearDown(() => dir.delete(recursive: true));
      final store = JournalStore(dir.path);
      expect(await store.read(day), isNull);
      final path = await store.write(day, '# hi\n');
      expect(path, endsWith('2026/2026-12-09.md'));
      expect(await store.read(day), '# hi\n');
      expect(await store.savedDays(), {'2026-12-09'});
    });
  });
}
