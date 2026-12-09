import 'package:path/path.dart' as p;

/// One commit of yours: 出したもの.
class Commit {
  const Commit({
    required this.repo,
    required this.hash,
    required this.time,
    required this.subject,
  });

  final String repo;
  final String hash;
  final DateTime time;
  final String subject;

  String get shortHash => hash.length > 7 ? hash.substring(0, 7) : hash;
}

/// One AI session you worked with that day: 客.
class GuestSession {
  const GuestSession({
    required this.guest,
    required this.id,
    required this.cwd,
    required this.title,
    required this.start,
    required this.end,
    required this.prompts,
  });

  /// Who the guest was, e.g. "Claude Code".
  final String guest;
  final String id;
  final String cwd;
  final String title;
  final DateTime start;
  final DateTime end;

  /// How many times you asked something that day.
  final int prompts;
}

/// A project you sat at that day: 席.
class Seat {
  Seat(this.name);

  final String name;
  final List<Commit> commits = [];
  final List<GuestSession> guests = [];

  DateTime get firstTime {
    final times = [
      ...commits.map((c) => c.time),
      ...guests.map((g) => g.start),
    ];
    return times.reduce((a, b) => a.isBefore(b) ? a : b);
  }
}

/// Everything gathered for one day, sorted into seats.
class DayRecords {
  DayRecords({
    required this.day,
    required this.seats,
    this.errors = const [],
  });

  final DateTime day;

  /// In the order you first sat down.
  final List<Seat> seats;

  /// Sources that failed, said plainly (e.g. "git が見つかりません").
  final List<String> errors;

  bool get isEmpty => seats.isEmpty;

  int get commitCount => seats.fold(0, (n, s) => n + s.commits.length);
  int get guestCount => seats.fold(0, (n, s) => n + s.guests.length);

  static DayRecords build({
    required DateTime day,
    required String workspaceDir,
    required List<Commit> commits,
    required List<GuestSession> guests,
    List<String> errors = const [],
  }) {
    final seats = <String, Seat>{};
    Seat seatFor(String path) =>
        seats.putIfAbsent(seatName(path, workspaceDir), () => Seat(seatName(path, workspaceDir)));
    for (final c in commits) {
      seatFor(c.repo).commits.add(c);
    }
    for (final g in guests) {
      seatFor(g.cwd).guests.add(g);
    }
    for (final s in seats.values) {
      s.commits.sort((a, b) => a.time.compareTo(b.time));
      s.guests.sort((a, b) => a.start.compareTo(b.start));
    }
    final list = seats.values.toList()
      ..sort((a, b) => a.firstTime.compareTo(b.firstTime));
    return DayRecords(day: day, seats: list, errors: errors);
  }
}

/// The seat a folder belongs to: the folder right under the workspace
/// (`~/workspace/app/lib` → `app`), or else the folder's own name.
String seatName(String path, String workspaceDir) {
  final norm = p.normalize(path);
  final root = p.normalize(workspaceDir);
  if (p.isWithin(root, norm)) {
    return p.split(p.relative(norm, from: root)).first;
  }
  return p.basename(norm);
}
