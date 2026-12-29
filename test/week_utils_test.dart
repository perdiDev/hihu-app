import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/utils/week_utils.dart';

void main() {
  group('centeredWeekDays', () {
    test('places today at index 3 (center) when selected is today', () {
      final today = DateTime(2026, 12, 29);
      final days = centeredWeekDays(today, today);

      expect(days.length, 7);
      expect(days[0], DateTime(2026, 12, 26));
      expect(days[3], DateTime(2026, 12, 29));
      expect(days[6], DateTime(2027, 1, 1));
    });

    test('keeps same window when selecting another day inside current week',
        () {
      final today = DateTime(2026, 12, 29);
      final earlier = DateTime(2026, 12, 26);
      final later = DateTime(2027, 1, 1);

      expect(centeredWeekDays(earlier, today)[3], today);
      expect(centeredWeekDays(later, today)[3], today);
    });

    test('shifts in 7-day blocks when navigating to previous or next week', () {
      final today = DateTime(2026, 12, 29);

      final prevWeek = centeredWeekDays(today.subtract(const Duration(days: 7)), today);
      expect(prevWeek[0], DateTime(2026, 12, 19));
      expect(prevWeek[3], DateTime(2026, 12, 22));
      expect(prevWeek[6], DateTime(2026, 12, 25));

      final nextWeek = centeredWeekDays(today.add(const Duration(days: 7)), today);
      expect(nextWeek[0], DateTime(2027, 1, 2));
      expect(nextWeek[3], DateTime(2027, 1, 5));
      expect(nextWeek[6], DateTime(2027, 1, 8));
    });
  });
}
