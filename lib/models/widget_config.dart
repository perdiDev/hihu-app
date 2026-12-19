import 'package:flutter/material.dart';

enum WidgetThemePreference {
  dark,
  light,
  system;

  String get label {
    switch (this) {
      case WidgetThemePreference.dark:
        return 'Dark';
      case WidgetThemePreference.light:
        return 'Light';
      case WidgetThemePreference.system:
        return 'System';
    }
  }
}

class WidgetConfig {
  const WidgetConfig({
    this.themePreference = WidgetThemePreference.dark,
    this.backgroundOpacity = 0.88,
    this.accentColorHex = '#4F8CFF',
    this.compactMode = false,
    this.showCompleted = false,
    this.showDueDate = true,
    this.showPriority = true,
    this.selectedTaskListId,
    this.maxTasks = 15,
    this.syncIntervalMinutes = 30,
  });

  final WidgetThemePreference themePreference;
  final double backgroundOpacity;
  final String accentColorHex;
  final bool compactMode;
  final bool showCompleted;
  final bool showDueDate;
  final bool showPriority;
  final String? selectedTaskListId;
  final int maxTasks;
  final int syncIntervalMinutes;

  static const List<String> accentPresets = [
    '#4F8CFF', // Blue
    '#10B981', // Emerald
    '#8B5CF6', // Violet
    '#F59E0B', // Amber
    '#EF4444', // Coral Red
    '#06B6D4', // Cyan
    '#EC4899', // Pink
  ];

  Color get accentColor {
    final clean = accentColorHex.replaceFirst('#', '');
    final value = int.tryParse(clean, radix: 16);
    if (value == null) return const Color(0xFF4F8CFF);
    return Color(0xFF000000 | value);
  }

  WidgetConfig copyWith({
    WidgetThemePreference? themePreference,
    double? backgroundOpacity,
    String? accentColorHex,
    bool? compactMode,
    bool? showCompleted,
    bool? showDueDate,
    bool? showPriority,
    String? selectedTaskListId,
    bool clearSelectedTaskList = false,
    int? maxTasks,
    int? syncIntervalMinutes,
  }) {
    return WidgetConfig(
      themePreference: themePreference ?? this.themePreference,
      backgroundOpacity: backgroundOpacity ?? this.backgroundOpacity,
      accentColorHex: accentColorHex ?? this.accentColorHex,
      compactMode: compactMode ?? this.compactMode,
      showCompleted: showCompleted ?? this.showCompleted,
      showDueDate: showDueDate ?? this.showDueDate,
      showPriority: showPriority ?? this.showPriority,
      selectedTaskListId: clearSelectedTaskList
          ? null
          : (selectedTaskListId ?? this.selectedTaskListId),
      maxTasks: maxTasks ?? this.maxTasks,
      syncIntervalMinutes: syncIntervalMinutes ?? this.syncIntervalMinutes,
    );
  }

  Map<String, dynamic> toJson() => {
        'themePreference': themePreference.name,
        'backgroundOpacity': backgroundOpacity.clamp(0.25, 1.0),
        'accentColorHex': accentColorHex,
        'compactMode': compactMode,
        'showCompleted': showCompleted,
        'showDueDate': showDueDate,
        'showPriority': showPriority,
        'selectedTaskListId': selectedTaskListId,
        'maxTasks': maxTasks,
        'syncIntervalMinutes': syncIntervalMinutes,
      };

  factory WidgetConfig.fromJson(Map<String, dynamic> json) {
    final themeStr = json['themePreference'] as String? ?? 'dark';
    final theme = WidgetThemePreference.values.firstWhere(
      (value) => value.name == themeStr,
      orElse: () => WidgetThemePreference.dark,
    );
    return WidgetConfig(
      themePreference: theme,
      backgroundOpacity:
          ((json['backgroundOpacity'] as num?)?.toDouble() ?? 0.88)
              .clamp(0.25, 1.0),
      accentColorHex: json['accentColorHex'] as String? ?? '#4F8CFF',
      compactMode: json['compactMode'] as bool? ?? false,
      showCompleted: json['showCompleted'] as bool? ?? false,
      showDueDate: json['showDueDate'] as bool? ?? true,
      showPriority: json['showPriority'] as bool? ?? true,
      selectedTaskListId: json['selectedTaskListId'] as String?,
      maxTasks: (json['maxTasks'] as num?)?.toInt() ?? 15,
      syncIntervalMinutes: (json['syncIntervalMinutes'] as num?)?.toInt() ?? 30,
    );
  }
}
