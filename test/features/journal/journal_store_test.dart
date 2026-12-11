import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kaiki/features/journal/journal_store.dart';

void main() {
  final day = DateTime(2026, 12, 9);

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
