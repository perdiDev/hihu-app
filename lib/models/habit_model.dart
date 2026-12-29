import 'dart:convert';
import 'package:material_ui/material_ui.dart';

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

/// Curated constant icon map so `--tree-shake-icons` works safely.
class HabitIcons {
  HabitIcons._();

  static const String defaultKey = 'check';

  static const Map<String, IconData> all = {
    'check': Icons.check_circle_outline_rounded,
    'water': Icons.water_drop_outlined,
    'book': Icons.menu_book_rounded,
    'run': Icons.directions_run_rounded,
    'fitness': Icons.fitness_center_rounded,
    'meditate': Icons.self_improvement_rounded,
    'sleep': Icons.bedtime_outlined,
    'code': Icons.code_rounded,
    'heart': Icons.favorite_outline_rounded,
    'music': Icons.music_note_rounded,
    'sun': Icons.wb_sunny_outlined,
    'leaf': Icons.eco_outlined,
  };

  static IconData resolve(String? key) => all[key] ?? all[defaultKey]!;
}

/// Curated hex color swatches for habits.
class HabitColors {
  HabitColors._();

  static const String defaultHex = '#4F7CAC';

  static const List<String> palette = [
    '#4F7CAC', // Steel Blue
    '#4C956C', // Forest Sage
    '#D97757', // Terracotta
    '#8B6BB7', // Soft Lavender
    '#D4A33A', // Warm Amber
    '#C95D78', // Rose
    '#2A9D8F', // Teal
    '#5C6BC0', // Indigo
  ];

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
    this.frequency = HabitFrequency.daily,
    this.targetDays = const [1, 2, 3, 4, 5, 6, 7],
    this.targetCount = 1,
    this.weeklyTarget = 0,
    this.reminderTime,
    this.isArchived = false,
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
  final HabitFrequency frequency;

  /// ISO weekdays: 1 = Monday .. 7 = Sunday.
  final List<int> targetDays;

  /// Number of check-ins required per scheduled day (minimum 1).
  final int targetCount;

  /// Number of days per week required when [frequency] is `weeklyTarget`.
  final int weeklyTarget;

  /// Optional reminder time in `HH:mm` format.
  final String? reminderTime;
  final bool isArchived;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;

  IconData get icon => HabitIcons.resolve(iconKey);
  Color get color => HabitColors.parse(colorHex);
  int get safeTargetCount => targetCount < 1 ? 1 : targetCount;
  int get safeWeeklyTarget => weeklyTarget.clamp(1, 7);

  bool isScheduledOn(DateTime date) {
    if (frequency == HabitFrequency.daily ||
        frequency == HabitFrequency.weeklyTarget) {
      return true;
    }
    return targetDays.contains(date.weekday);
  }

  HabitModel copyWith({
    String? id,
    String? userId,
    String? title,
    String? description,
    String? iconKey,
    String? colorHex,
    HabitFrequency? frequency,
    List<int>? targetDays,
    int? targetCount,
    int? weeklyTarget,
    String? reminderTime,
    bool clearReminderTime = false,
    bool? isArchived,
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
      frequency: frequency ?? this.frequency,
      targetDays: targetDays ?? this.targetDays,
      targetCount: targetCount ?? this.targetCount,
      weeklyTarget: weeklyTarget ?? this.weeklyTarget,
      reminderTime:
          clearReminderTime ? null : (reminderTime ?? this.reminderTime),
      isArchived: isArchived ?? this.isArchived,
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
      'frequency': frequency.name,
      'target_days_json': jsonEncode(normalizedDays),
      'target_count': safeTargetCount,
      'weekly_target': weeklyTarget,
      'reminder_time': reminderTime,
      'is_archived': isArchived ? 1 : 0,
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
    final targetCountRaw = (map['target_count'] as num?)?.toInt() ?? 1;

    return HabitModel(
      id: map['id'] as String,
      userId: (map['user_id'] as String?) ?? '',
      title: (map['title'] as String?) ?? '',
      description: (map['description'] as String?) ?? '',
      iconKey: (map['icon_key'] as String?) ?? HabitIcons.defaultKey,
      colorHex: (map['color_hex'] as String?) ?? HabitColors.defaultHex,
      frequency: HabitFrequency.fromName(map['frequency'] as String?),
      targetDays: parsedDays.isEmpty ? const [1, 2, 3, 4, 5, 6, 7] : parsedDays,
      targetCount: targetCountRaw < 1 ? 1 : targetCountRaw,
      weeklyTarget: (map['weekly_target'] as num?)?.toInt() ?? 0,
      reminderTime: map['reminder_time'] as String?,
      isArchived: ((map['is_archived'] as num?)?.toInt() ?? 0) == 1,
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
      createdAt: (createdRaw != null ? DateTime.tryParse(createdRaw) : null) ??
          now,
      updatedAt: (updatedRaw != null ? DateTime.tryParse(updatedRaw) : null) ??
          now,
    );
  }
}
