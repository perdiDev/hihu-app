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

enum WidgetKind {
  taskList,
  focusTask,
  todayDue,
  progressSummary,
  quickCapture,
  calendar;

  String get androidProviderName {
    switch (this) {
      case WidgetKind.taskList:
        return 'GTaskWidgetProvider';
      case WidgetKind.focusTask:
        return 'GTaskFocusWidgetProvider';
      case WidgetKind.todayDue:
        return 'GTaskTodayWidgetProvider';
      case WidgetKind.progressSummary:
        return 'GTaskProgressWidgetProvider';
      case WidgetKind.quickCapture:
        return 'GTaskQuickAddWidgetProvider';
      case WidgetKind.calendar:
        return 'GTaskCalendarWidgetProvider';
    }
  }

  String get title {
    switch (this) {
      case WidgetKind.taskList:
        return 'Task List';
      case WidgetKind.focusTask:
        return 'Focus Pin';
      case WidgetKind.todayDue:
        return 'Today & Due';
      case WidgetKind.progressSummary:
        return 'Progress';
      case WidgetKind.quickCapture:
        return 'Quick Capture';
      case WidgetKind.calendar:
        return 'Calendar';
    }
  }

  String get sizeLabel {
    switch (this) {
      case WidgetKind.taskList:
        return '4×3';
      case WidgetKind.focusTask:
        return '4×1';
      case WidgetKind.todayDue:
        return '4×2';
      case WidgetKind.progressSummary:
        return '4×1';
      case WidgetKind.quickCapture:
        return '4×1';
      case WidgetKind.calendar:
        return '4×3';
    }
  }

  String get description {
    switch (this) {
      case WidgetKind.taskList:
        return 'Scrollable list with interactive checkboxes and quick add.';
      case WidgetKind.focusTask:
        return 'Tap card to complete and auto-advance to the next task in queue.';
      case WidgetKind.todayDue:
        return 'Only overdue and due-today tasks, sorted by urgency.';
      case WidgetKind.progressSummary:
        return 'Completion bar with pending, overdue, and done counts.';
      case WidgetKind.quickCapture:
        return 'Single-row bar to capture normal or high-priority tasks fast.';
      case WidgetKind.calendar:
        return 'Frosted glass calendar with interactive Weekly arc and Monthly grid toggle.';
    }
  }
}

class WidgetConfig {
  const WidgetConfig({
    this.themePreference = WidgetThemePreference.dark,
    this.backgroundOpacity = 0.88,
    this.backgroundColorHex,
    this.accentColorHex = '#4F8CFF',
    this.compactMode = false,
    this.showCompleted = false,
    this.showDueDate = true,
    this.showPriority = true,
    this.selectedTaskListId,
    this.focusTaskListId,
    this.focusTaskId,
    this.maxTasks = 15,
    this.syncIntervalMinutes = 30,
  });

  final WidgetThemePreference themePreference;
  final double backgroundOpacity;
  final String? backgroundColorHex;
  final String accentColorHex;
  final bool compactMode;
  final bool showCompleted;
  final bool showDueDate;
  final bool showPriority;
  final String? selectedTaskListId;
  final String? focusTaskListId;
  final String? focusTaskId;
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

  static const List<({String name, String hex})> backgroundPresets = [
    (name: 'Obsidian', hex: '#0D0E11'),
    (name: 'Slate', hex: '#16181D'),
    (name: 'Midnight', hex: '#0F172A'),
    (name: 'Charcoal', hex: '#1C1917'),
    (name: 'Forest', hex: '#0E1F1A'),
    (name: 'Burgundy', hex: '#231116'),
    (name: 'Paper', hex: '#F5F5F0'),
    (name: 'White', hex: '#FFFFFF'),
    (name: 'Sand', hex: '#ECE7DC'),
    (name: 'Mist', hex: '#E6ECF5'),
  ];

  static Color? tryParseHexColor(String? hex) {
    if (hex == null) return null;
    final clean = hex.trim().replaceFirst('#', '');
    if (clean.length != 6) return null;
    final value = int.tryParse(clean, radix: 16);
    if (value == null) return null;
    return Color(0xFF000000 | value);
  }

  Color? get customBackgroundColor => tryParseHexColor(backgroundColorHex);

  Color get accentColor {
    return tryParseHexColor(accentColorHex) ?? const Color(0xFF4F8CFF);
  }

  /// Resolves the effective dark/light text palette for a widget surface.
  /// When a custom background color is chosen, contrast follows its luminance.
  bool resolveIsDark(bool systemIsDark) {
    final custom = customBackgroundColor;
    if (custom != null) {
      return custom.computeLuminance() < 0.45;
    }
    return switch (themePreference) {
      WidgetThemePreference.dark => true,
      WidgetThemePreference.light => false,
      WidgetThemePreference.system => systemIsDark,
    };
  }

  WidgetConfig copyWith({
    WidgetThemePreference? themePreference,
    double? backgroundOpacity,
    String? backgroundColorHex,
    bool clearBackgroundColor = false,
    String? accentColorHex,
    bool? compactMode,
    bool? showCompleted,
    bool? showDueDate,
    bool? showPriority,
    String? selectedTaskListId,
    bool clearSelectedTaskList = false,
    String? focusTaskListId,
    bool clearFocusTaskList = false,
    String? focusTaskId,
    bool clearFocusTaskId = false,
    int? maxTasks,
    int? syncIntervalMinutes,
  }) {
    return WidgetConfig(
      themePreference: themePreference ?? this.themePreference,
      backgroundOpacity: backgroundOpacity ?? this.backgroundOpacity,
      backgroundColorHex: clearBackgroundColor
          ? null
          : (backgroundColorHex ?? this.backgroundColorHex),
      accentColorHex: accentColorHex ?? this.accentColorHex,
      compactMode: compactMode ?? this.compactMode,
      showCompleted: showCompleted ?? this.showCompleted,
      showDueDate: showDueDate ?? this.showDueDate,
      showPriority: showPriority ?? this.showPriority,
      selectedTaskListId: clearSelectedTaskList
          ? null
          : (selectedTaskListId ?? this.selectedTaskListId),
      focusTaskListId: clearFocusTaskList
          ? null
          : (focusTaskListId ?? this.focusTaskListId),
      focusTaskId: clearFocusTaskId
          ? null
          : (focusTaskId ?? this.focusTaskId),
      maxTasks: maxTasks ?? this.maxTasks,
      syncIntervalMinutes: syncIntervalMinutes ?? this.syncIntervalMinutes,
    );
  }

  Map<String, dynamic> toJson() => {
        'themePreference': themePreference.name,
        'backgroundOpacity': backgroundOpacity.clamp(0.0, 1.0),
        'backgroundColorHex': backgroundColorHex,
        'accentColorHex': accentColorHex,
        'compactMode': compactMode,
        'showCompleted': showCompleted,
        'showDueDate': showDueDate,
        'showPriority': showPriority,
        'selectedTaskListId': selectedTaskListId,
        'focusTaskListId': focusTaskListId,
        'focusTaskId': focusTaskId,
        'maxTasks': maxTasks,
        'syncIntervalMinutes': syncIntervalMinutes,
      };

  factory WidgetConfig.fromJson(Map<String, dynamic> json) {
    final themeStr = json['themePreference'] as String? ?? 'dark';
    final theme = WidgetThemePreference.values.firstWhere(
      (value) => value.name == themeStr,
      orElse: () => WidgetThemePreference.dark,
    );
    final rawBgHex = json['backgroundColorHex'] as String?;
    return WidgetConfig(
      themePreference: theme,
      backgroundOpacity:
          ((json['backgroundOpacity'] as num?)?.toDouble() ?? 0.88)
              .clamp(0.0, 1.0),
      backgroundColorHex:
          (rawBgHex != null && rawBgHex.trim().isNotEmpty) ? rawBgHex.trim() : null,
      accentColorHex: json['accentColorHex'] as String? ?? '#4F8CFF',
      compactMode: json['compactMode'] as bool? ?? false,
      showCompleted: json['showCompleted'] as bool? ?? false,
      showDueDate: json['showDueDate'] as bool? ?? true,
      showPriority: json['showPriority'] as bool? ?? true,
      selectedTaskListId: json['selectedTaskListId'] as String?,
      focusTaskListId: json['focusTaskListId'] as String?,
      focusTaskId: json['focusTaskId'] as String?,
      maxTasks: (json['maxTasks'] as num?)?.toInt() ?? 15,
      syncIntervalMinutes: (json['syncIntervalMinutes'] as num?)?.toInt() ?? 30,
    );
  }
}
