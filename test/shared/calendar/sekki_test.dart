import 'package:flutter_test/flutter_test.dart';
import 'package:kaiki/shared/calendar/sekki.dart';

void main() {
  group('sekki', () {
    test('finds the 節気 a date falls in', () {
      expect(sekkiOf(DateTime(2026, 12, 9)), '大雪');
      expect(sekkiOf(DateTime(2026, 12, 21)), '冬至');
      expect(sekkiOf(DateTime(2027, 1, 2)), '冬至');
      expect(sekkiOf(DateTime(2027, 1, 5)), '小寒');
      expect(sekkiOf(DateTime(2026, 4, 4)), '清明');
    });
  });
}
