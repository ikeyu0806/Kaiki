import 'dart:io';

import 'package:path/path.dart' as p;

import '../../shared/records/records.dart';

/// Your commits of one day, from every git repository under the workspace
/// (two levels deep).
class GitSource {
  GitSource(this.workspaceDir);

  final String workspaceDir;

  static const _field = '\x1f';
  static const _record = '\x1e';

  Future<List<String>> findRepos() async {
    final repos = <String>[];
    Future<void> walk(Directory dir, int depth) async {
      List<FileSystemEntity> children;
      try {
        children = await dir.list(followLinks: false).toList();
      } catch (_) {
        return;
      }
      for (final e in children) {
        if (e is! Directory) continue;
        final name = p.basename(e.path);
        if (name.startsWith('.') || name == 'node_modules') continue;
        if (await FileSystemEntity.isDirectory(p.join(e.path, '.git')) ||
            await File(p.join(e.path, '.git')).exists()) {
          repos.add(e.path);
        } else if (depth < 2) {
          await walk(e, depth + 1);
        }
      }
    }

    await walk(Directory(workspaceDir), 1);
    repos.sort();
    return repos;
  }

  Future<List<Commit>> commitsOn(DateTime day) async {
    final repos = await findRepos();
    final results = await Future.wait(repos.map((r) => _commitsIn(r, day)));
    return [for (final list in results) ...list];
  }

  Future<List<Commit>> _commitsIn(String repo, DateTime day) async {
    final author = await _me(repo);
    if (author == null) return const [];
    final next = day.add(const Duration(days: 1));
    final result = await Process.run('git', [
      '-C',
      repo,
      'log',
      '--all',
      '--no-merges',
      '--author=$author',
      '--since=${day.toIso8601String()}',
      '--until=${next.toIso8601String()}',
      '--date=iso-strict',
      '--pretty=format:%H$_field%ad$_field%s$_record',
    ]);
    if (result.exitCode != 0) return const [];
    return parseLog(repo, result.stdout as String, day);
  }

  /// Your email in this repository (falls back to your name).
  Future<String?> _me(String repo) async {
    for (final key in ['user.email', 'user.name']) {
      final r = await Process.run('git', ['-C', repo, 'config', key]);
      final v = (r.stdout as String).trim();
      if (r.exitCode == 0 && v.isNotEmpty) return RegExp.escape(v);
    }
    return null;
  }

  /// Parses `git log` output; keeps commits whose author date is on [day]
  /// (`--since` filters by commit date, which a rebase can move).
  static List<Commit> parseLog(String repo, String out, DateTime day) {
    final commits = <Commit>[];
    for (final rec in out.split(_record)) {
      final f = rec.trim().split(_field);
      if (f.length < 3) continue;
      final time = DateTime.tryParse(f[1])?.toLocal();
      if (time == null) continue;
      if (time.year != day.year || time.month != day.month || time.day != day.day) {
        continue;
      }
      commits.add(Commit(repo: repo, hash: f[0], time: time, subject: f[2]));
    }
    return commits;
  }
}
