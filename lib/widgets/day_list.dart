import 'package:material_ui/material_ui.dart';

import '../journal/dates.dart';
import '../season/sekki.dart';
import '../theme/palette.dart';
import '../theme/theme.dart';
import 'washi.dart';

/// The days, newest first. A day with a 会記 carries a dot of 墨.
class DayList extends StatelessWidget {
  const DayList({
    super.key,
    required this.today,
    required this.count,
    required this.selected,
    required this.saved,
    required this.onSelect,
  });

  final DateTime today;
  final int count;
  final DateTime selected;
  final Set<String> saved;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = KaikiPalette.of(context);
    final days = [
      for (var i = 0; i < count; i++)
        DateTime(today.year, today.month, today.day - i),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WindowDragArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 40, 16, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '会記',
                  style: minchoStyle(p.ink, fontSize: 20, letterSpacing: 4),
                ),
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    'Kaiki',
                    style: TextStyle(fontSize: 11, color: p.textMuted),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 16),
            itemCount: days.length,
            itemBuilder: (context, i) {
              final d = days[i];
              final newMonth = i == 0 || days[i - 1].month != d.month;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (newMonth)
                    Padding(
                      padding: EdgeInsets.fromLTRB(10, i == 0 ? 0 : 14, 0, 6),
                      child: Text(
                        '${d.year}年${d.month}月',
                        style: minchoStyle(p.textMuted, fontSize: 11),
                      ),
                    ),
                  _DayRow(
                    day: d,
                    isToday: d == today,
                    selected: d == selected,
                    hasKaiki: saved.contains(dayKey(d)),
                    onTap: () => onSelect(d),
                    palette: p,
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow({
    required this.day,
    required this.isToday,
    required this.selected,
    required this.hasKaiki,
    required this.onTap,
    required this.palette,
  });

  final DateTime day;
  final bool isToday;
  final bool selected;
  final bool hasKaiki;
  final VoidCallback onTap;
  final KaikiPalette palette;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final weekend = day.weekday >= 6;
    return Material(
      color: selected ? p.seat : Colors.transparent,
      borderRadius: BorderRadius.circular(6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 7, 10, 7),
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(
                color: selected ? p.ink : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 26,
                child: Text(
                  '${day.day}',
                  textAlign: TextAlign.right,
                  style: minchoStyle(
                    selected ? p.ink : p.textSecondary,
                    fontSize: 15,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                weekdayOf(day),
                style: TextStyle(
                  fontSize: 12,
                  color: weekend ? p.warning : p.textMuted,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isToday ? '今日' : sekkiOf(day),
                  style: TextStyle(
                    fontSize: 11,
                    color: isToday ? p.accentText : p.textMuted,
                  ),
                ),
              ),
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: hasKaiki ? p.ink : Colors.transparent,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
