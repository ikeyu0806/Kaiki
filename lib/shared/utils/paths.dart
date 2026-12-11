import 'package:path/path.dart' as p;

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
