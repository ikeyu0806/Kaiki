import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kaiki/features/records/claude_source.dart';

void main() {
  final day = DateTime(2026, 12, 9);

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
}
