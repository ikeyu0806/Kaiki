import 'package:material_ui/material_ui.dart';

import '../../../shared/calendar/dates.dart';
import '../../../shared/records/records.dart';
import '../../../shared/theme/palette.dart';
import '../../../shared/theme/theme.dart';
import '../../../shared/utils/paths.dart';
import '../../../shared/widgets/washi.dart';

/// What was gathered for the day, seat by seat: the commits you made
/// (出したもの) and the AI sessions you sat with (客).
class RecordsPanel extends StatelessWidget {
  const RecordsPanel({
    super.key,
    required this.records,
    required this.gathering,
    required this.home,
    required this.onRegather,
    required this.onRedraft,
  });

  final DayRecords? records;
  final bool gathering;
  final String home;
  final VoidCallback onRegather;
  final VoidCallback onRedraft;

  @override
  Widget build(BuildContext context) {
    final p = KaikiPalette.of(context);
    final r = records;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WindowDragArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 40, 12, 10),
            child: Row(
              children: [
                Text('集めた記録', style: minchoStyle(p.ink, fontSize: 15)),
                const SizedBox(width: 8),
                if (r != null && !gathering)
                  Text(
                    'プロジェクト ${r.seats.length}・コミット ${r.commitCount}・AI ${r.guestCount}',
                    style: TextStyle(fontSize: 11, color: p.textMuted),
                  ),
                const Spacer(),
                IconButton(
                  tooltip: '集め直す（⌘R）',
                  onPressed: gathering ? null : onRegather,
                  iconSize: 16,
                  color: p.textSecondary,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
          ),
        ),
        if (gathering)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: LinearProgressIndicator(
              minHeight: 1.5,
              color: p.accent,
              backgroundColor: p.border,
            ),
          ),
        Expanded(
          child: r == null
              ? Center(
                  child: Text(
                    '記録を集めています…',
                    style: TextStyle(fontSize: 12, color: p.textMuted),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  children: [
                    for (final e in r.errors)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          e,
                          style: TextStyle(fontSize: 11, color: p.warning),
                        ),
                      ),
                    if (r.isEmpty)
                      Text(
                        'この日の記録はありません。',
                        style: TextStyle(fontSize: 12, color: p.textMuted),
                      ),
                    for (final seat in r.seats) _SeatCard(seat, p, home),
                  ],
                ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
          child: OutlinedButton(
            onPressed: r == null ? null : onRedraft,
            style: OutlinedButton.styleFrom(
              foregroundColor: p.textSecondary,
              side: BorderSide(color: p.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            child: const Text(
              '下書きを作り直す（⌘⇧R）',
              style: TextStyle(fontSize: 12),
            ),
          ),
        ),
      ],
    );
  }
}

class _SeatCard extends StatelessWidget {
  const _SeatCard(this.seat, this.p, this.home);

  final Seat seat;
  final KaikiPalette p;
  final String home;

  @override
  Widget build(BuildContext context) {
    final small = TextStyle(fontSize: 12, height: 1.5, color: p.text);
    final muted = TextStyle(fontSize: 11, color: p.textMuted);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: p.surface.withValues(alpha: 0.7),
        border: Border.all(color: p.border),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(seat.name, style: minchoStyle(p.ink, fontSize: 14)),
          if (seat.commits.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('コミット', style: muted),
            for (final c in seat.commits)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hhmm(c.time),
                      style: muted.copyWith(height: 1.65),
                    ),
                    const SizedBox(width: 6),
                    Expanded(child: Text(c.subject, style: small)),
                  ],
                ),
              ),
          ],
          if (seat.guests.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('AI', style: muted),
            for (final g in seat.guests)
              Tooltip(
                message: tildePath(g.cwd, home),
                child: Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hhmm(g.start),
                        style: muted.copyWith(height: 1.65),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${g.title}（${g.guest}・依頼 ${g.prompts}）',
                          style: small,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
