import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'dart:convert';
import 'package:material_ui/material_ui.dart';

enum HabitType {
  build,
  quit;

  static HabitType fromName(String? value) {
    if (value == 'quit') return HabitType.quit;
    return HabitType.build;
  }
}

enum HabitFrequency {
  daily,
  specificDays,
  weeklyTarget;

  static HabitFrequency fromName(String? value) {
    if (value == 'specificDays') return HabitFrequency.specificDays;
    if (value == 'weeklyTarget') return HabitFrequency.weeklyTarget;
    return HabitFrequency.daily;
  }
}

enum HabitTimeOfDay {
  morning,
  afternoon,
  evening,
  night,
  anytime;

  static HabitTimeOfDay fromName(String? value) {
    for (final v in HabitTimeOfDay.values) {
      if (v.name == value) return v;
    }
    return HabitTimeOfDay.anytime;
  }

  IconData get icon {
    switch (this) {
      case HabitTimeOfDay.morning:
        return LucideIcons.sun;
      case HabitTimeOfDay.afternoon:
        return LucideIcons.sun;
      case HabitTimeOfDay.evening:
        return LucideIcons.sunrise;
      case HabitTimeOfDay.night:
        return LucideIcons.moon;
      case HabitTimeOfDay.anytime:
        return LucideIcons.clock;
    }
  }
}

enum HabitEndMode {
  none,
  date,
  repetitions;

  static HabitEndMode fromName(String? value) {
    if (value == 'date') return HabitEndMode.date;
    if (value == 'repetitions') return HabitEndMode.repetitions;
    return HabitEndMode.none;
  }
}

/// Curated constant icon map so `--tree-shake-icons` works safely.
class HabitIcons {
  HabitIcons._();

  static const String defaultKey = 'check';

  static const Map<String, IconData> all = {
    'check': LucideIcons.circleCheck,
    'water': LucideIcons.droplets,
    'book': LucideIcons.bookOpen,
    'run': LucideIcons.footprints,
    'fitness': LucideIcons.dumbbell,
    'meditate': LucideIcons.flower2,
    'sleep': LucideIcons.moon,
    'code': LucideIcons.code,
    'heart': LucideIcons.heart,
    'music': LucideIcons.music,
    'sun': LucideIcons.sun,
    'leaf': LucideIcons.leaf,
    'flame': LucideIcons.flame,
    'zap': LucideIcons.zap,
    'star': LucideIcons.star,
    'trophy': LucideIcons.trophy,
    'target': LucideIcons.target,
    'flag': LucideIcons.flag,
    'sparkles': LucideIcons.sparkles,
    'sunrise': LucideIcons.sunrise,
    'sun_moon': LucideIcons.sunMoon,
    'snowflake': LucideIcons.snowflake,
    'briefcase': LucideIcons.briefcase,
    'pencil': LucideIcons.pencil,
    'note': LucideIcons.filePenLine,
    'journal': LucideIcons.stickyNote,
    'lightbulb': LucideIcons.lightbulb,
    'terminal': LucideIcons.terminal,
    'timer': LucideIcons.timer,
    'alarm': LucideIcons.alarmClock,
    'calendar': LucideIcons.calendarCheck,
    'repeat': LucideIcons.repeat,
    'list': LucideIcons.listChecks,
    'trend': LucideIcons.trendingUp,
    'chart': LucideIcons.barChart3,
    'shield': LucideIcons.shieldCheck,
    'badge': LucideIcons.badgeCheck,
    'home': LucideIcons.house,
    'globe': LucideIcons.globe,
    'gamepad': LucideIcons.gamepad2,
    'palette': LucideIcons.palette,
    'ban': LucideIcons.ban,
    'clock': LucideIcons.clock,
    'bell': LucideIcons.bell,
    'pin': LucideIcons.pin,
    'layers': LucideIcons.layers,
    'link': LucideIcons.link,
    'line_chart': LucideIcons.lineChart,
  };

  static IconData resolve(String? key) => all[key] ?? all[defaultKey]!;
}

/// Curated hex color swatches for habits.
class HabitColors {
  HabitColors._();

  static const String defaultHex = '#4F7CAC';

  static const List<String> palette = [
    // Blues & Cyan
    '#4F7CAC', // Steel Blue
    '#3B82F6', // Bright Blue
    '#06B6D4', // Cyan
    // Teals & Greens
    '#14B8A6', // Teal
    '#2A9D8F', // Deep Teal
    '#10B981', // Emerald
    '#4C956C', // Forest Sage
    '#65A30D', // Olive Lime
    // Yellows, Ambers & Oranges
    '#EAB308', // Sun Yellow
    '#D4A33A', // Warm Amber
    '#F97316', // Orange
    '#D97757', // Terracotta
    // Reds, Corals & Pinks
    '#EF4444', // Coral Red
    '#E11D48', // Crimson
    '#C95D78', // Rose
    '#EC4899', // Pink
    // Purples & Indigos
    '#A855F7', // Purple
    '#8B6BB7', // Soft Lavender
    '#6366F1', // Indigo
    '#5C6BC0', // Periwinkle
    // Neutral
    '#64748B', // Slate
  ];

  static String toHex(Color color) {
    final rgb = color.toARGB32() & 0x00FFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  static bool isInPalette(String hex) {
    final normalized = hex.trim().toLowerCase();
    return palette.any((p) => p.toLowerCase() == normalized);
  }

  static Color parse(String? hex, {Color fallback = const Color(0xFF4F7CAC)}) {
    if (hex == null || hex.trim().isEmpty) return fallback;
    final clean = hex.trim().replaceAll('#', '');
    if (clean.length == 6) {
      final value = int.tryParse('FF$clean', radix: 16);
      if (value != null) return Color(value);
    } else if (clean.length == 8) {
      final value = int.tryParse(clean, radix: 16);
      if (value != null) return Color(value);
    }
    return fallback;
  }
}

class HabitModel {
  const HabitModel({
    required this.id,
    required this.userId,
    required this.title,
    this.description = '',
    this.iconKey = HabitIcons.defaultKey,
    this.colorHex = HabitColors.defaultHex,
    this.habitType = HabitType.build,
    this.frequency = HabitFrequency.daily,
    this.targetDays = const [1, 2, 3, 4, 5, 6, 7],
    this.targetCount = 1,
    this.unit = '',
    this.stepSize = 1,
    this.category = '',
    this.focusDurationMinutes = 0,
    this.weeklyTarget = 0,
    this.reminderTime,
    this.timeOfDay = HabitTimeOfDay.anytime,
    this.startDate,
    this.endMode = HabitEndMode.none,
    this.endDate,
    this.endRepetitions,
    this.isArchived = false,
    this.isTrashed = false,
    this.trashedAt,
    this.sortOrder = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String userId;
  final String title;
  final String description;
  final String iconKey;
  final String colorHex;
  final HabitType habitType;
  final HabitFrequency frequency;

  /// ISO weekdays: 1 = Monday .. 7 = Sunday.
  final List<int> targetDays;

  /// Number of check-ins or quantitative target required per scheduled day (min 1).
  final int targetCount;

  /// Optional quantitative unit label (e.g. "ml", "min", "pages").
  final String unit;

  /// Quick-add step increment per check-in tap (minimum 1).
  final int stepSize;

  /// Optional category / tag (e.g. "Health", "Study", "Work").
  final String category;

  /// Optional linked Focus Timer duration in minutes (0 = not linked).
  final int focusDurationMinutes;

  /// Number of days per week required when [frequency] is `weeklyTarget`.
  final int weeklyTarget;

  /// Optional reminder time in `HH:mm` format.
  final String? reminderTime;
  final HabitTimeOfDay timeOfDay;

  /// Optional start date (date-only). When set, the habit does not appear
  /// before this date. New habits default to today.
  final DateTime? startDate;

  /// How the habit ends: never (`none`), on a specific date (`date`), or
  /// after a target number of completed days (`repetitions`).
  final HabitEndMode endMode;

  /// Optional end date (date-only) used when [endMode] is `date`.
  final DateTime? endDate;

  /// Optional repetition count (min 1) used when [endMode] is `repetitions`.
  final int? endRepetitions;

  final bool isArchived;
  final bool isTrashed;
  final DateTime? trashedAt;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Effective timestamp when this habit entered the trash.
  DateTime get effectiveTrashedAt => trashedAt ?? updatedAt;

  IconData get icon => HabitIcons.resolve(iconKey);
  Color get color => HabitColors.parse(colorHex);
  int get safeTargetCount => targetCount < 1 ? 1 : targetCount;
  int get safeStepSize => stepSize < 1 ? 1 : stepSize.clamp(1, safeTargetCount);
  int get safeWeeklyTarget => weeklyTarget.clamp(1, 7);
  bool get isQuitHabit => habitType == HabitType.quit;
  bool get hasUnit => unit.trim().isNotEmpty;
  bool get hasCategory => category.trim().isNotEmpty;
  bool get hasFocusTimer => focusDurationMinutes > 0;

  /// Formats a numeric value with the habit's optional unit (e.g. "500 ml").
  String formatValue(int value) {
    final u = unit.trim();
    return u.isEmpty ? '$value' : '$value $u';
  }

  bool isScheduledOn(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    if (startDate != null) {
      final start = DateTime(startDate!.year, startDate!.month, startDate!.day);
      if (day.isBefore(start)) return false;
    }
    if (endMode == HabitEndMode.date && endDate != null) {
      final end = DateTime(endDate!.year, endDate!.month, endDate!.day);
      if (day.isAfter(end)) return false;
    }
    if (frequency == HabitFrequency.daily ||
        frequency == HabitFrequency.weeklyTarget) {
      return true;
    }
    return targetDays.contains(date.weekday);
  }

  static String? formatDateOnly(DateTime? date) {
    if (date == null) return null;
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static DateTime? parseDateOnly(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final trimmed = raw.trim();
    final parts = trimmed.split('-');
    if (parts.length == 3) {
      final y = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      final d = int.tryParse(parts[2]);
      if (y != null && m != null && d != null) {
        return DateTime(y, m, d);
      }
    }
    final parsed = DateTime.tryParse(trimmed);
    if (parsed == null) return null;
    return DateTime(parsed.year, parsed.month, parsed.day);
  }

  HabitModel copyWith({
    String? id,
    String? userId,
    String? title,
    String? description,
    String? iconKey,
    String? colorHex,
    HabitType? habitType,
    HabitFrequency? frequency,
    List<int>? targetDays,
    int? targetCount,
    String? unit,
    int? stepSize,
    String? category,
    int? focusDurationMinutes,
    int? weeklyTarget,
    String? reminderTime,
    bool clearReminderTime = false,
    HabitTimeOfDay? timeOfDay,
    DateTime? startDate,
    bool clearStartDate = false,
    HabitEndMode? endMode,
    DateTime? endDate,
    bool clearEndDate = false,
    int? endRepetitions,
    bool clearEndRepetitions = false,
    bool? isArchived,
    bool? isTrashed,
    DateTime? trashedAt,
    bool clearTrashedAt = false,
    int? sortOrder,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return HabitModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: description ?? this.description,
      iconKey: iconKey ?? this.iconKey,
      colorHex: colorHex ?? this.colorHex,
      habitType: habitType ?? this.habitType,
      frequency: frequency ?? this.frequency,
      targetDays: targetDays ?? this.targetDays,
      targetCount: targetCount ?? this.targetCount,
      unit: unit ?? this.unit,
      stepSize: stepSize ?? this.stepSize,
      category: category ?? this.category,
      focusDurationMinutes: focusDurationMinutes ?? this.focusDurationMinutes,
      weeklyTarget: weeklyTarget ?? this.weeklyTarget,
      reminderTime:
          clearReminderTime ? null : (reminderTime ?? this.reminderTime),
      timeOfDay: timeOfDay ?? this.timeOfDay,
      startDate: clearStartDate ? null : (startDate ?? this.startDate),
      endMode: endMode ?? this.endMode,
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      endRepetitions: clearEndRepetitions
          ? null
          : (endRepetitions ?? this.endRepetitions),
      isArchived: isArchived ?? this.isArchived,
      isTrashed: isTrashed ?? this.isTrashed,
      trashedAt: clearTrashedAt ? null : (trashedAt ?? this.trashedAt),
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap({String? overrideUserId}) {
    final normalizedDays = targetDays
        .where((d) => d >= 1 && d <= 7)
        .toSet()
        .toList()
      ..sort();
    return {
      'id': id,
      'user_id': overrideUserId ?? userId,
      'title': title,
      'description': description,
      'icon_key': iconKey,
      'color_hex': colorHex,
      'habit_type': habitType.name,
      'frequency': frequency.name,
      'target_days_json': jsonEncode(normalizedDays),
      'target_count': safeTargetCount,
      'unit': unit.trim(),
      'step_size': safeStepSize,
      'category': category.trim(),
      'focus_duration_minutes':
          focusDurationMinutes < 0 ? 0 : focusDurationMinutes,
      'weekly_target': weeklyTarget,
      'reminder_time': reminderTime,
      'time_of_day': timeOfDay.name,
      'start_date': formatDateOnly(startDate),
      'end_mode': endMode.name,
      'end_date': formatDateOnly(endDate),
      'end_repetitions': endRepetitions,
      'is_archived': isArchived ? 1 : 0,
      'is_trashed': isTrashed ? 1 : 0,
      'trashed_at': trashedAt?.toIso8601String(),
      'sort_order': sortOrder,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory HabitModel.fromMap(Map<String, Object?> map) {
    List<int> parsedDays = const [1, 2, 3, 4, 5, 6, 7];
    final daysRaw = map['target_days_json'];
    if (daysRaw is String && daysRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(daysRaw);
        if (decoded is List) {
          parsedDays = decoded
              .whereType<num>()
              .map((n) => n.toInt())
              .where((d) => d >= 1 && d <= 7)
              .toSet()
              .toList()
            ..sort();
        }
      } catch (_) {
        // Fallback to all weekdays on malformed JSON.
      }
    }

    final now = DateTime.now();
    final createdRaw = map['created_at'] as String?;
    final updatedRaw = map['updated_at'] as String?;
    final trashedRaw = map['trashed_at'] as String?;
    final targetCountRaw = (map['target_count'] as num?)?.toInt() ?? 1;
    final stepSizeRaw = (map['step_size'] as num?)?.toInt() ?? 1;
    final focusMinRaw = (map['focus_duration_minutes'] as num?)?.toInt() ?? 0;

    return HabitModel(
      id: map['id'] as String,
      userId: (map['user_id'] as String?) ?? '',
      title: (map['title'] as String?) ?? '',
      description: (map['description'] as String?) ?? '',
      iconKey: (map['icon_key'] as String?) ?? HabitIcons.defaultKey,
      colorHex: (map['color_hex'] as String?) ?? HabitColors.defaultHex,
      habitType: HabitType.fromName(map['habit_type'] as String?),
      frequency: HabitFrequency.fromName(map['frequency'] as String?),
      targetDays: parsedDays.isEmpty ? const [1, 2, 3, 4, 5, 6, 7] : parsedDays,
      targetCount: targetCountRaw < 1 ? 1 : targetCountRaw,
      unit: (map['unit'] as String?) ?? '',
      stepSize: stepSizeRaw < 1 ? 1 : stepSizeRaw,
      category: (map['category'] as String?) ?? '',
      focusDurationMinutes: focusMinRaw < 0 ? 0 : focusMinRaw,
      weeklyTarget: (map['weekly_target'] as num?)?.toInt() ?? 0,
      reminderTime: map['reminder_time'] as String?,
      timeOfDay: HabitTimeOfDay.fromName(map['time_of_day'] as String?),
      startDate: parseDateOnly(map['start_date'] as String?),
      endMode: HabitEndMode.fromName(map['end_mode'] as String?),
      endDate: parseDateOnly(map['end_date'] as String?),
      endRepetitions: (map['end_repetitions'] as num?)?.toInt(),
      isArchived: ((map['is_archived'] as num?)?.toInt() ?? 0) == 1,
      isTrashed: ((map['is_trashed'] as num?)?.toInt() ?? 0) == 1,
      trashedAt: trashedRaw != null ? DateTime.tryParse(trashedRaw) : null,
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
      createdAt: (createdRaw != null ? DateTime.tryParse(createdRaw) : null) ??
          now,
      updatedAt: (updatedRaw != null ? DateTime.tryParse(updatedRaw) : null) ??
          now,
    );
  }
}
