import 'package:flutter_test/flutter_test.dart';
import 'package:kaiki/shared/records/records.dart';

void main() {
  group('seatName', () {
    test('uses the folder right under the workspace', () {
      expect(
        seatName('/Users/me/workspace/app/lib', '/Users/me/workspace'),
        'app',
      );
      expect(seatName('/Users/me/workspace/app', '/Users/me/workspace'), 'app');
      expect(seatName('/tmp/scratch', '/Users/me/workspace'), 'scratch');
    });
  });
}
