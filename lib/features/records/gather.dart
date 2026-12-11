import '../../shared/records/records.dart';
import 'claude_source.dart';
import 'git_source.dart';

/// Gathers one day's records from every source. A source that fails is
/// noted in [DayRecords.errors] instead of stopping the others.
Future<DayRecords> gatherDay({
  required DateTime day,
  required String workspaceDir,
  required String claudeProjectsDir,
}) async {
  final errors = <String>[];
  Future<List<T>> safe<T>(String label, Future<List<T>> Function() f) async {
    try {
      return await f();
    } catch (e) {
      errors.add('$label: $e');
      return <T>[];
    }
  }

  final results = await Future.wait([
    safe('git', () => GitSource(workspaceDir).commitsOn(day)),
    safe('Claude Code', () => ClaudeSource(claudeProjectsDir).sessionsOn(day)),
  ]);
  return DayRecords.build(
    day: day,
    workspaceDir: workspaceDir,
    commits: results[0].cast<Commit>(),
    guests: results[1].cast<GuestSession>(),
    errors: errors,
  );
}
