import 'package:flutter/foundation.dart';
import '../models/task_priority.dart';
import '../models/task_status.dart';

/// Structured result extracted from a quick-add task input string.
@immutable
class ParsedQuickAdd {
  const ParsedQuickAdd({
    required this.title,
    this.notes = '',
    this.priority = TaskPriority.none,
    this.status = TaskStatus.todo,
    this.due,
    this.dueTime,
    this.isStarred = false,
    this.tags = const [],
  });

  final String title;
  final String notes;
  final TaskPriority priority;
  final TaskStatus status;
  final DateTime? due;
  final String? dueTime;
  final bool isStarred;
  final List<String> tags;

  bool get hasMetadata =>
      priority != TaskPriority.none ||
      status != TaskStatus.todo ||
      due != null ||
      dueTime != null ||
      isStarred ||
      tags.isNotEmpty;
}

/// Parses natural-language shortcuts (Indonesian & English) for quick task entry.
///
/// Supported tokens:
/// - Priority: `!p1`/`!high`/`!tinggi`, `!p2`/`!med`/`!sedang`, `!p3`/`!low`/`!rendah`
/// - Star: `!star` or `⭐`
/// - Dates: `hari ini`/`today`, `besok`/`tomorrow`, `lusa`,
///   weekdays (`senin`..`minggu`, `mon`..`sun`), `YYYY-MM-DD`, `DD/MM`
/// - Time: `14:00`, `jam 14`, `jam 9.30`, `pukul 14:30`, `9am`, `2:30pm`
/// - Tags: `#kerja`, `#kuliah`, etc. (extracted into [ParsedQuickAdd.tags] & notes)
class SmartQuickAddParser {
  SmartQuickAddParser._();

  static final RegExp _priorityP1 =
      RegExp(r'(?:^|\s)!(?:p1|high|tinggi)(?=\s|$)', caseSensitive: false);
  static final RegExp _priorityP2 =
      RegExp(r'(?:^|\s)!(?:p2|med|medium|sedang)(?=\s|$)', caseSensitive: false);
  static final RegExp _priorityP3 =
      RegExp(r'(?:^|\s)!(?:p3|low|rendah)(?=\s|$)', caseSensitive: false);
  static final RegExp _statusInProgress = RegExp(
    r'(?:^|\s)!(?:doing|wip|progress|inprogress|in_progress)(?=\s|$)',
    caseSensitive: false,
  );
  static final RegExp _statusBlocked = RegExp(
    r'(?:^|\s)!(?:blocked|waiting|hold)(?=\s|$)',
    caseSensitive: false,
  );
  static final RegExp _starRegex =
      RegExp(r'(?:^|\s)!star(?=\s|$)|⭐', caseSensitive: false);
  static final RegExp _tagRegex =
      RegExp(r'(?:^|\s)#([a-zA-Z0-9_-]{1,32})(?=\s|$)');

  static final RegExp _isoDateRegex =
      RegExp(r'(?:^|\s)(\d{4})-(\d{2})-(\d{2})(?=\s|$)');
  static final RegExp _slashDateRegex =
      RegExp(r'(?:^|\s)(\d{1,2})/(\d{1,2})(?=\s|$)');
  static final RegExp _todayRegex =
      RegExp(r'(?:^|\s)(?:hari\s+ini|today)(?=\s|$)', caseSensitive: false);
  static final RegExp _tomorrowRegex =
      RegExp(r'(?:^|\s)(?:besok|tomorrow)(?=\s|$)', caseSensitive: false);
  static final RegExp _dayAfterRegex =
      RegExp(r'(?:^|\s)lusa(?=\s|$)', caseSensitive: false);

  static final Map<String, int> _weekdays = {
    'senin': DateTime.monday,
    'mon': DateTime.monday,
    'monday': DateTime.monday,
    'selasa': DateTime.tuesday,
    'tue': DateTime.tuesday,
    'tuesday': DateTime.tuesday,
    'rabu': DateTime.wednesday,
    'wed': DateTime.wednesday,
    'wednesday': DateTime.wednesday,
    'kamis': DateTime.thursday,
    'thu': DateTime.thursday,
    'thursday': DateTime.thursday,
    'jumat': DateTime.friday,
    'fri': DateTime.friday,
    'friday': DateTime.friday,
    'sabtu': DateTime.saturday,
    'sat': DateTime.saturday,
    'saturday': DateTime.saturday,
    'minggu': DateTime.sunday,
    'sun': DateTime.sunday,
    'sunday': DateTime.sunday,
  };

  static final RegExp _weekdayRegex = RegExp(
    '(?:^|\\s)(${_weekdays.keys.join('|')})(?=\\s|\$)',
    caseSensitive: false,
  );

  static final RegExp _timePrefixRegex = RegExp(
    r'(?:^|\s)(?:jam|pukul)\s+(\d{1,2})(?:[:.](\d{2}))?(?=\s|$)',
    caseSensitive: false,
  );
  static final RegExp _timeAmPmRegex = RegExp(
    r'(?:^|\s)(\d{1,2})(?::(\d{2}))?\s*(am|pm)(?=\s|$)',
    caseSensitive: false,
  );
  static final RegExp _time24Regex = RegExp(
    r'(?:^|\s)([01]?\d|2[0-3]):([0-5]\d)(?=\s|$)',
  );

  static ParsedQuickAdd parse(String raw, {DateTime? now}) {
    final baseNow = now ?? DateTime.now();
    final today = DateTime(baseNow.year, baseNow.month, baseNow.day);

    var working = raw.trim();
    if (working.isEmpty) {
      return const ParsedQuickAdd(title: '');
    }

    // Priority
    var priority = TaskPriority.none;
    if (_priorityP1.hasMatch(working)) {
      priority = TaskPriority.high;
      working = working.replaceFirst(_priorityP1, ' ');
    } else if (_priorityP2.hasMatch(working)) {
      priority = TaskPriority.medium;
      working = working.replaceFirst(_priorityP2, ' ');
    } else if (_priorityP3.hasMatch(working)) {
      priority = TaskPriority.low;
      working = working.replaceFirst(_priorityP3, ' ');
    }

    // Status
    var status = TaskStatus.todo;
    if (_statusInProgress.hasMatch(working)) {
      status = TaskStatus.inProgress;
      working = working.replaceFirst(_statusInProgress, ' ');
    } else if (_statusBlocked.hasMatch(working)) {
      status = TaskStatus.blocked;
      working = working.replaceFirst(_statusBlocked, ' ');
    }

    // Star
    var isStarred = false;
    if (_starRegex.hasMatch(working)) {
      isStarred = true;
      working = working.replaceAll(_starRegex, ' ');
    }

    // Tags
    final tags = <String>[];
    final seenTags = <String>{};
    working = working.replaceAllMapped(_tagRegex, (m) {
      final tag = m.group(1)!.toLowerCase();
      if (seenTags.add(tag)) {
        tags.add(tag);
      }
      return ' ';
    });

    // Due date
    DateTime? due;
    final isoMatch = _isoDateRegex.firstMatch(working);
    if (isoMatch != null) {
      final y = int.tryParse(isoMatch.group(1)!);
      final m = int.tryParse(isoMatch.group(2)!);
      final d = int.tryParse(isoMatch.group(3)!);
      if (y != null && m != null && d != null && m >= 1 && m <= 12 && d >= 1 && d <= 31) {
        due = DateTime(y, m, d);
        working = working.replaceFirst(_isoDateRegex, ' ');
      }
    }

    if (due == null && _todayRegex.hasMatch(working)) {
      due = today;
      working = working.replaceFirst(_todayRegex, ' ');
    }
    if (due == null && _tomorrowRegex.hasMatch(working)) {
      due = today.add(const Duration(days: 1));
      working = working.replaceFirst(_tomorrowRegex, ' ');
    }
    if (due == null && _dayAfterRegex.hasMatch(working)) {
      due = today.add(const Duration(days: 2));
      working = working.replaceFirst(_dayAfterRegex, ' ');
    }
    if (due == null) {
      final slashMatch = _slashDateRegex.firstMatch(working);
      if (slashMatch != null) {
        final d = int.tryParse(slashMatch.group(1)!);
        final m = int.tryParse(slashMatch.group(2)!);
        if (d != null && m != null && m >= 1 && m <= 12 && d >= 1 && d <= 31) {
          var candidate = DateTime(today.year, m, d);
          if (candidate.isBefore(today)) {
            candidate = DateTime(today.year + 1, m, d);
          }
          due = candidate;
          working = working.replaceFirst(_slashDateRegex, ' ');
        }
      }
    }
    if (due == null) {
      final wdMatch = _weekdayRegex.firstMatch(working);
      if (wdMatch != null) {
        final target = _weekdays[wdMatch.group(1)!.toLowerCase()]!;
        var delta = (target - today.weekday) % 7;
        if (delta == 0) delta = 7;
        due = today.add(Duration(days: delta));
        working = working.replaceFirst(_weekdayRegex, ' ');
      }
    }

    // Due time
    String? dueTime;
    final prefixMatch = _timePrefixRegex.firstMatch(working);
    if (prefixMatch != null) {
      final h = int.tryParse(prefixMatch.group(1)!);
      final min = int.tryParse(prefixMatch.group(2) ?? '0') ?? 0;
      if (h != null && h >= 0 && h <= 23 && min >= 0 && min <= 59) {
        dueTime = _formatHHmm(h, min);
        working = working.replaceFirst(_timePrefixRegex, ' ');
      }
    }
    if (dueTime == null) {
      final ampmMatch = _timeAmPmRegex.firstMatch(working);
      if (ampmMatch != null) {
        var h = int.tryParse(ampmMatch.group(1)!) ?? -1;
        final min = int.tryParse(ampmMatch.group(2) ?? '0') ?? 0;
        final period = ampmMatch.group(3)!.toLowerCase();
        if (h >= 1 && h <= 12 && min >= 0 && min <= 59) {
          if (period == 'pm' && h != 12) h += 12;
          if (period == 'am' && h == 12) h = 0;
          dueTime = _formatHHmm(h, min);
          working = working.replaceFirst(_timeAmPmRegex, ' ');
        }
      }
    }
    if (dueTime == null) {
      final t24Match = _time24Regex.firstMatch(working);
      if (t24Match != null) {
        final h = int.tryParse(t24Match.group(1)!);
        final min = int.tryParse(t24Match.group(2)!);
        if (h != null && min != null) {
          dueTime = _formatHHmm(h, min);
          working = working.replaceFirst(_time24Regex, ' ');
        }
      }
    }

    // If a time was specified without an explicit date, default to today.
    if (dueTime != null && due == null) {
      due = today;
    }

    final cleanTitle = working.replaceAll(RegExp(r'\s+'), ' ').trim();
    // If user only typed metadata tokens without a real title, fall back to raw.
    if (cleanTitle.isEmpty) {
      return ParsedQuickAdd(title: raw.trim());
    }

    final notes = tags.map((t) => '#$t').join(' ');

    return ParsedQuickAdd(
      title: cleanTitle,
      notes: notes,
      priority: priority,
      status: status,
      due: due,
      dueTime: dueTime,
      isStarred: isStarred,
      tags: tags,
    );
  }

  static String _formatHHmm(int hour, int minute) =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}
