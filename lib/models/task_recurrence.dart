import 'dart:convert';

import 'package:flutter/foundation.dart';

enum RecurrenceFrequency {
  day,
  week,
  month,
  year;

  static RecurrenceFrequency? tryParse(String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'day':
      case 'days':
      case 'daily':
        return RecurrenceFrequency.day;
      case 'week':
      case 'weeks':
      case 'weekly':
        return RecurrenceFrequency.week;
      case 'month':
      case 'months':
      case 'monthly':
        return RecurrenceFrequency.month;
      case 'year':
      case 'years':
      case 'yearly':
      case 'annual':
        return RecurrenceFrequency.year;
      default:
        return null;
    }
  }

  String singularLabel() => name;

  String pluralLabel() => '${name}s';
}

enum RecurrenceEndType {
  never,
  onDate,
  afterCount;

  static RecurrenceEndType fromName(String? raw) {
    switch (raw) {
      case 'onDate':
        return RecurrenceEndType.onDate;
      case 'afterCount':
        return RecurrenceEndType.afterCount;
      default:
        return RecurrenceEndType.never;
    }
  }
}

/// Complete recurrence specification inspired by Google Tasks "Repeats",
/// serialized into Google Tasks `notes` as:
/// `[Occurent:every 1 week on Mon,Wed,Fri; start=2026-12-19; end=2027-01-31]`
/// or with occurrence limit:
/// `[Occurent:every 2 days; start=2026-12-19; count=10; done=3]`.
@immutable
class TaskRecurrence {
  const TaskRecurrence({
    required this.frequency,
    this.interval = 1,
    this.daysOfWeek = const [],
    this.dayOfMonth,
    this.startDate,
    this.endType = RecurrenceEndType.never,
    this.endDate,
    this.maxOccurrences,
    this.completedCount = 0,
    this.lastCompletedDate,
    this.excludedDates = const [],
  });

  final RecurrenceFrequency frequency;

  /// Repeats every [interval] units of [frequency] (`>= 1`).
  final int interval;

  /// Sorted unique ISO weekdays (`1` = Mon .. `7` = Sun), used when
  /// [frequency] is [RecurrenceFrequency.week].
  final List<int> daysOfWeek;

  /// Optional day of month (`1..31`), used when [frequency] is
  /// [RecurrenceFrequency.month] (or [RecurrenceFrequency.year]).
  final int? dayOfMonth;

  /// Optional calendar start date (`YYYY-MM-DD`).
  final DateTime? startDate;

  /// Controls whether recurrence continues indefinitely, ends on [endDate],
  /// or ends after [maxOccurrences] completions.
  final RecurrenceEndType endType;

  /// Optional inclusive calendar end date (`YYYY-MM-DD`), used when
  /// [endType] is [RecurrenceEndType.onDate].
  final DateTime? endDate;

  /// Optional maximum number of occurrences (`>= 1`), used when
  /// [endType] is [RecurrenceEndType.afterCount].
  final int? maxOccurrences;

  /// Number of completed occurrences so far (`>= 0`).
  final int completedCount;

  /// Optional calendar date (`YYYY-MM-DD`) when the latest occurrence was
  /// completed. Allows the UI, widget, and calendar to show a recurring task
  /// as "completed today" while hiding tomorrow's rescheduled occurrence.
  final DateTime? lastCompletedDate;

  /// Optional sorted unique calendar dates (`YYYY-MM-DD`) explicitly skipped
  /// or deleted from this recurrence series.
  final List<DateTime> excludedDates;

  static const List<String> weekdayShortLabels = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static const Map<String, int> _weekdayNameToIso = {
    'mon': 1,
    'monday': 1,
    'sen': 1,
    'senin': 1,
    '1': 1,
    'tue': 2,
    'tues': 2,
    'tuesday': 2,
    'sel': 2,
    'selasa': 2,
    '2': 2,
    'wed': 3,
    'wednesday': 3,
    'rab': 3,
    'rabu': 3,
    '3': 3,
    'thu': 4,
    'thur': 4,
    'thurs': 4,
    'thursday': 4,
    'kam': 4,
    'kamis': 4,
    '4': 4,
    'fri': 5,
    'friday': 5,
    'jum': 5,
    'jumat': 5,
    '5': 5,
    'sat': 6,
    'saturday': 6,
    'sab': 6,
    'sabtu': 6,
    '6': 6,
    'sun': 7,
    'sunday': 7,
    'min': 7,
    'minggu': 7,
    '7': 7,
  };

  static final RegExp _everyClausePattern = RegExp(
    r'^every\s+(\d+)\s+(day|days|week|weeks|month|months|year|years)(?:\s+on\s+(.+))?$',
    caseSensitive: false,
  );

  static final RegExp _dayOfMonthPattern = RegExp(
    r'^day\s+(\d{1,2})$',
    caseSensitive: false,
  );

  static final RegExp _isoDatePattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  static List<int> normalizeWeekdays(Iterable<int> days) {
    final unique = days.where((d) => d >= 1 && d <= 7).toSet().toList()..sort();
    return List<int>.unmodifiable(unique);
  }

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static String formatIsoDate(DateTime date) {
    final d = _dateOnly(date);
    return '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
  }

  static DateTime? parseIsoDate(String? raw) {
    if (raw == null) return null;
    final match = _isoDatePattern.firstMatch(raw.trim());
    if (match == null) return null;
    final y = int.tryParse(match.group(1)!);
    final m = int.tryParse(match.group(2)!);
    final d = int.tryParse(match.group(3)!);
    if (y == null || m == null || d == null) return null;
    if (m < 1 || m > 12 || d < 1 || d > 31) return null;
    final candidate = DateTime(y, m, d);
    if (candidate.year != y || candidate.month != m || candidate.day != d) {
      return null;
    }
    return candidate;
  }

  static TaskRecurrence? fromLegacyDays(List<int> days) {
    final normalized = normalizeWeekdays(days);
    if (normalized.isEmpty) return null;
    if (normalized.length == 7) {
      return const TaskRecurrence(frequency: RecurrenceFrequency.day);
    }
    return TaskRecurrence(
      frequency: RecurrenceFrequency.week,
      daysOfWeek: normalized,
    );
  }

  int get safeInterval => interval < 1 ? 1 : interval;

  List<int> get normalizedDays => normalizeWeekdays(daysOfWeek);

  int get safeCompletedCount => completedCount < 0 ? 0 : completedCount;

  /// Legacy ISO weekday list for backward compatibility with existing DB/widget
  /// fields.
  List<int> get legacyRepeatDays {
    if (frequency == RecurrenceFrequency.day && safeInterval == 1) {
      return const [1, 2, 3, 4, 5, 6, 7];
    }
    if (frequency == RecurrenceFrequency.week) {
      return normalizedDays;
    }
    return const [];
  }

  bool get isExhausted {
    if (endType == RecurrenceEndType.afterCount &&
        maxOccurrences != null &&
        maxOccurrences! > 0) {
      return safeCompletedCount >= maxOccurrences!;
    }
    return false;
  }

  TaskRecurrence markOccurrenceCompleted({DateTime? completedDate}) {
    final day = _dateOnly(completedDate ?? DateTime.now());
    return copyWith(
      completedCount: safeCompletedCount + 1,
      lastCompletedDate: day,
    );
  }

  TaskRecurrence unmarkOccurrenceCompleted() {
    final nextCount = safeCompletedCount > 0 ? safeCompletedCount - 1 : 0;
    return copyWith(
      completedCount: nextCount,
      clearLastCompletedDate: true,
    );
  }

  static List<DateTime> normalizeExcludedDates(Iterable<DateTime> dates) {
    final map = <String, DateTime>{};
    for (final d in dates) {
      final only = _dateOnly(d);
      map[formatIsoDate(only)] = only;
    }
    final list = map.values.toList()..sort();
    return List<DateTime>.unmodifiable(list);
  }

  List<DateTime> get normalizedExcludedDates =>
      normalizeExcludedDates(excludedDates);

  bool isExcludedOn(DateTime date) {
    final target = _dateOnly(date);
    return excludedDates.any(
      (d) => d.year == target.year && d.month == target.month && d.day == target.day,
    );
  }

  TaskRecurrence excludeDate(DateTime date) {
    return copyWith(
      excludedDates: normalizeExcludedDates([...excludedDates, date]),
    );
  }

  TaskRecurrence endBefore(DateTime date) {
    final cutoff = _dateOnly(date).subtract(const Duration(days: 1));
    return copyWith(
      endType: RecurrenceEndType.onDate,
      endDate: cutoff,
    );
  }

  bool isCompletedOn(DateTime date) {
    final last = lastCompletedDate;
    if (last == null) return false;
    return last.year == date.year &&
        last.month == date.month &&
        last.day == date.day;
  }

  /// Returns `true` if this recurrence rule is scheduled to occur on [date]
  /// (calendar day comparison), respecting [startDate], [endDate], [interval],
  /// [daysOfWeek], and [dayOfMonth].
  bool occursOnDate(DateTime date, {DateTime? currentDue}) {
    final target = _dateOnly(date);
    final start = startDate != null ? _dateOnly(startDate!) : null;
    final due = currentDue != null ? _dateOnly(currentDue) : null;
    final end = endType == RecurrenceEndType.onDate && endDate != null
        ? _dateOnly(endDate!)
        : null;

    if (end != null && target.isAfter(end)) return false;
    if (isExcludedOn(target)) return false;

    final origin = start ?? due;
    if (origin != null && target.isBefore(origin)) return false;
    if (origin == null) return false;

    if (due != null && target.isBefore(due)) return false;

    final n = safeInterval;
    switch (frequency) {
      case RecurrenceFrequency.day:
        final diffDays = target.difference(origin).inDays;
        return diffDays >= 0 && diffDays % n == 0;

      case RecurrenceFrequency.week:
        final days = normalizedDays.isEmpty
            ? <int>[origin.weekday]
            : normalizedDays;
        if (!days.contains(target.weekday)) return false;
        final originMonday = _mondayOf(origin);
        final targetMonday = _mondayOf(target);
        final weeksDiff = targetMonday.difference(originMonday).inDays ~/ 7;
        return weeksDiff >= 0 && weeksDiff % n == 0;

      case RecurrenceFrequency.month:
        final targetDay = (dayOfMonth ?? origin.day).clamp(1, 31);
        final lastDayOfMonth = DateTime(target.year, target.month + 1, 0).day;
        final effectiveDay =
            targetDay > lastDayOfMonth ? lastDayOfMonth : targetDay;
        if (target.day != effectiveDay) return false;
        final monthsDiff =
            (target.year - origin.year) * 12 + (target.month - origin.month);
        return monthsDiff >= 0 && monthsDiff % n == 0;

      case RecurrenceFrequency.year:
        if (target.month != origin.month) return false;
        final targetDay = (dayOfMonth ?? origin.day).clamp(1, 31);
        final lastDayOfMonth = DateTime(target.year, target.month + 1, 0).day;
        final effectiveDay =
            targetDay > lastDayOfMonth ? lastDayOfMonth : targetDay;
        if (target.day != effectiveDay) return false;
        final yearsDiff = target.year - origin.year;
        return yearsDiff >= 0 && yearsDiff % n == 0;
    }
  }

  /// Formats the recurrence value inside `[Occurent:...]`.
  String toTagValue() {
    final n = safeInterval;
    final unit = n == 1 ? frequency.singularLabel() : frequency.pluralLabel();
    final head = StringBuffer('every $n $unit');

    if (frequency == RecurrenceFrequency.week) {
      final days = normalizedDays;
      if (days.isNotEmpty) {
        final names = days.map((d) => weekdayShortLabels[d - 1]).join(',');
        head.write(' on $names');
      }
    } else if (frequency == RecurrenceFrequency.month && dayOfMonth != null) {
      final clamped = dayOfMonth!.clamp(1, 31);
      head.write(' on day $clamped');
    }

    final parts = <String>[head.toString()];

    if (startDate != null) {
      parts.add('start=${formatIsoDate(startDate!)}');
    }
    if (endType == RecurrenceEndType.onDate && endDate != null) {
      parts.add('end=${formatIsoDate(endDate!)}');
    } else if (endType == RecurrenceEndType.afterCount &&
        maxOccurrences != null &&
        maxOccurrences! > 0) {
      parts.add('count=$maxOccurrences');
      if (safeCompletedCount > 0) {
        parts.add('done=$safeCompletedCount');
      }
    } else if (safeCompletedCount > 0) {
      parts.add('done=$safeCompletedCount');
    }
    if (lastCompletedDate != null) {
      parts.add('lastDone=${formatIsoDate(lastCompletedDate!)}');
    }
    final skipped = normalizedExcludedDates;
    if (skipped.isNotEmpty) {
      parts.add('skip=${skipped.map(formatIsoDate).join(',')}');
    }

    return parts.join('; ');
  }

  /// Formats the full Google Tasks tag: `[Occurent:...]`.
  String toTag() => '[Occurent:${toTagValue()}]';

  /// Parses the value inside `[Occurent:...]` (e.g.
  /// `every 1 week on Mon,Wed,Fri; start=2026-12-19; end=2027-01-31`).
  static TaskRecurrence? tryParseTagValue(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    final segments = trimmed
        .split(';')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (segments.isEmpty) return null;

    final head = segments.first;
    final match = _everyClausePattern.firstMatch(head);
    if (match == null) return null;

    final interval = int.tryParse(match.group(1)!);
    final frequency = RecurrenceFrequency.tryParse(match.group(2)!);
    if (interval == null || interval < 1 || frequency == null) return null;

    List<int> daysOfWeek = const [];
    int? dayOfMonth;
    final onClause = match.group(3)?.trim();
    if (onClause != null && onClause.isNotEmpty) {
      final domMatch = _dayOfMonthPattern.firstMatch(onClause);
      if (domMatch != null) {
        final parsedDom = int.tryParse(domMatch.group(1)!);
        if (parsedDom != null && parsedDom >= 1 && parsedDom <= 31) {
          dayOfMonth = parsedDom;
        }
      } else {
        daysOfWeek = _parseWeekdays(onClause);
      }
    }

    DateTime? startDate;
    DateTime? endDate;
    DateTime? lastCompletedDate;
    final excludedDates = <DateTime>[];
    int? maxOccurrences;
    var completedCount = 0;

    for (final segment in segments.skip(1)) {
      final eqIdx = segment.indexOf('=');
      if (eqIdx <= 0) continue;
      final key = segment.substring(0, eqIdx).trim().toLowerCase();
      final value = segment.substring(eqIdx + 1).trim();

      switch (key) {
        case 'start':
        case 'from':
          startDate = parseIsoDate(value);
        case 'end':
        case 'until':
          endDate = parseIsoDate(value);
        case 'count':
        case 'occurences':
        case 'occurrences':
        case 'times':
          final parsed = int.tryParse(value);
          if (parsed != null && parsed >= 1) {
            maxOccurrences = parsed;
          }
        case 'done':
        case 'completed':
          final parsed = int.tryParse(value);
          if (parsed != null && parsed >= 0) {
            completedCount = parsed;
          }
        case 'lastdone':
        case 'last_done':
        case 'lastcompleted':
          lastCompletedDate = parseIsoDate(value);
        case 'skip':
        case 'exclude':
        case 'excluded':
          for (final token in value.split(',')) {
            final d = parseIsoDate(token);
            if (d != null) excludedDates.add(d);
          }
      }
    }

    RecurrenceEndType endType = RecurrenceEndType.never;
    if (maxOccurrences != null) {
      endType = RecurrenceEndType.afterCount;
    } else if (endDate != null) {
      endType = RecurrenceEndType.onDate;
    }

    return TaskRecurrence(
      frequency: frequency,
      interval: interval,
      daysOfWeek: daysOfWeek,
      dayOfMonth: dayOfMonth,
      startDate: startDate,
      endType: endType,
      endDate: endType == RecurrenceEndType.onDate ? endDate : null,
      maxOccurrences:
          endType == RecurrenceEndType.afterCount ? maxOccurrences : null,
      completedCount: completedCount,
      lastCompletedDate: lastCompletedDate,
      excludedDates: normalizeExcludedDates(excludedDates),
    );
  }

  static List<int> _parseWeekdays(String raw) {
    final lower = raw.trim().toLowerCase();
    if (lower == 'daily' || lower == 'everyday') {
      return const [1, 2, 3, 4, 5, 6, 7];
    }
    if (lower == 'weekdays' || lower == 'mon-fri' || lower == 'mon–fri') {
      return const [1, 2, 3, 4, 5];
    }
    if (lower == 'weekends' || lower == 'sat-sun' || lower == 'sat–sun') {
      return const [6, 7];
    }
    final parsed = <int>[];
    for (final token in lower.split(RegExp(r'[\s,]+'))) {
      final iso = _weekdayNameToIso[token.trim()];
      if (iso != null) parsed.add(iso);
    }
    return normalizeWeekdays(parsed);
  }

  /// Short human-readable badge label for task tiles and home widgets.
  String get label {
    final n = safeInterval;
    switch (frequency) {
      case RecurrenceFrequency.day:
        return n == 1 ? 'Daily' : 'Every $n days';
      case RecurrenceFrequency.week:
        final days = normalizedDays;
        if (n == 1) {
          if (days.length == 7) return 'Daily';
          if (days.length == 5 && days[0] == 1 && days[4] == 5) {
            return 'Mon–Fri';
          }
          if (days.length == 2 && days[0] == 6 && days[1] == 7) {
            return 'Weekends';
          }
          if (days.isNotEmpty) {
            return days.map((d) => weekdayShortLabels[d - 1]).join(', ');
          }
          return 'Weekly';
        }
        if (days.isNotEmpty) {
          final dayStr = days.map((d) => weekdayShortLabels[d - 1]).join(', ');
          return 'Every $n wks · $dayStr';
        }
        return 'Every $n weeks';
      case RecurrenceFrequency.month:
        final domSuffix = dayOfMonth != null ? ' (d${dayOfMonth!})' : '';
        return n == 1 ? 'Monthly$domSuffix' : 'Every $n mos$domSuffix';
      case RecurrenceFrequency.year:
        return n == 1 ? 'Yearly' : 'Every $n yrs';
    }
  }

  /// Full readable summary including start date and end condition.
  String get fullDescription {
    final n = safeInterval;
    final unit = n == 1 ? frequency.singularLabel() : frequency.pluralLabel();
    final parts = <String>['Every $n $unit'];

    if (frequency == RecurrenceFrequency.week && normalizedDays.isNotEmpty) {
      final dayStr =
          normalizedDays.map((d) => weekdayShortLabels[d - 1]).join(', ');
      parts[0] = '${parts[0]} on $dayStr';
    } else if (frequency == RecurrenceFrequency.month && dayOfMonth != null) {
      parts[0] = '${parts[0]} on day $dayOfMonth';
    }

    if (startDate != null) {
      parts.add('from ${formatIsoDate(startDate!)}');
    }
    if (endType == RecurrenceEndType.onDate && endDate != null) {
      parts.add('until ${formatIsoDate(endDate!)}');
    } else if (endType == RecurrenceEndType.afterCount &&
        maxOccurrences != null) {
      if (safeCompletedCount > 0) {
        parts.add('$safeCompletedCount/$maxOccurrences done');
      } else {
        parts.add('$maxOccurrences×');
      }
    }
    return parts.join(' · ');
  }

  /// Computes the next occurrence calendar date strictly after the later of
  /// [currentDue] and today ([now]), while respecting [startDate], [endDate],
  /// and [maxOccurrences].
  ///
  /// Returns `null` when the recurrence has ended.
  DateTime? nextDate({DateTime? currentDue, DateTime? now}) {
    if (endType == RecurrenceEndType.afterCount &&
        maxOccurrences != null &&
        maxOccurrences! > 0) {
      if (safeCompletedCount + 1 >= maxOccurrences!) {
        return null;
      }
    }

    final today = _dateOnly(now ?? DateTime.now());
    final dueDate = currentDue != null ? _dateOnly(currentDue) : null;
    final start = startDate != null ? _dateOnly(startDate!) : null;
    final end = endType == RecurrenceEndType.onDate && endDate != null
        ? _dateOnly(endDate!)
        : null;

    final DateTime anchor;
    if (dueDate != null && dueDate.isAfter(today)) {
      anchor = dueDate;
    } else {
      anchor = today;
    }

    final n = safeInterval;
    DateTime candidate;

    switch (frequency) {
      case RecurrenceFrequency.day:
        if (dueDate != null && dueDate.isBefore(today) && n > 1) {
          final origin = start ?? dueDate;
          final elapsed = today.difference(origin).inDays;
          final steps = elapsed < 0 ? 0 : (elapsed ~/ n) + 1;
          candidate = origin.add(Duration(days: steps * n));
        } else if (start != null && anchor.isBefore(start)) {
          candidate = start;
        } else {
          candidate = anchor.add(Duration(days: n));
        }

      case RecurrenceFrequency.week:
        final days = normalizedDays.isEmpty
            ? <int>[(start ?? dueDate ?? anchor).weekday]
            : normalizedDays;
        final searchAfter = (start != null && anchor.isBefore(start))
            ? start.subtract(const Duration(days: 1))
            : anchor;

        final originMonday = _mondayOf(start ?? dueDate ?? searchAfter);
        candidate = _nextWeeklyCandidate(
          searchAfter: searchAfter,
          originMonday: originMonday,
          intervalWeeks: n,
          days: days,
        );

      case RecurrenceFrequency.month:
        final base = start ?? dueDate ?? anchor;
        final targetDay = (dayOfMonth ?? base.day).clamp(1, 31);
        final searchAfter = (start != null && anchor.isBefore(start))
            ? start.subtract(const Duration(days: 1))
            : anchor;

        var monthOffset =
            (searchAfter.year - base.year) * 12 + (searchAfter.month - base.month);
        if (monthOffset < 0) monthOffset = 0;
        final remainder = monthOffset % n;
        if (remainder != 0) {
          monthOffset += n - remainder;
        }

        candidate = _clampedMonthDate(base.year, base.month + monthOffset, targetDay);
        while (!candidate.isAfter(searchAfter)) {
          monthOffset += n;
          candidate = _clampedMonthDate(base.year, base.month + monthOffset, targetDay);
        }

      case RecurrenceFrequency.year:
        final base = start ?? dueDate ?? anchor;
        final targetMonth = base.month;
        final targetDay = (dayOfMonth ?? base.day).clamp(1, 31);
        final searchAfter = (start != null && anchor.isBefore(start))
            ? start.subtract(const Duration(days: 1))
            : anchor;

        var yearOffset = searchAfter.year - base.year;
        if (yearOffset < 0) yearOffset = 0;
        final remainder = yearOffset % n;
        if (remainder != 0) {
          yearOffset += n - remainder;
        }

        candidate = _clampedYearDate(base.year + yearOffset, targetMonth, targetDay);
        while (!candidate.isAfter(searchAfter)) {
          yearOffset += n;
          candidate =
              _clampedYearDate(base.year + yearOffset, targetMonth, targetDay);
        }
    }

    if (end != null && candidate.isAfter(end)) {
      return null;
    }
    var guard = 0;
    while (isExcludedOn(candidate) && guard < 366) {
      guard++;
      final nextRec = copyWith(completedCount: safeCompletedCount);
      final skipped = nextRec._stepOnceAfter(candidate);
      if (skipped == null || (end != null && skipped.isAfter(end))) {
        return null;
      }
      candidate = skipped;
    }
    if (isExcludedOn(candidate)) return null;
    return candidate;
  }

  DateTime? _stepOnceAfter(DateTime anchor) {
    final n = safeInterval;
    final start = startDate != null ? _dateOnly(startDate!) : null;
    switch (frequency) {
      case RecurrenceFrequency.day:
        return anchor.add(Duration(days: n));
      case RecurrenceFrequency.week:
        final days = normalizedDays.isEmpty
            ? <int>[(start ?? anchor).weekday]
            : normalizedDays;
        return _nextWeeklyCandidate(
          searchAfter: anchor,
          originMonday: _mondayOf(start ?? anchor),
          intervalWeeks: n,
          days: days,
        );
      case RecurrenceFrequency.month:
        final base = start ?? anchor;
        final targetDay = (dayOfMonth ?? base.day).clamp(1, 31);
        var monthOffset =
            (anchor.year - base.year) * 12 + (anchor.month - base.month);
        if (monthOffset < 0) monthOffset = 0;
        final remainder = monthOffset % n;
        if (remainder != 0) monthOffset += n - remainder;
        var candidate = _clampedMonthDate(base.year, base.month + monthOffset, targetDay);
        while (!candidate.isAfter(anchor)) {
          monthOffset += n;
          candidate = _clampedMonthDate(base.year, base.month + monthOffset, targetDay);
        }
        return candidate;
      case RecurrenceFrequency.year:
        final base = start ?? anchor;
        final targetDay = (dayOfMonth ?? base.day).clamp(1, 31);
        var yearOffset = anchor.year - base.year;
        if (yearOffset < 0) yearOffset = 0;
        final remainder = yearOffset % n;
        if (remainder != 0) yearOffset += n - remainder;
        var candidate = _clampedYearDate(base.year + yearOffset, base.month, targetDay);
        while (!candidate.isAfter(anchor)) {
          yearOffset += n;
          candidate = _clampedYearDate(base.year + yearOffset, base.month, targetDay);
        }
        return candidate;
    }
  }

  static DateTime _mondayOf(DateTime date) {
    final d = _dateOnly(date);
    return d.subtract(Duration(days: d.weekday - DateTime.monday));
  }

  static DateTime _nextWeeklyCandidate({
    required DateTime searchAfter,
    required DateTime originMonday,
    required int intervalWeeks,
    required List<int> days,
  }) {
    final currentMonday = _mondayOf(searchAfter);
    var weeksDiff = currentMonday.difference(originMonday).inDays ~/ 7;
    if (weeksDiff < 0) weeksDiff = 0;
    final rem = weeksDiff % intervalWeeks;

    if (rem == 0) {
      for (final weekday in days) {
        final c = currentMonday.add(Duration(days: weekday - 1));
        if (c.isAfter(searchAfter)) {
          return c;
        }
      }
      final nextMonday =
          originMonday.add(Duration(days: (weeksDiff + intervalWeeks) * 7));
      return nextMonday.add(Duration(days: days.first - 1));
    }

    final alignedWeeks = weeksDiff + (intervalWeeks - rem);
    final nextMonday = originMonday.add(Duration(days: alignedWeeks * 7));
    return nextMonday.add(Duration(days: days.first - 1));
  }

  static DateTime _clampedMonthDate(int year, int month, int targetDay) {
    final totalMonths = (year * 12) + (month - 1);
    final y = totalMonths ~/ 12;
    final m = (totalMonths % 12) + 1;
    final lastDay = DateTime(y, m + 1, 0).day;
    return DateTime(y, m, targetDay > lastDay ? lastDay : targetDay);
  }

  static DateTime _clampedYearDate(int year, int month, int targetDay) {
    final lastDay = DateTime(year, month + 1, 0).day;
    return DateTime(year, month, targetDay > lastDay ? lastDay : targetDay);
  }

  Map<String, dynamic> toJson() => {
        'frequency': frequency.name,
        'interval': safeInterval,
        'daysOfWeek': normalizedDays,
        if (dayOfMonth != null) 'dayOfMonth': dayOfMonth,
        if (startDate != null) 'startDate': formatIsoDate(startDate!),
        'endType': endType.name,
        if (endDate != null) 'endDate': formatIsoDate(endDate!),
        if (maxOccurrences != null) 'maxOccurrences': maxOccurrences,
        'completedCount': safeCompletedCount,
        if (lastCompletedDate != null)
          'lastCompletedDate': formatIsoDate(lastCompletedDate!),
        if (excludedDates.isNotEmpty)
          'excludedDates': normalizedExcludedDates.map(formatIsoDate).toList(),
      };

  String toJsonString() => jsonEncode(toJson());

  static TaskRecurrence? fromJson(Map<String, dynamic>? json) {
    if (json == null) return null;
    final freq = RecurrenceFrequency.tryParse(json['frequency'] as String? ?? '');
    if (freq == null) return null;
    final intervalRaw = json['interval'];
    final interval = intervalRaw is int ? intervalRaw : 1;
    final rawDays = json['daysOfWeek'];
    final days = rawDays is List
        ? normalizeWeekdays(rawDays.whereType<int>())
        : const <int>[];
    final dom = json['dayOfMonth'] as int?;
    final start = parseIsoDate(json['startDate'] as String?);
    final endType = RecurrenceEndType.fromName(json['endType'] as String?);
    final end = parseIsoDate(json['endDate'] as String?);
    final maxOcc = json['maxOccurrences'] as int?;
    final completed = json['completedCount'] as int? ?? 0;
    final lastDone = parseIsoDate(json['lastCompletedDate'] as String?);
    final rawExcluded = json['excludedDates'];
    final excluded = rawExcluded is List
        ? rawExcluded
            .whereType<String>()
            .map(parseIsoDate)
            .whereType<DateTime>()
            .toList()
        : const <DateTime>[];

    return TaskRecurrence(
      frequency: freq,
      interval: interval < 1 ? 1 : interval,
      daysOfWeek: days,
      dayOfMonth: (dom != null && dom >= 1 && dom <= 31) ? dom : null,
      startDate: start,
      endType: endType,
      endDate: endType == RecurrenceEndType.onDate ? end : null,
      maxOccurrences:
          endType == RecurrenceEndType.afterCount && maxOcc != null && maxOcc >= 1
              ? maxOcc
              : null,
      completedCount: completed < 0 ? 0 : completed,
      lastCompletedDate: lastDone,
      excludedDates: normalizeExcludedDates(excluded),
    );
  }

  static TaskRecurrence? tryFromJsonString(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return fromJson(decoded);
      }
      if (decoded is Map) {
        return fromJson(Map<String, dynamic>.from(decoded));
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  TaskRecurrence copyWith({
    RecurrenceFrequency? frequency,
    int? interval,
    List<int>? daysOfWeek,
    int? dayOfMonth,
    bool clearDayOfMonth = false,
    DateTime? startDate,
    bool clearStartDate = false,
    RecurrenceEndType? endType,
    DateTime? endDate,
    bool clearEndDate = false,
    int? maxOccurrences,
    bool clearMaxOccurrences = false,
    int? completedCount,
    DateTime? lastCompletedDate,
    bool clearLastCompletedDate = false,
    List<DateTime>? excludedDates,
  }) {
    return TaskRecurrence(
      frequency: frequency ?? this.frequency,
      interval: interval ?? this.interval,
      daysOfWeek: daysOfWeek != null
          ? normalizeWeekdays(daysOfWeek)
          : this.daysOfWeek,
      dayOfMonth: clearDayOfMonth ? null : (dayOfMonth ?? this.dayOfMonth),
      startDate: clearStartDate ? null : (startDate ?? this.startDate),
      endType: endType ?? this.endType,
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      maxOccurrences:
          clearMaxOccurrences ? null : (maxOccurrences ?? this.maxOccurrences),
      completedCount: completedCount ?? this.completedCount,
      lastCompletedDate: clearLastCompletedDate
          ? null
          : (lastCompletedDate ?? this.lastCompletedDate),
      excludedDates: excludedDates != null
          ? normalizeExcludedDates(excludedDates)
          : this.excludedDates,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TaskRecurrence &&
        other.frequency == frequency &&
        other.safeInterval == safeInterval &&
        listEquals(other.normalizedDays, normalizedDays) &&
        other.dayOfMonth == dayOfMonth &&
        other.startDate == startDate &&
        other.endType == endType &&
        other.endDate == endDate &&
        other.maxOccurrences == maxOccurrences &&
        other.safeCompletedCount == safeCompletedCount &&
        other.lastCompletedDate == lastCompletedDate &&
        listEquals(other.normalizedExcludedDates, normalizedExcludedDates);
  }

  @override
  int get hashCode => Object.hash(
        frequency,
        safeInterval,
        Object.hashAll(normalizedDays),
        dayOfMonth,
        startDate,
        endType,
        endDate,
        maxOccurrences,
        safeCompletedCount,
        lastCompletedDate,
        Object.hashAll(normalizedExcludedDates),
      );
}
