/// 二十四節気 by date. The real boundaries follow the sun's ecliptic
/// longitude and drift by a day between years; these are the usual dates,
/// close enough for a heading until 歳時記 can tell us the exact season.
const List<(int month, int day, String name)> _sekki = [
  (1, 5, '小寒'),
  (1, 20, '大寒'),
  (2, 4, '立春'),
  (2, 19, '雨水'),
  (3, 5, '啓蟄'),
  (3, 20, '春分'),
  (4, 4, '清明'),
  (4, 20, '穀雨'),
  (5, 5, '立夏'),
  (5, 21, '小満'),
  (6, 5, '芒種'),
  (6, 21, '夏至'),
  (7, 7, '小暑'),
  (7, 22, '大暑'),
  (8, 7, '立秋'),
  (8, 23, '処暑'),
  (9, 7, '白露'),
  (9, 22, '秋分'),
  (10, 8, '寒露'),
  (10, 23, '霜降'),
  (11, 7, '立冬'),
  (11, 22, '小雪'),
  (12, 7, '大雪'),
  (12, 21, '冬至'),
];

/// The 節気 that [date] falls in.
String sekkiOf(DateTime date) {
  var name = '冬至'; // Jan 1–4 is still in last year's 冬至.
  for (final (m, d, n) in _sekki) {
    if (date.month > m || (date.month == m && date.day >= d)) name = n;
  }
  return name;
}
