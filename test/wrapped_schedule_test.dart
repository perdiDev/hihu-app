import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/models/wrapped_stats.dart';
import 'package:hihuu/services/wrapped_schedule.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('WrappedSchedule.activeEntries', () {
    test('returns empty on mid-week, mid-month day', () {
      // Saturday, Jan 2, 2027
      expect(WrappedSchedule.activeEntries(DateTime(2027, 1, 2)), isEmpty);
      // Wednesday, Jan 13, 2027
      expect(WrappedSchedule.activeEntries(DateTime(2027, 1, 13)), isEmpty);
    });

    test('returns weekly entry on Sunday anchored to current week', () {
      // Sunday, Jan 10, 2027
      final entries = WrappedSchedule.activeEntries(DateTime(2027, 1, 10));
      expect(entries, hasLength(1));
      expect(entries.single.period, WrappedPeriod.weekly);
      expect(entries.single.anchor, DateTime(2027, 1, 10));
      expect(entries.single.periodKey, 'weekly_2027-01-04');
    });

    test('returns weekly entry on Monday anchored to previous week with same key', () {
      // Monday, Jan 11, 2027 (next day after Sunday Jan 10)
      final entries = WrappedSchedule.activeEntries(DateTime(2027, 1, 11));
      expect(entries, hasLength(1));
      expect(entries.single.period, WrappedPeriod.weekly);
      expect(entries.single.anchor, DateTime(2027, 1, 10));
      expect(entries.single.periodKey, 'weekly_2027-01-04');
    });

    test('returns monthly entry on last 2 days of month', () {
      // Jan 29 (not last 2 days)
      expect(WrappedSchedule.activeEntries(DateTime(2027, 1, 29)), isEmpty);
      // Jan 30 (Saturday, 2nd to last day)
      final jan30 = WrappedSchedule.activeEntries(DateTime(2027, 1, 30));
      expect(jan30, hasLength(1));
      expect(jan30.single.period, WrappedPeriod.monthly);
      expect(jan30.single.anchor, DateTime(2027, 1, 1));
      expect(jan30.single.periodKey, 'monthly_2027-01');

      // Feb 27, 2027 (non-leap year, 2nd to last day)
      final feb27 = WrappedSchedule.activeEntries(DateTime(2027, 2, 27));
      expect(feb27, hasLength(1));
      expect(feb27.single.period, WrappedPeriod.monthly);
      expect(feb27.single.periodKey, 'monthly_2027-02');

      // Feb 28, 2028 (leap year, 2nd to last day — Monday so weekly is also active)
      final feb28Leap = WrappedSchedule.activeEntries(DateTime(2028, 2, 28));
      expect(feb28Leap.any((e) => e.period == WrappedPeriod.monthly), isTrue);
      expect(
        feb28Leap.firstWhere((e) => e.period == WrappedPeriod.monthly).periodKey,
        'monthly_2028-02',
      );
    });

    test('returns two separate entries when Sunday/Monday falls at end of month', () {
      // Sunday, Jan 31, 2027
      final entries = WrappedSchedule.activeEntries(DateTime(2027, 1, 31));
      expect(entries, hasLength(2));
      expect(entries.map((e) => e.period).toList(), [
        WrappedPeriod.weekly,
        WrappedPeriod.monthly,
      ]);
      expect(entries[0].periodKey, 'weekly_2027-01-25');
      expect(entries[1].periodKey, 'monthly_2027-01');
    });
  });

  group('WrappedSchedule seen state', () {
    test('persists seen period keys per userId and picks first unseen', () async {
      SharedPreferences.setMockInitialValues({});
      final entries = WrappedSchedule.activeEntries(DateTime(2027, 1, 31));

      final initialSeen = await WrappedSchedule.loadSeenPeriodKeys(
        entries,
        userId: 'u1',
      );
      expect(initialSeen, isEmpty);

      // Prioritizes monthly when both are unseen
      expect(
        WrappedSchedule.firstUnseenEntry(entries, initialSeen)?.period,
        WrappedPeriod.monthly,
      );

      await WrappedSchedule.markSeen('monthly_2027-01', userId: 'u1');
      final afterMonthly = await WrappedSchedule.loadSeenPeriodKeys(
        entries,
        userId: 'u1',
      );
      expect(afterMonthly, {'monthly_2027-01'});
      expect(
        WrappedSchedule.firstUnseenEntry(entries, afterMonthly)?.period,
        WrappedPeriod.weekly,
      );

      // Different user still sees monthly as unseen
      final otherUserSeen = await WrappedSchedule.loadSeenPeriodKeys(
        entries,
        userId: 'u2',
      );
      expect(otherUserSeen, isEmpty);

      await WrappedSchedule.markSeen('weekly_2027-01-25', userId: 'u1');
      final afterAll = await WrappedSchedule.loadSeenPeriodKeys(
        entries,
        userId: 'u1',
      );
      expect(WrappedSchedule.firstUnseenEntry(entries, afterAll), isNull);
    });
  });
}
