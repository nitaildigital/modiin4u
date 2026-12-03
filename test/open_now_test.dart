import 'package:flutter_test/flutter_test.dart';
import 'package:modiin4u/features/businesses/models/business.dart';

Business _business(List<Map<String, Object>> hours) => Business.fromJson({
  'id': 'x',
  'business_hours': hours,
});

void main() {
  // day_of_week as stored: 0 = Sunday, 4 = Thursday. 3 Dec 2026 is a Thursday.
  Map<String, Object> row(int day, String open, String close) => {
    'day_of_week': day,
    'open_time': '$open:00',
    'close_time': '$close:00',
  };

  test('open until midnight', () {
    for (final close in ['00:00', '24:00']) {
      final b = _business([row(4, '12:00', close)]);
      expect(b.openRangeAt(DateTime(2026, 12, 3, 13, 37)), isNotNull);
      expect(b.openRangeAt(DateTime(2026, 12, 3, 23, 59)), isNotNull);
      expect(b.openRangeAt(DateTime(2026, 12, 3, 11, 59)), isNull);
      expect(b.openRangeAt(DateTime(2026, 12, 4, 0, 0)), isNull);
      expect(b.hours.single.closeLabel, '24:00');
    }
  });

  test('past midnight belongs to the day it opened', () {
    final b = _business([row(4, '17:00', '01:00')]);
    expect(b.openRangeAt(DateTime(2026, 12, 4, 0, 30)), isNotNull);
    expect(b.openRangeAt(DateTime(2026, 12, 4, 1, 0)), isNull);
    // Thursday just after midnight is Wednesday's night, and it was closed.
    expect(b.openRangeAt(DateTime(2026, 12, 3, 0, 30)), isNull);
  });

  test('Sunday night runs into Monday', () {
    final b = _business([row(0, '19:00', '02:00')]);
    expect(b.openRangeAt(DateTime(2026, 12, 7, 1, 0)), isNotNull);
  });
}
