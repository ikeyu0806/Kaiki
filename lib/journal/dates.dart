const _weekdays = ['月', '火', '水', '木', '金', '土', '日'];

DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// 'yyyy-MM-dd' in local time.
String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${_pad(d.month)}-${_pad(d.day)}';

String weekdayOf(DateTime d) => _weekdays[d.weekday - 1];

/// 2026年12月9日（水）
String longDate(DateTime d) =>
    '${d.year}年${d.month}月${d.day}日（${weekdayOf(d)}）';

/// 10:39
String hhmm(DateTime d) => '${_pad(d.hour)}:${_pad(d.minute)}';

String _pad(int n) => n.toString().padLeft(2, '0');
