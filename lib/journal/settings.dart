import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// Where Kaiki keeps its journal and where it looks for work.
///
/// Read from `~/Library/Application Support/dev.ikeyu.kaiki/settings.json`;
/// a missing file or key falls back to the defaults.
class KaikiSettings {
  const KaikiSettings({
    required this.home,
    required this.journalDir,
    required this.workspaceDir,
    required this.claudeProjectsDir,
  });

  final String home;
  final String journalDir;
  final String workspaceDir;
  final String claudeProjectsDir;

  static String get homeDir => Platform.environment['HOME'] ?? '';

  static String get settingsPath => p.join(
    homeDir,
    'Library',
    'Application Support',
    'dev.ikeyu.kaiki',
    'settings.json',
  );

  static Future<KaikiSettings> load() async {
    final home = homeDir;
    Map<String, dynamic> json = const {};
    try {
      final file = File(settingsPath);
      if (await file.exists()) {
        final decoded = jsonDecode(await file.readAsString());
        if (decoded is Map<String, dynamic>) json = decoded;
      }
    } catch (_) {
      // A broken settings file falls back to the defaults.
    }
    String dir(String key, String fallback) {
      final v = json[key];
      return expandTilde(v is String && v.isNotEmpty ? v : fallback, home);
    }

    return KaikiSettings(
      home: home,
      journalDir: dir('journalDir', '~/Documents/Kaiki'),
      workspaceDir: dir('workspaceDir', '~/workspace'),
      claudeProjectsDir: dir('claudeProjectsDir', '~/.claude/projects'),
    );
  }
}

String expandTilde(String path, String home) {
  if (path == '~') return home;
  if (path.startsWith('~/')) return p.join(home, path.substring(2));
  return path;
}

/// `/Users/me/work/app` → `~/work/app`.
String tildePath(String path, String home) {
  if (home.isEmpty) return path;
  if (path == home) return '~';
  return path.startsWith('$home/') ? '~${path.substring(home.length)}' : path;
}
