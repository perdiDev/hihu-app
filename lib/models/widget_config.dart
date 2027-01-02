import 'package:material_ui/material_ui.dart';

enum WidgetCategory {
  productivity,
  clockAndMusic,
  summary,
}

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
  quietFocus,
  todayDue,
  progressSummary,
  quickCapture,
  calendar,
  notes,
  timeDate,
  timeNow,
  timeDateSquare,
  timeNowSquare,
  music,
  musicSquare,
  habits,
  habitStreak,
  focusTimer,
  dailyBrief,
  quickActions;

  String get androidProviderName {
    switch (this) {
      case WidgetKind.taskList:
        return 'GTaskWidgetProvider';
      case WidgetKind.focusTask:
        return 'GTaskFocusWidgetProvider';
      case WidgetKind.quietFocus:
        return 'GTaskQuietFocusWidgetProvider';
      case WidgetKind.todayDue:
        return 'GTaskTodayWidgetProvider';
      case WidgetKind.progressSummary:
        return 'GTaskProgressWidgetProvider';
      case WidgetKind.quickCapture:
        return 'GTaskQuickAddWidgetProvider';
      case WidgetKind.calendar:
        return 'GTaskCalendarWidgetProvider';
      case WidgetKind.notes:
        return 'GTaskNotesWidgetProvider';
      case WidgetKind.timeDate:
        return 'GTaskTimeDateWidgetProvider';
      case WidgetKind.timeNow:
        return 'GTaskTimeWidgetProvider';
      case WidgetKind.timeDateSquare:
        return 'GTaskTimeDateSquareWidgetProvider';
      case WidgetKind.timeNowSquare:
        return 'GTaskTimeSquareWidgetProvider';
      case WidgetKind.music:
        return 'GTaskMusicWidgetProvider';
      case WidgetKind.musicSquare:
        return 'GTaskMusicSquareWidgetProvider';
      case WidgetKind.habits:
        return 'GTaskHabitsWidgetProvider';
      case WidgetKind.habitStreak:
        return 'GTaskHabitStreakWidgetProvider';
      case WidgetKind.focusTimer:
        return 'GTaskFocusTimerWidgetProvider';
      case WidgetKind.dailyBrief:
        return 'GTaskDailyBriefWidgetProvider';
      case WidgetKind.quickActions:
        return 'GTaskQuickActionsWidgetProvider';
    }
  }

  String get title {
    switch (this) {
      case WidgetKind.taskList:
        return 'Task List';
      case WidgetKind.focusTask:
        return 'Focus Pin';
      case WidgetKind.quietFocus:
        return 'Quiet Focus';
      case WidgetKind.todayDue:
        return 'Today & Due';
      case WidgetKind.progressSummary:
        return 'Progress';
      case WidgetKind.quickCapture:
        return 'Quick Capture';
      case WidgetKind.calendar:
        return 'Calendar';
      case WidgetKind.notes:
        return 'Notes';
      case WidgetKind.timeDate:
        return 'Time & Date';
      case WidgetKind.timeNow:
        return 'Time Now';
      case WidgetKind.timeDateSquare:
        return 'Time & Date';
      case WidgetKind.timeNowSquare:
        return 'Time Now';
      case WidgetKind.music:
        return 'Music';
      case WidgetKind.musicSquare:
        return 'Music';
      case WidgetKind.habits:
        return 'Habits';
      case WidgetKind.habitStreak:
        return 'Habit Streak';
      case WidgetKind.focusTimer:
        return 'Focus Timer';
      case WidgetKind.dailyBrief:
        return 'Daily Brief';
      case WidgetKind.quickActions:
        return 'Quick Actions';
    }
  }

  String get sizeLabel {
    switch (this) {
      case WidgetKind.taskList:
        return '4×3';
      case WidgetKind.focusTask:
        return '4×1';
      case WidgetKind.quietFocus:
        return '4×2';
      case WidgetKind.todayDue:
        return '4×2';
      case WidgetKind.progressSummary:
        return '4×1';
      case WidgetKind.quickCapture:
        return '4×1';
      case WidgetKind.calendar:
        return '4×3';
      case WidgetKind.notes:
        return '4×2';
      case WidgetKind.timeDate:
        return '4×2';
      case WidgetKind.timeNow:
        return '4×1';
      case WidgetKind.timeDateSquare:
        return '2×2';
      case WidgetKind.timeNowSquare:
        return '2×2';
      case WidgetKind.music:
        return '4×2';
      case WidgetKind.musicSquare:
        return '2×2';
      case WidgetKind.habits:
        return '4×2';
      case WidgetKind.habitStreak:
        return '2×2';
      case WidgetKind.focusTimer:
        return '4×2';
      case WidgetKind.dailyBrief:
        return '4×2';
      case WidgetKind.quickActions:
        return '4×1';
    }
  }

  String get description {
    switch (this) {
      case WidgetKind.taskList:
        return 'Scrollable list with interactive checkboxes and quick add.';
      case WidgetKind.focusTask:
        return 'Tap card to complete and auto-advance to the next task in queue.';
      case WidgetKind.quietFocus:
        return 'Calm minimalist card showing your next task and accented countdown.';
      case WidgetKind.todayDue:
        return 'Only overdue and due-today tasks, sorted by urgency.';
      case WidgetKind.progressSummary:
        return 'Completion bar with pending, overdue, and done counts.';
      case WidgetKind.quickCapture:
        return 'Single-row bar to capture normal or high-priority tasks fast.';
      case WidgetKind.calendar:
        return 'Frosted glass calendar with interactive Weekly arc and Monthly grid toggle.';
      case WidgetKind.notes:
        return 'Pinned and recent notes with quick capture straight to your editor.';
      case WidgetKind.timeDate:
        return 'Modern wide clock with animated pulse indicator and full date.';
      case WidgetKind.timeNow:
        return 'Sleek minimal time display with gentle animated separator.';
      case WidgetKind.timeDateSquare:
        return 'Compact 2×2 editorial clock paired with day and date.';
      case WidgetKind.timeNowSquare:
        return 'Bold stacked 2×2 hour/minute clock with subtle live dot.';
      case WidgetKind.music:
        return 'Now playing glass card with animated equalizer and playback controls.';
      case WidgetKind.musicSquare:
        return 'Compact 2×2 music tile with album art, equalizer, and play controls.';
      case WidgetKind.habits:
        return 'Daily habits checklist with tap-to-complete and streak badges.';
      case WidgetKind.habitStreak:
        return 'Compact 2×2 habit progress, active streak, and 7-day consistency dots.';
      case WidgetKind.focusTimer:
        return 'Pomodoro countdown timer with today\'s focus stats and quick start.';
      case WidgetKind.dailyBrief:
        return 'All-in-one daily overview of tasks, habits, and focus minutes.';
      case WidgetKind.quickActions:
        return 'Fast 4-in-1 bar to add tasks, habits, notes, or start focus.';
    }
  }

  WidgetCategory get category {
    switch (this) {
      case WidgetKind.taskList:
      case WidgetKind.focusTask:
      case WidgetKind.quietFocus:
      case WidgetKind.todayDue:
      case WidgetKind.quickCapture:
      case WidgetKind.notes:
      case WidgetKind.habits:
      case WidgetKind.focusTimer:
        return WidgetCategory.productivity;
      case WidgetKind.timeDate:
      case WidgetKind.timeNow:
      case WidgetKind.timeDateSquare:
      case WidgetKind.timeNowSquare:
      case WidgetKind.music:
      case WidgetKind.musicSquare:
        return WidgetCategory.clockAndMusic;
      case WidgetKind.progressSummary:
      case WidgetKind.calendar:
      case WidgetKind.habitStreak:
      case WidgetKind.dailyBrief:
      case WidgetKind.quickActions:
        return WidgetCategory.summary;
    }
  }
}

enum QuietCountdownTrigger {
  always,
  within15m,
  within30m,
  within1h,
  within3h,
  within6h,
  sameDay,
  never,
  custom;

  String get label {
    switch (this) {
      case QuietCountdownTrigger.always:
        return 'Always countdown';
      case QuietCountdownTrigger.within15m:
        return 'Within 15 min';
      case QuietCountdownTrigger.within30m:
        return 'Within 30 min';
      case QuietCountdownTrigger.within1h:
        return 'Within 1 hour';
      case QuietCountdownTrigger.within3h:
        return 'Within 3 hours';
      case QuietCountdownTrigger.within6h:
        return 'Within 6 hours';
      case QuietCountdownTrigger.sameDay:
        return 'Same day';
      case QuietCountdownTrigger.never:
        return 'Never (time only)';
      case QuietCountdownTrigger.custom:
        return 'Custom';
    }
  }

  int? get fixedMinutes {
    switch (this) {
      case QuietCountdownTrigger.within15m:
        return 15;
      case QuietCountdownTrigger.within30m:
        return 30;
      case QuietCountdownTrigger.within1h:
        return 60;
      case QuietCountdownTrigger.within3h:
        return 180;
      case QuietCountdownTrigger.within6h:
        return 360;
      default:
        return null;
    }
  }
}

enum QuietCountdownFormat {
  calmText,
  liveTimer;

  String get label {
    switch (this) {
      case QuietCountdownFormat.calmText:
        return 'Calm Text';
      case QuietCountdownFormat.liveTimer:
        return 'Live Timer';
    }
  }
}

enum QuietTextAlignment {
  left,
  center;

  String get label {
    switch (this) {
      case QuietTextAlignment.left:
        return 'Left';
      case QuietTextAlignment.center:
        return 'Center';
    }
  }
}

enum QuietTypography {
  sans,
  serif;

  String get label {
    switch (this) {
      case QuietTypography.sans:
        return 'Sans-serif';
      case QuietTypography.serif:
        return 'Editorial Serif';
    }
  }
}

enum TimeNowFont {
  sans,
  serif,
  mono,
  condensed,
  light,
  thin,
  medium,
  black,
  italic,
  serifLight,
  serifItalic,
  serifMono,
  condensedLight,
  casual,
  cursive;

  String get label {
    switch (this) {
      case TimeNowFont.sans:
        return 'Sans';
      case TimeNowFont.serif:
        return 'Serif';
      case TimeNowFont.mono:
        return 'Mono';
      case TimeNowFont.condensed:
        return 'Condensed';
      case TimeNowFont.light:
        return 'Light';
      case TimeNowFont.thin:
        return 'Thin';
      case TimeNowFont.medium:
        return 'Medium';
      case TimeNowFont.black:
        return 'Black';
      case TimeNowFont.italic:
        return 'Italic';
      case TimeNowFont.serifLight:
        return 'Serif Light';
      case TimeNowFont.serifItalic:
        return 'Serif Italic';
      case TimeNowFont.serifMono:
        return 'Slab Mono';
      case TimeNowFont.condensedLight:
        return 'Narrow Light';
      case TimeNowFont.casual:
        return 'Casual';
      case TimeNowFont.cursive:
        return 'Script';
    }
  }

  String? get flutterFontFamily {
    switch (this) {
      case TimeNowFont.sans:
      case TimeNowFont.italic:
        return null;
      case TimeNowFont.serif:
      case TimeNowFont.serifLight:
      case TimeNowFont.serifItalic:
        return 'serif';
      case TimeNowFont.mono:
        return 'monospace';
      case TimeNowFont.condensed:
        return 'sans-serif-condensed';
      case TimeNowFont.light:
        return 'sans-serif-light';
      case TimeNowFont.thin:
        return 'sans-serif-thin';
      case TimeNowFont.medium:
        return 'sans-serif-medium';
      case TimeNowFont.black:
        return 'sans-serif-black';
      case TimeNowFont.serifMono:
        return 'serif-monospace';
      case TimeNowFont.condensedLight:
        return 'sans-serif-condensed-light';
      case TimeNowFont.casual:
        return 'casual';
      case TimeNowFont.cursive:
        return 'cursive';
    }
  }

  FontWeight get flutterFontWeight {
    switch (this) {
      case TimeNowFont.thin:
        return FontWeight.w100;
      case TimeNowFont.light:
      case TimeNowFont.condensedLight:
        return FontWeight.w300;
      case TimeNowFont.serifLight:
      case TimeNowFont.serifMono:
        return FontWeight.w400;
      case TimeNowFont.medium:
        return FontWeight.w500;
      case TimeNowFont.black:
        return FontWeight.w900;
      case TimeNowFont.sans:
      case TimeNowFont.serif:
      case TimeNowFont.mono:
      case TimeNowFont.condensed:
      case TimeNowFont.italic:
      case TimeNowFont.serifItalic:
      case TimeNowFont.casual:
      case TimeNowFont.cursive:
        return FontWeight.w700;
    }
  }

  FontStyle get flutterFontStyle {
    switch (this) {
      case TimeNowFont.italic:
      case TimeNowFont.serifItalic:
        return FontStyle.italic;
      default:
        return FontStyle.normal;
    }
  }

  double get clockLetterSpacingFactor {
    switch (this) {
      case TimeNowFont.mono:
      case TimeNowFont.serifMono:
        return 0.4;
      case TimeNowFont.cursive:
        return 0.2;
      default:
        return 1.0;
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
    this.quietFocusCategoryId,
    this.quietCountdownTrigger = QuietCountdownTrigger.within1h,
    this.quietCustomTriggerMinutes = 45,
    this.quietCountdownFormat = QuietCountdownFormat.calmText,
    this.quietAlignment = QuietTextAlignment.left,
    this.quietTypography = QuietTypography.sans,
    this.quietShowCategoryLabel = true,
    this.timeNowFont = TimeNowFont.sans,
    this.maxTasks = 15,
    this.syncIntervalMinutes = 30,
    this.showMascot,
    this.mascotWalkEnabled = false,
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
  final String? quietFocusCategoryId;
  final QuietCountdownTrigger quietCountdownTrigger;
  final int quietCustomTriggerMinutes;
  final QuietCountdownFormat quietCountdownFormat;
  final QuietTextAlignment quietAlignment;
  final QuietTypography quietTypography;
  final bool quietShowCategoryLabel;
  final TimeNowFont timeNowFont;
  final int maxTasks;
  final int syncIntervalMinutes;

  /// Independent per-widget mascot visibility for home-screen / phone widgets.
  /// When `null`, follows the theme default (`true` for character themes such
  /// as Neko/Dino/Mochi/Bloom/Petal, `false` for non-character themes).
  final bool? showMascot;

  /// When `true`, allows Misa to walk on this individual phone widget.
  final bool mascotWalkEnabled;

  /// Resolves whether a mascot should appear on this phone widget for [preset].
  bool resolveShowMascot(bool themeHasCharacterMascot) =>
      showMascot ?? themeHasCharacterMascot;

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
    String? quietFocusCategoryId,
    bool clearQuietFocusCategory = false,
    QuietCountdownTrigger? quietCountdownTrigger,
    int? quietCustomTriggerMinutes,
    QuietCountdownFormat? quietCountdownFormat,
    QuietTextAlignment? quietAlignment,
    QuietTypography? quietTypography,
    bool? quietShowCategoryLabel,
    TimeNowFont? timeNowFont,
    int? maxTasks,
    int? syncIntervalMinutes,
    bool? showMascot,
    bool clearShowMascot = false,
    bool? mascotWalkEnabled,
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
      quietFocusCategoryId: clearQuietFocusCategory
          ? null
          : (quietFocusCategoryId ?? this.quietFocusCategoryId),
      quietCountdownTrigger:
          quietCountdownTrigger ?? this.quietCountdownTrigger,
      quietCustomTriggerMinutes:
          (quietCustomTriggerMinutes ?? this.quietCustomTriggerMinutes)
              .clamp(1, 10080),
      quietCountdownFormat: quietCountdownFormat ?? this.quietCountdownFormat,
      quietAlignment: quietAlignment ?? this.quietAlignment,
      quietTypography: quietTypography ?? this.quietTypography,
      quietShowCategoryLabel:
          quietShowCategoryLabel ?? this.quietShowCategoryLabel,
      timeNowFont: timeNowFont ?? this.timeNowFont,
      maxTasks: maxTasks ?? this.maxTasks,
      syncIntervalMinutes: syncIntervalMinutes ?? this.syncIntervalMinutes,
      showMascot: clearShowMascot ? null : (showMascot ?? this.showMascot),
      mascotWalkEnabled: mascotWalkEnabled ?? this.mascotWalkEnabled,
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
        'quietFocusCategoryId': quietFocusCategoryId,
        'quietCountdownTrigger': quietCountdownTrigger.name,
        'quietCustomTriggerMinutes': quietCustomTriggerMinutes,
        'quietCountdownFormat': quietCountdownFormat.name,
        'quietAlignment': quietAlignment.name,
        'quietTypography': quietTypography.name,
        'quietShowCategoryLabel': quietShowCategoryLabel,
        'timeNowFont': timeNowFont.name,
        'maxTasks': maxTasks,
        'syncIntervalMinutes': syncIntervalMinutes,
        'showMascot': showMascot,
        'mascotWalkEnabled': mascotWalkEnabled,
      };

  factory WidgetConfig.fromJson(Map<String, dynamic> json) {
    final themeStr = json['themePreference'] as String? ?? 'dark';
    final theme = WidgetThemePreference.values.firstWhere(
      (value) => value.name == themeStr,
      orElse: () => WidgetThemePreference.dark,
    );
    final rawBgHex = json['backgroundColorHex'] as String?;
    final rawQuietCategory = json['quietFocusCategoryId'] as String?;
    final triggerStr = json['quietCountdownTrigger'] as String? ?? 'within1h';
    final trigger = QuietCountdownTrigger.values.firstWhere(
      (value) => value.name == triggerStr,
      orElse: () => QuietCountdownTrigger.within1h,
    );
    final formatStr = json['quietCountdownFormat'] as String? ?? 'calmText';
    final format = QuietCountdownFormat.values.firstWhere(
      (value) => value.name == formatStr,
      orElse: () => QuietCountdownFormat.calmText,
    );
    final alignStr = json['quietAlignment'] as String? ?? 'left';
    final alignment = QuietTextAlignment.values.firstWhere(
      (value) => value.name == alignStr,
      orElse: () => QuietTextAlignment.left,
    );
    final typoStr = json['quietTypography'] as String? ?? 'sans';
    final typography = QuietTypography.values.firstWhere(
      (value) => value.name == typoStr,
      orElse: () => QuietTypography.sans,
    );
    final timeNowFontStr = json['timeNowFont'] as String? ?? 'sans';
    final timeNowFont = TimeNowFont.values.firstWhere(
      (value) => value.name == timeNowFontStr,
      orElse: () => TimeNowFont.sans,
    );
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
      quietFocusCategoryId: (rawQuietCategory != null && rawQuietCategory.trim().isNotEmpty)
          ? rawQuietCategory.trim()
          : null,
      quietCountdownTrigger: trigger,
      quietCustomTriggerMinutes:
          ((json['quietCustomTriggerMinutes'] as num?)?.toInt() ?? 45)
              .clamp(1, 10080),
      quietCountdownFormat: format,
      quietAlignment: alignment,
      quietTypography: typography,
      quietShowCategoryLabel: json['quietShowCategoryLabel'] as bool? ?? true,
      timeNowFont: timeNowFont,
      maxTasks: (json['maxTasks'] as num?)?.toInt() ?? 15,
      syncIntervalMinutes: (json['syncIntervalMinutes'] as num?)?.toInt() ?? 30,
      showMascot: json['showMascot'] as bool?,
      mascotWalkEnabled: json['mascotWalkEnabled'] as bool? ?? false,
    );
  }
}
