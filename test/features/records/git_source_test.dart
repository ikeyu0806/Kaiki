import 'package:flutter_test/flutter_test.dart';
import 'package:kaiki/features/records/git_source.dart';

void main() {
  final day = DateTime(2026, 12, 9);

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
}
