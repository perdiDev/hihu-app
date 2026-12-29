/// Returns a DST-safe local date stripped of its time component.
DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

/// Returns a 7-day window aligned so that [today] sits in the exact center
/// (index 3), stepping in 7-day blocks when [selectedDate] moves outside the
/// current window.
List<DateTime> centeredWeekDays(DateTime selectedDate, DateTime today) {
  final t = dateOnly(today);
  final anchorStartUtc = DateTime.utc(t.year, t.month, t.day - 3);
  final selectedUtc = DateTime.utc(
    selectedDate.year,
    selectedDate.month,
    selectedDate.day,
  );
  final dayDiff = selectedUtc.difference(anchorStartUtc).inDays;
  final weekOffset = (dayDiff / 7).floor();
  final startDay = t.day - 3 + weekOffset * 7;

  return List<DateTime>.generate(
    7,
    (i) => DateTime(t.year, t.month, startDay + i),
  );
}
