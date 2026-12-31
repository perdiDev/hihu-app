import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../models/habit_model.dart';
import '../providers/habits_controller.dart';
import '../providers/tasks_controller.dart';
import '../theme/app_theme.dart';
import '../utils/date_format_cache.dart';
import '../widgets/app_date_picker.dart';
import '../widgets/app_feedback.dart';
import '../widgets/coach_insight_card.dart';
import '../widgets/freeform_gradient_backdrop.dart';
import '../widgets/habit_editor_sheet.dart';
import '../widgets/habit_milestone_dialog.dart';
import '../widgets/misa_mascot.dart';
import 'focus_screen.dart';
import 'habit_detail_screen.dart';

enum _HabitCompletionFilter { all, done, remaining }

enum _HabitSortMode {
  timeOfDay,
  manual,
  nameAsc,
  streakDesc,
  remainingFirst,
}

class HabitsScreen extends StatefulWidget {
  const HabitsScreen({super.key});

  @override
  State<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends State<HabitsScreen> {
  bool _showArchived = false;
  bool _isReordering = false;
  bool _showRestDayHabits = false;
  HabitTimeOfDay? _filterTimeOfDay;
  HabitType? _filterType;
  String? _filterCategory;
  _HabitCompletionFilter _filterStatus = _HabitCompletionFilter.all;
  _HabitSortMode _sortMode = _HabitSortMode.timeOfDay;
  final Set<String> _dismissedCoachKeys = {};
  late DateTime _selectedDate;

  bool get _hasActiveFilters =>
      _filterTimeOfDay != null ||
      _filterType != null ||
      _filterCategory != null ||
      _filterStatus != _HabitCompletionFilter.all ||
      _sortMode != _HabitSortMode.timeOfDay;

  Future<void> _pickJumpDate() async {
    final now = DateTime.now();
    final picked = await showAppDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(now.year - 5, 1, 1),
      lastDate: DateTime(now.year + 5, 12, 31),
    );
    if (picked == null || !mounted) return;
    HapticFeedback.selectionClick();
    setState(() {
      _selectedDate = DateTime(picked.year, picked.month, picked.day);
    });
  }

  List<HabitModel> _applyFiltersAndSort(
    HabitsController controller,
    List<HabitModel> source,
  ) {
    final filtered = source.where((habit) {
      if (_filterTimeOfDay != null && habit.timeOfDay != _filterTimeOfDay) {
        return false;
      }
      if (_filterType != null && habit.habitType != _filterType) {
        return false;
      }
      if (_filterCategory != null && habit.category != _filterCategory) {
        return false;
      }
      if (_filterStatus != _HabitCompletionFilter.all) {
        final done = controller.isCompletedOn(habit.id, _selectedDate);
        if (_filterStatus == _HabitCompletionFilter.done && !done) return false;
        if (_filterStatus == _HabitCompletionFilter.remaining && done) {
          return false;
        }
      }
      return true;
    }).toList();

    switch (_sortMode) {
      case _HabitSortMode.timeOfDay:
      case _HabitSortMode.manual:
        return filtered;
      case _HabitSortMode.nameAsc:
        filtered.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
        return filtered;
      case _HabitSortMode.streakDesc:
        filtered.sort((a, b) {
          final sa =
              controller.currentStreak(a.id, referenceDate: _selectedDate);
          final sb =
              controller.currentStreak(b.id, referenceDate: _selectedDate);
          final cmp = sb.compareTo(sa);
          if (cmp != 0) return cmp;
          return a.title.toLowerCase().compareTo(b.title.toLowerCase());
        });
        return filtered;
      case _HabitSortMode.remainingFirst:
        filtered.sort((a, b) {
          final da = controller.isCompletedOn(a.id, _selectedDate) ? 1 : 0;
          final db = controller.isCompletedOn(b.id, _selectedDate) ? 1 : 0;
          final cmp = da.compareTo(db);
          if (cmp != 0) return cmp;
          return a.title.toLowerCase().compareTo(b.title.toLowerCase());
        });
        return filtered;
    }
  }

  String _sortModeLabel(_HabitSortMode mode, bool isId) {
    switch (mode) {
      case _HabitSortMode.timeOfDay:
        return isId ? 'Waktu' : 'Time of day';
      case _HabitSortMode.manual:
        return isId ? 'Manual' : 'Manual';
      case _HabitSortMode.nameAsc:
        return isId ? 'Nama A–Z' : 'Name A–Z';
      case _HabitSortMode.streakDesc:
        return isId ? 'Streak tertinggi' : 'Top streak';
      case _HabitSortMode.remainingFirst:
        return isId ? 'Belum selesai' : 'Remaining first';
    }
  }

  IconData _sortModeIcon(_HabitSortMode mode) {
    switch (mode) {
      case _HabitSortMode.timeOfDay:
        return LucideIcons.clock;
      case _HabitSortMode.manual:
        return LucideIcons.gripVertical;
      case _HabitSortMode.nameAsc:
        return LucideIcons.arrowDownAZ;
      case _HabitSortMode.streakDesc:
        return LucideIcons.flame;
      case _HabitSortMode.remainingFirst:
        return LucideIcons.circleDashed;
    }
  }

  Future<void> _openFilterSheet(HabitsController habits) async {
    final l10n = AppLocalizations.of(context);
    final isId =
        Localizations.localeOf(context).languageCode.toLowerCase() == 'id';
    final categories = habits.categories;
    final canReorder = !_showArchived && habits.activeHabits.length > 1;

    var tempTime = _filterTimeOfDay;
    var tempType = _filterType;
    var tempCategory =
        (_filterCategory != null && categories.contains(_filterCategory))
            ? _filterCategory
            : null;
    var tempStatus = _filterStatus;
    var tempSort = _sortMode;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        final palette = sheetContext.palette;
        final accent = theme.colorScheme.primary;

        Widget sectionLabel(String text, {IconData? icon}) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 14, color: palette.textMuted),
                  const SizedBox(width: 6),
                ],
                Text(
                  text.toUpperCase(),
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                    color: palette.textSecondary,
                  ),
                ),
              ],
            ),
          );
        }

        Widget pill({
          required String label,
          required bool selected,
          required VoidCallback onTap,
          IconData? icon,
        }) {
          return Material(
            color: selected
                ? accent.withValues(alpha: 0.14)
                : palette.surfaceSubtle,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                HapticFeedback.selectionClick();
                onTap();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: selected
                        ? accent.withValues(alpha: 0.55)
                        : palette.hairline,
                    width: selected ? 1.2 : 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(
                        icon,
                        size: 14,
                        color: selected ? accent : palette.textSecondary,
                      ),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      label,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected ? accent : palette.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return StatefulBuilder(
          builder: (context, setSheetState) {
            final hasChanges = tempTime != null ||
                tempType != null ||
                tempCategory != null ||
                tempStatus != _HabitCompletionFilter.all ||
                tempSort != _HabitSortMode.timeOfDay;

            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  10,
                  20,
                  MediaQuery.viewInsetsOf(context).bottom + 20,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 36,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                            color: palette.hairline,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Text(
                            isId ? 'Filter & Urutan' : 'Filter & Sort',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: hasChanges
                                ? () {
                                    HapticFeedback.selectionClick();
                                    setSheetState(() {
                                      tempTime = null;
                                      tempType = null;
                                      tempCategory = null;
                                      tempStatus = _HabitCompletionFilter.all;
                                      tempSort = _HabitSortMode.timeOfDay;
                                    });
                                  }
                                : null,
                            child: Text(isId ? 'Reset' : 'Reset'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Sort section
                      sectionLabel(
                        isId ? 'Urutkan berdasarkan' : 'Sort by',
                        icon: LucideIcons.arrowUpDown,
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final mode in _HabitSortMode.values)
                            pill(
                              label: _sortModeLabel(mode, isId),
                              icon: _sortModeIcon(mode),
                              selected: tempSort == mode,
                              onTap: () => setSheetState(() => tempSort = mode),
                            ),
                        ],
                      ),
                      if (canReorder) ...[
                        const SizedBox(height: 10),
                        Material(
                          color: palette.surfaceSubtle,
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              Navigator.of(sheetContext).pop();
                              setState(() {
                                _sortMode = _HabitSortMode.manual;
                                _isReordering = true;
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: palette.hairline),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    LucideIcons.gripVertical,
                                    size: 16,
                                    color: palette.textSecondary,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      isId
                                          ? 'Atur urutan manual (drag & drop)'
                                          : 'Arrange manual order (drag & drop)',
                                      style:
                                          theme.textTheme.labelMedium?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: palette.textPrimary,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    LucideIcons.chevronRight,
                                    size: 16,
                                    color: palette.textMuted,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),

                      // Status section
                      sectionLabel(
                        isId ? 'Status' : 'Status',
                        icon: LucideIcons.circleCheck,
                      ),
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: palette.surfaceSubtle,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: palette.hairline),
                        ),
                        child: Row(
                          children: [
                            for (final entry in [
                              (
                                _HabitCompletionFilter.all,
                                isId ? 'Semua' : 'All'
                              ),
                              (
                                _HabitCompletionFilter.done,
                                isId ? 'Selesai' : 'Done'
                              ),
                              (
                                _HabitCompletionFilter.remaining,
                                isId ? 'Tersisa' : 'Remaining'
                              ),
                            ])
                              Expanded(
                                child: GestureDetector(
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setSheetState(
                                      () => tempStatus = entry.$1,
                                    );
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 160),
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 8),
                                    decoration: BoxDecoration(
                                      color: tempStatus == entry.$1
                                          ? palette.surface
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(9),
                                      border: tempStatus == entry.$1
                                          ? Border.all(color: palette.hairline)
                                          : null,
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      entry.$2,
                                      style:
                                          theme.textTheme.labelMedium?.copyWith(
                                        fontWeight: tempStatus == entry.$1
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: tempStatus == entry.$1
                                            ? accent
                                            : palette.textSecondary,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Time of day section
                      sectionLabel(
                        isId ? 'Waktu' : 'Time of day',
                        icon: LucideIcons.sun,
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          pill(
                            label: isId ? 'Semua' : 'All',
                            selected: tempTime == null,
                            onTap: () => setSheetState(() => tempTime = null),
                          ),
                          for (final slot in HabitTimeOfDay.values)
                            pill(
                              label: _timeOfDayLabel(l10n, slot),
                              icon: slot.icon,
                              selected: tempTime == slot,
                              onTap: () => setSheetState(() {
                                tempTime = tempTime == slot ? null : slot;
                              }),
                            ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Habit type section
                      sectionLabel(
                        isId ? 'Tipe habit' : 'Habit type',
                        icon: LucideIcons.sparkles,
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          pill(
                            label: isId ? 'Semua' : 'All',
                            selected: tempType == null,
                            onTap: () => setSheetState(() => tempType = null),
                          ),
                          pill(
                            label: isId ? 'Bangun' : 'Build',
                            icon: LucideIcons.trendingUp,
                            selected: tempType == HabitType.build,
                            onTap: () => setSheetState(() {
                              tempType = tempType == HabitType.build
                                  ? null
                                  : HabitType.build;
                            }),
                          ),
                          pill(
                            label: isId ? 'Hentikan' : 'Quit',
                            icon: LucideIcons.ban,
                            selected: tempType == HabitType.quit,
                            onTap: () => setSheetState(() {
                              tempType = tempType == HabitType.quit
                                  ? null
                                  : HabitType.quit;
                            }),
                          ),
                        ],
                      ),
                      if (categories.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        sectionLabel(
                          isId ? 'Kategori' : 'Category',
                          icon: LucideIcons.tag,
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            pill(
                              label: l10n.habitsCategoryAll,
                              selected: tempCategory == null,
                              onTap: () =>
                                  setSheetState(() => tempCategory = null),
                            ),
                            for (final cat in categories)
                              pill(
                                label: cat,
                                selected: tempCategory == cat,
                                onTap: () => setSheetState(() {
                                  tempCategory =
                                      tempCategory == cat ? null : cat;
                                }),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () {
                            setState(() {
                              _filterTimeOfDay = tempTime;
                              _filterType = tempType;
                              _filterCategory = tempCategory;
                              _filterStatus = tempStatus;
                              _sortMode = tempSort;
                            });
                            Navigator.of(sheetContext).pop();
                          },
                          child: Text(
                            isId ? 'Terapkan' : 'Apply',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final uid = context.read<TasksController>().currentUserId;
      context.read<HabitsController>().initializeIfNeeded(userId: uid);
    });
  }

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static String _timeOfDayLabel(AppLocalizations l10n, HabitTimeOfDay slot) {
    switch (slot) {
      case HabitTimeOfDay.morning:
        return l10n.habitTimeOfDayMorning;
      case HabitTimeOfDay.afternoon:
        return l10n.habitTimeOfDayAfternoon;
      case HabitTimeOfDay.evening:
        return l10n.habitTimeOfDayEvening;
      case HabitTimeOfDay.night:
        return l10n.habitTimeOfDayNight;
      case HabitTimeOfDay.anytime:
        return l10n.habitTimeOfDayAnytime;
    }
  }

  void _showUndoSnackbar({
    required String message,
    required VoidCallback onUndo,
    IconData? icon,
    Color? iconColor,
  }) {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    AppFeedback.showUndo(
      context,
      message: message,
      actionLabel: l10n.habitsUndoAction,
      onAction: onUndo,
      icon: icon,
      iconColor: iconColor,
      duration: const Duration(seconds: 4),
    );
  }

  Future<void> _handleSwipeComplete(
    HabitsController controller,
    HabitModel habit,
    DateTime date,
  ) async {
    final l10n = AppLocalizations.of(context);
    final prevCount = controller.completedCountFor(habit.id, date);
    final wasSkipped = controller.isSkippedOn(habit.id, date);
    final wasDone = controller.isCompletedOn(habit.id, date);
    HapticFeedback.lightImpact();
    await controller.toggleOrIncrementHabit(habit.id, date);
    if (!mounted) return;
    final nextCount = controller.completedCountFor(habit.id, date);
    final target = habit.safeTargetCount;
    final nowDone = nextCount >= target;
    final msg = nowDone
        ? l10n.habitsCompletedSnackbar(habit.title)
        : l10n.habitsIncrementedSnackbar(habit.title, nextCount, target);
    if (!wasDone && nowDone) {
      final milestone = controller.milestoneFor(habit.id, referenceDate: date);
      if (milestone != null && mounted) {
        await HabitMilestoneDialog.show(context, habit: habit, streak: milestone);
      }
    }
    if (!mounted) return;
    final palette = context.palette;
    _showUndoSnackbar(
      message: msg,
      icon: nowDone ? LucideIcons.circleCheck : LucideIcons.circlePlus,
      iconColor: palette.success,
      onUndo: () async {
        await controller.setHabitCount(habit.id, date, prevCount);
        if (wasSkipped && !controller.isSkippedOn(habit.id, date)) {
          await controller.toggleSkipDay(habit.id, date);
        }
      },
    );
  }

  Future<void> _handleSwipeSkip(
    HabitsController controller,
    HabitModel habit,
    DateTime date,
  ) async {
    final l10n = AppLocalizations.of(context);
    final prevCount = controller.completedCountFor(habit.id, date);
    final wasSkipped = controller.isSkippedOn(habit.id, date);
    HapticFeedback.selectionClick();
    await controller.toggleSkipDay(habit.id, date);
    if (!mounted) return;
    final msg = wasSkipped
        ? l10n.habitsUnskippedSnackbar(habit.title)
        : l10n.habitsSkippedSnackbar(habit.title);
    _showUndoSnackbar(
      message: msg,
      icon: wasSkipped ? LucideIcons.rotateCcw : LucideIcons.fastForward,
      iconColor: wasSkipped ? context.palette.accent : context.palette.warning,
      onUndo: () async {
        await controller.toggleSkipDay(habit.id, date);
        if (!wasSkipped && prevCount > 0) {
          await controller.setHabitCount(habit.id, date, prevCount);
        }
      },
    );
  }

  Future<void> _openEditor(
    HabitsController controller, {
    HabitModel? existing,
  }) async {
    final l10n = AppLocalizations.of(context);
    final result = await HabitEditorSheet.show(
      context,
      existingHabit: existing,
    );
    if (result == null || !mounted) return;

    if (existing != null) {
      if (result.deleteRequested) {
        final confirmed = await AppFeedback.confirm(
          context,
          title: l10n.habitMoveToTrashConfirmTitle,
          message: l10n.habitMoveToTrashConfirmMessage(existing.title),
          confirmLabel: l10n.commonDelete,
          isDestructive: true,
        );
        if (confirmed) {
          await controller.moveToTrash(existing.id);
          if (mounted) {
            _showUndoSnackbar(
              message: l10n.trashMovedToTrashFeedback(existing.title),
              onUndo: () => controller.restoreFromTrash(existing.id),
            );
          }
        }
        return;
      }
      if (result.archiveToggled) {
        await controller.toggleArchive(existing.id);
        return;
      }
      await controller.updateHabit(
        existing.copyWith(
          title: result.title,
          description: result.description,
          iconKey: result.iconKey,
          colorHex: result.colorHex,
          habitType: result.habitType,
          frequency: result.frequency,
          targetDays: result.targetDays,
          targetCount: result.targetCount,
          unit: result.unit,
          stepSize: result.stepSize,
          category: result.category,
          focusDurationMinutes: result.focusDurationMinutes,
          weeklyTarget: result.weeklyTarget,
          reminderTime: result.reminderTime,
          clearReminderTime: result.reminderTime == null,
          timeOfDay: result.timeOfDay,
          startDate: result.startDate,
          endMode: result.endMode,
          endDate: result.endDate,
          clearEndDate: result.endDate == null,
          endRepetitions: result.endRepetitions,
          clearEndRepetitions: result.endRepetitions == null,
        ),
      );
      return;
    }

    await controller.createHabit(
      title: result.title,
      description: result.description,
      iconKey: result.iconKey,
      colorHex: result.colorHex,
      habitType: result.habitType,
      frequency: result.frequency,
      targetDays: result.targetDays,
      targetCount: result.targetCount,
      unit: result.unit,
      stepSize: result.stepSize,
      category: result.category,
      focusDurationMinutes: result.focusDurationMinutes,
      weeklyTarget: result.weeklyTarget,
      reminderTime: result.reminderTime,
      timeOfDay: result.timeOfDay,
      startDate: result.startDate,
      endMode: result.endMode,
      endDate: result.endDate,
      endRepetitions: result.endRepetitions,
    );
  }

  Widget _buildSwipeableHabitCard({
    required HabitModel habit,
    required HabitsController controller,
    required DateTime date,
    bool isRestDay = false,
  }) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final isSkipped = controller.isSkippedOn(habit.id, date);
    final isMulti = habit.safeTargetCount > 1;

    return Dismissible(
      key: ValueKey('habit_swipe_${habit.id}_${date.toIso8601String()}'),
      direction: DismissDirection.horizontal,
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          await _handleSwipeComplete(controller, habit, date);
        } else {
          await _handleSwipeSkip(controller, habit, date);
        }
        return false;
      },
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: habit.color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(shape.cardRadius),
          border: Border.all(
            color: habit.color.withValues(alpha: 0.24),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isMulti ? LucideIcons.circlePlus : LucideIcons.check,
              color: habit.color,
              size: 18,
            ),
            const SizedBox(width: 8),
            Text(
              isMulti
                  ? l10n.habitsSwipeIncrementLabel
                  : l10n.habitsSwipeCompleteLabel,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: habit.color,
              ),
            ),
          ],
        ),
      ),
      secondaryBackground: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: palette.warning.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(shape.cardRadius),
          border: Border.all(
            color: palette.warning.withValues(alpha: 0.24),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isSkipped
                  ? l10n.habitsSwipeUnskipLabel
                  : l10n.habitsSwipeSkipLabel,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: palette.warning,
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              LucideIcons.snowflake,
              color: palette.warning,
              size: 17,
            ),
          ],
        ),
      ),
      child: _HabitCard(
        habit: habit,
        controller: controller,
        date: date,
        isArchivedView: false,
        isRestDay: isRestDay,
        onEdit: () => HabitDetailScreen.open(
          context,
          habitId: habit.id,
          initialDate: date,
        ),
      ),
    );
  }

  List<Widget> _buildScheduledSectionWidgets(
    HabitsController controller,
    List<HabitModel> scheduledHabits,
  ) {
    final l10n = AppLocalizations.of(context);
    final hasSpecificSlots =
        scheduledHabits.any((h) => h.timeOfDay != HabitTimeOfDay.anytime);

    if (_sortMode != _HabitSortMode.timeOfDay || !hasSpecificSlots) {
      return [
        for (var i = 0; i < scheduledHabits.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _buildSwipeableHabitCard(
            habit: scheduledHabits[i],
            controller: controller,
            date: _selectedDate,
          ),
        ],
      ];
    }

    final widgets = <Widget>[];
    var isFirstGroup = true;
    for (final slot in HabitTimeOfDay.values) {
      final group = scheduledHabits.where((h) => h.timeOfDay == slot).toList();
      if (group.isEmpty) continue;

      final doneInGroup =
          group.where((h) => controller.isCompletedOn(h.id, _selectedDate)).length;

      if (!isFirstGroup) {
        widgets.add(const SizedBox(height: 20));
      }
      isFirstGroup = false;

      widgets.add(
        _SlotSectionHeader(
          icon: slot.icon,
          label: _timeOfDayLabel(l10n, slot),
          done: doneInGroup,
          total: group.length,
        ),
      );
      widgets.add(const SizedBox(height: 10));

      for (var i = 0; i < group.length; i++) {
        if (i > 0) widgets.add(const SizedBox(height: 10));
        widgets.add(
          _buildSwipeableHabitCard(
            habit: group[i],
            controller: controller,
            date: _selectedDate,
          ),
        );
      }
    }
    return widgets;
  }

  Widget _buildReorderBody(HabitsController habits) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final active = habits.activeHabits;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: shape.cardDecoration(palette),
            child: Row(
              children: [
                Icon(
                  LucideIcons.gripVertical,
                  size: 16,
                  color: palette.accent,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.habitsReorderBanner,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: ReorderableListView.builder(
            padding: EdgeInsets.fromLTRB(
              16,
              4,
              16,
              MediaQuery.paddingOf(context).bottom + 96,
            ),
            buildDefaultDragHandles: false,
            itemCount: active.length,
            onReorderItem: habits.reorderActiveHabits,
            itemBuilder: (ctx, index) {
              final habit = active[index];
              final habitColor = habit.color;
              final innerRadius = math.max(8.0, shape.chipRadius - 2);
              return Padding(
                key: ValueKey('reorder_${habit.id}'),
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: shape.cardDecoration(palette),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: habitColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(innerRadius),
                        ),
                        child: Icon(habit.icon, size: 18, color: habitColor),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              habit.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: palette.textPrimary,
                              ),
                            ),
                            if (habit.timeOfDay != HabitTimeOfDay.anytime)
                              Text(
                                _timeOfDayLabel(l10n, habit.timeOfDay),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontSize: 11.5,
                                  color: palette.textMuted,
                                ),
                              ),
                          ],
                        ),
                      ),
                      ReorderableDragStartListener(
                        index: index,
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Icon(
                            LucideIcons.gripHorizontal,
                            color: palette.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final habits = context.watch<HabitsController>();

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final isTodaySelected = _isSameDay(_selectedDate, today);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final stripCenter = _selectedDate.difference(today).inDays.abs() > 3
        ? _selectedDate
        : today;
    final centeredDays = List<DateTime>.generate(
      7,
      (i) => DateTime(
        stripCenter.year,
        stripCenter.month,
        stripCenter.day + (i - 3),
      ),
    );
    final scheduledAllForDate = habits.habitsForDate(_selectedDate);
    final scheduledForDate = _applyFiltersAndSort(habits, scheduledAllForDate);
    final restDayForDate = _applyFiltersAndSort(
      habits,
      habits.unscheduledHabitsForDate(_selectedDate),
    );
    final doneForDate = habits.completedCountForDate(_selectedDate);
    final totalScheduledAll = scheduledAllForDate.length;
    final progress = totalScheduledAll == 0
        ? 0.0
        : (doneForDate / totalScheduledAll).clamp(0.0, 1.0);

    var topStreak = 0;
    for (final h in habits.activeHabits) {
      final s = habits.currentStreak(h.id, referenceDate: _selectedDate);
      if (s > topStreak) topStreak = s;
    }

    final canReorder = !_showArchived && habits.activeHabits.length > 1;
    final effectiveReordering = _isReordering && canReorder;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.habitsTitle,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
          ),
        ),
        actions: [
          if (effectiveReordering)
            TextButton(
              onPressed: () => setState(() => _isReordering = false),
              child: Text(
                l10n.habitsReorderDone,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          else ...[
            if (!_showArchived)
              IconButton(
                tooltip: 'Calendar',
                icon: const Icon(LucideIcons.calendarDays),
                onPressed: _pickJumpDate,
              ),
            if (!_showArchived)
              IconButton(
                tooltip: 'Filter',
                icon: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Icon(LucideIcons.slidersHorizontal),
                    if (_hasActiveFilters)
                      Positioned(
                        right: -2,
                        top: -2,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
                onPressed: () => _openFilterSheet(habits),
              ),
            if (habits.archivedHabits.isNotEmpty || _showArchived)
              IconButton(
                tooltip: _showArchived
                    ? l10n.habitsShowActive
                    : l10n.habitsShowArchived,
                icon: Icon(
                  _showArchived ? LucideIcons.package : LucideIcons.archive,
                ),
                onPressed: () => setState(() {
                  _showArchived = !_showArchived;
                  _isReordering = false;
                }),
              ),
          ],
          const SizedBox(width: 6),
        ],
      ),
      floatingActionButton: effectiveReordering
          ? null
          : FloatingActionButton(
              heroTag: 'habits_fab',
              tooltip: l10n.habitNewTitle,
              onPressed: () => _openEditor(habits),
              child: const Icon(LucideIcons.plus, size: 24),
            ),
      body: effectiveReordering
          ? _buildReorderBody(habits)
          : ListView(
              padding: EdgeInsets.fromLTRB(
                16,
                8,
                16,
                MediaQuery.paddingOf(context).bottom + 96,
              ),
              children: [
                if (!_showArchived) ...[
                  _HabitsHeroCard(
                    habits: habits,
                    centeredDays: centeredDays,
                    selectedDate: _selectedDate,
                    today: today,
                    isTodaySelected: isTodaySelected,
                    locale: locale,
                    doneForDate: doneForDate,
                    totalScheduled: totalScheduledAll,
                    progress: progress,
                    topStreak: topStreak,
                    onSelectDay: (day) {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedDate = day);
                    },
                    onBackToToday: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedDate = today);
                    },
                  ),
                  const SizedBox(height: 16),
                ] else ...[
                  Padding(
                    padding: const EdgeInsets.only(left: 2, bottom: 12),
                    child: Text(
                      l10n.habitsArchivedBanner,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: palette.textMuted,
                      ),
                    ),
                  ),
                ],
                if (_showArchived) ...[
                  if (habits.archivedHabits.isEmpty)
                    _buildEmptyState(habits, isArchived: true)
                  else
                    for (var i = 0; i < habits.archivedHabits.length; i++) ...[
                      if (i > 0) const SizedBox(height: 10),
                      _HabitCard(
                        habit: habits.archivedHabits[i],
                        controller: habits,
                        date: _selectedDate,
                        isArchivedView: true,
                        onEdit: () => HabitDetailScreen.open(
                          context,
                          habitId: habits.archivedHabits[i].id,
                          initialDate: _selectedDate,
                        ),
                      ),
                    ],
                ] else if (habits.activeHabits.isEmpty) ...[
                  _buildEmptyState(habits, isArchived: false),
                ] else ...[
                  if (_isSameDay(_selectedDate, today))
                    Builder(
                      builder: (_) {
                        final coachInsight = habits.coachReport.insights
                            .where(
                              (i) => !_dismissedCoachKeys.contains(
                                '${i.habit.id}_${i.kind.name}',
                              ),
                            )
                            .firstOrNull;
                        if (coachInsight == null) {
                          return const SizedBox.shrink();
                        }
                        final key =
                            '${coachInsight.habit.id}_${coachInsight.kind.name}';
                        return HabitCoachBanner(
                          insight: coachInsight,
                          onCheckIn: () => _handleSwipeComplete(
                            habits,
                            coachInsight.habit,
                            today,
                          ),
                          onStartFocus: () => FocusScreen.open(
                            context,
                            habitId: coachInsight.habit.id,
                            habitTitle: coachInsight.habit.title,
                            durationMinutes:
                                coachInsight.habit.focusDurationMinutes,
                          ),
                          onMoveSlot: (slot) async {
                            await habits.updateHabit(
                              coachInsight.habit.copyWith(timeOfDay: slot),
                            );
                            if (!context.mounted) return;
                            AppFeedback.showSuccess(
                              context,
                              l10n.coachHabitSlotMovedSnackbar(
                                coachInsight.habit.title,
                                _timeOfDayLabel(l10n, slot),
                              ),
                            );
                          },
                          onDismiss: () =>
                              setState(() => _dismissedCoachKeys.add(key)),
                        );
                      },
                    ),
                  ..._buildScheduledSectionWidgets(habits, scheduledForDate),
                  if (restDayForDate.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    InkWell(
                      borderRadius: BorderRadius.circular(shape.chipRadius),
                      onTap: () => setState(
                        () => _showRestDayHabits = !_showRestDayHabits,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 2,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              LucideIcons.moon,
                              size: 14,
                              color: palette.textMuted,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              l10n
                                  .habitsRestDaySectionTitle(
                                    restDayForDate.length,
                                  )
                                  .toUpperCase(),
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.75,
                                color: palette.textMuted,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Divider(
                                height: 1,
                                color: palette.hairline.withValues(alpha: 0.7),
                              ),
                            ),
                            const SizedBox(width: 8),
                            AnimatedRotation(
                              turns: _showRestDayHabits ? 0.5 : 0.0,
                              duration: const Duration(milliseconds: 200),
                              curve: Curves.easeOutCubic,
                              child: Icon(
                                LucideIcons.chevronDown,
                                size: 16,
                                color: palette.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topCenter,
                      child: _showRestDayHabits
                          ? Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Column(
                                children: [
                                  for (var i = 0;
                                      i < restDayForDate.length;
                                      i++) ...[
                                    if (i > 0) const SizedBox(height: 10),
                                    _buildSwipeableHabitCard(
                                      habit: restDayForDate[i],
                                      controller: habits,
                                      date: _selectedDate,
                                      isRestDay: true,
                                    ),
                                  ],
                                ],
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ],
            ),
    );
  }

  Widget _buildEmptyState(
    HabitsController habits, {
    required bool isArchived,
  }) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: shape.cardDecoration(palette),
      child: Column(
        children: [
          if (shape.showsMisa)
            MisaMascot(
              size: 132,
              pose: MisaPose.sitting,
              expression: isArchived
                  ? MisaExpression.daydreaming
                  : MisaExpression.thinking,
              animation: isArchived ? MisaAnimation.breathe : MisaAnimation.sway,
            )
          else
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: palette.accent.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isArchived ? LucideIcons.archive : LucideIcons.repeat,
                size: 26,
                color: palette.accent,
              ),
            ),
          const SizedBox(height: 10),
          Text(
            isArchived ? l10n.habitsEmptyArchived : l10n.habitsEmptyTitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
              color: palette.textPrimary,
            ),
          ),
          if (!isArchived) ...[
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260),
              child: Text(
                l10n.habitsEmptySubtitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  height: 1.45,
                  color: palette.textMuted,
                ),
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () => _openEditor(habits),
              icon: const Icon(LucideIcons.plus, size: 17),
              label: Text(l10n.habitNewTitle),
            ),
          ],
        ],
      ),
    );
  }
}

/// Unified hero card merging the selected-day progress ring, key metrics,
/// and the interactive 7-day calendar strip into one calm, scannable surface.
class _HabitsHeroCard extends StatelessWidget {
  const _HabitsHeroCard({
    required this.habits,
    required this.centeredDays,
    required this.selectedDate,
    required this.today,
    required this.isTodaySelected,
    required this.locale,
    required this.doneForDate,
    required this.totalScheduled,
    required this.progress,
    required this.topStreak,
    required this.onSelectDay,
    required this.onBackToToday,
  });

  final HabitsController habits;
  final List<DateTime> centeredDays;
  final DateTime selectedDate;
  final DateTime today;
  final bool isTodaySelected;
  final String locale;
  final int doneForDate;
  final int totalScheduled;
  final double progress;
  final int topStreak;
  final ValueChanged<DateTime> onSelectDay;
  final VoidCallback onBackToToday;

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);

    final isAllDone = totalScheduled > 0 && doneForDate >= totalScheduled;
    final percent = (progress * 100).round();
    final hasActive = habits.activeHabits.isNotEmpty;
    final rate7 = hasActive
        ? (habits.globalCompletionRate(days: 7, referenceDate: selectedDate) *
                100)
            .round()
        : 0;
    final rate30 = hasActive
        ? (habits.globalCompletionRate(days: 30, referenceDate: selectedDate) *
                100)
            .round()
        : 0;
    final dayRadius = math.max(10.0, shape.chipRadius);

    return Container(
      decoration: shape.cardDecoration(palette),
      child: FreeformGradientBackdrop(
        borderRadius: BorderRadius.circular(shape.cardRadius),
        primaryColor: isAllDone ? palette.success : palette.accent,
        secondaryColor: isAllDone ? palette.accent : null,
        tertiaryColor: palette.warning,
        intensity: isAllDone ? 0.95 : 0.85,
        child: Column(
          children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            child: Row(
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: progress),
                  duration: const Duration(milliseconds: 360),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) {
                    return SizedBox(
                      width: 56,
                      height: 56,
                      child: CustomPaint(
                        painter: _CircularProgressPainter(
                          progress: value,
                          trackColor: palette.surfaceSubtle,
                          progressColor:
                              isAllDone ? palette.success : palette.accent,
                          strokeWidth: 4.5,
                        ),
                        child: Center(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            child: isAllDone
                                ? Icon(
                                    LucideIcons.sparkles,
                                    key: const ValueKey('ring_done'),
                                    size: 22,
                                    color: palette.success,
                                  )
                                : Text(
                                    totalScheduled > 0 ? '$percent%' : '—',
                                    key: const ValueKey('ring_pct'),
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.3,
                                      color: palette.textPrimary,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              isTodaySelected
                                  ? l10n.habitsTodayProgressTitle
                                  : l10n.habitsSelectedDayProgressTitle(
                                      DateFormatCache.format(
                                        'EEE, d MMM',
                                        selectedDate,
                                        locale,
                                      ),
                                    ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.25,
                                color: palette.textPrimary,
                              ),
                            ),
                          ),
                          if (!isTodaySelected) ...[
                            const SizedBox(width: 6),
                            InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: onBackToToday,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: palette.accent.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  l10n.habitsBackToToday,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: palette.accent,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        l10n.habitsProgressCount(doneForDate, totalScheduled),
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isAllDone
                              ? palette.success
                              : palette.textSecondary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                if (isAllDone && shape.showsMisa) ...[
                  const SizedBox(width: 8),
                  const IgnorePointer(
                    child: MisaMascot(
                      size: 56,
                      pose: MisaPose.flying,
                      expression: MisaExpression.loved,
                      animation: MisaAnimation.float,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (hasActive) ...[
            Divider(
              height: 1,
              thickness: 1,
              color: palette.hairline.withValues(alpha: 0.7),
            ),
            IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: _HeroStatColumn(
                      value: '$rate7%',
                      label: l10n.habitDetailRate7dLabel,
                      valueColor: palette.textPrimary,
                      labelColor: palette.textMuted,
                    ),
                  ),
                  VerticalDivider(
                    width: 1,
                    thickness: 1,
                    indent: 10,
                    endIndent: 10,
                    color: palette.hairline.withValues(alpha: 0.7),
                  ),
                  Expanded(
                    child: _HeroStatColumn(
                      value: '$rate30%',
                      label: l10n.habitDetailRate30dLabel,
                      valueColor: palette.textPrimary,
                      labelColor: palette.textMuted,
                    ),
                  ),
                  if (topStreak > 0) ...[
                    VerticalDivider(
                      width: 1,
                      thickness: 1,
                      indent: 10,
                      endIndent: 10,
                      color: palette.hairline.withValues(alpha: 0.7),
                    ),
                    Expanded(
                      child: _HeroStatColumn(
                        value: l10n.habitsStreakDays(topStreak),
                        label: l10n.habitDetailCurrentStreak,
                        leadingIcon: LucideIcons.flame,
                        leadingIconColor: palette.warning,
                        valueColor: palette.textPrimary,
                        labelColor: palette.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          Divider(
            height: 1,
            thickness: 1,
            color: palette.hairline.withValues(alpha: 0.7),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
            child: Row(
              children: [
                for (final day in centeredDays)
                  Expanded(
                    child: Builder(
                      builder: (_) {
                        final selected = _isSameDay(day, selectedDate);
                        final isDayToday = _isSameDay(day, today);
                        final isFuture = day.isAfter(today);
                        final scheduled = habits.habitsForDate(day);
                        final done = habits.completedCountForDate(day);
                        final dayProgress = scheduled.isEmpty
                            ? 0.0
                            : (done / scheduled.length).clamp(0.0, 1.0);
                        final allDone =
                            scheduled.isNotEmpty && done >= scheduled.length;
                        final rawLabel =
                            DateFormatCache.format('E', day, locale);
                        final shortLabel = rawLabel.length > 2
                            ? rawLabel.substring(0, 2).toUpperCase()
                            : rawLabel.toUpperCase();

                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(dayRadius),
                            onTap: () => onSelectDay(day),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              curve: Curves.easeOutCubic,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: selected
                                    ? palette.accent
                                    : isDayToday
                                        ? palette.surfaceSubtle
                                        : Colors.transparent,
                                borderRadius:
                                    BorderRadius.circular(dayRadius),
                                border: !selected && isDayToday
                                    ? Border.all(
                                        color: palette.accent
                                            .withValues(alpha: 0.4),
                                        width: 1,
                                      )
                                    : null,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    shortLabel,
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.4,
                                      color: selected
                                          ? palette.onAccent
                                              .withValues(alpha: 0.8)
                                          : palette.textMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${day.day}',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: selected || isDayToday
                                          ? FontWeight.w800
                                          : FontWeight.w500,
                                      color: selected
                                          ? palette.onAccent
                                          : isFuture
                                              ? palette.textMuted
                                              : palette.textPrimary,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  SizedBox(
                                    width: 14,
                                    height: 3,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        borderRadius:
                                            BorderRadius.circular(999),
                                        color: selected
                                            ? palette.onAccent.withValues(
                                                alpha: allDone
                                                    ? 0.95
                                                    : dayProgress > 0
                                                        ? 0.55
                                                        : 0.2,
                                              )
                                            : allDone
                                                ? palette.success
                                                : dayProgress > 0
                                                    ? palette.accent
                                                    : Colors.transparent,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _HeroStatColumn extends StatelessWidget {
  const _HeroStatColumn({
    required this.value,
    required this.label,
    required this.valueColor,
    required this.labelColor,
    this.leadingIcon,
    this.leadingIconColor,
  });

  final String value;
  final String label;
  final Color valueColor;
  final Color labelColor;
  final IconData? leadingIcon;
  final Color? leadingIconColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leadingIcon != null) ...[
                Icon(
                  leadingIcon,
                  size: 13,
                  color: leadingIconColor ?? valueColor,
                ),
                const SizedBox(width: 3),
              ],
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: valueColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: labelColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _SlotSectionHeader extends StatelessWidget {
  const _SlotSectionHeader({
    required this.icon,
    required this.label,
    required this.done,
    required this.total,
  });

  final IconData icon;
  final String label;
  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final allDone = total > 0 && done >= total;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Row(
        children: [
          Icon(
            icon,
            size: 13.5,
            color: allDone ? palette.success : palette.textMuted,
          ),
          const SizedBox(width: 6),
          Text(
            label.toUpperCase(),
            style: theme.textTheme.labelSmall?.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: palette.textMuted,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Divider(
              height: 1,
              color: palette.hairline.withValues(alpha: 0.65),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '$done/$total',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: allDone ? palette.success : palette.textMuted,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _HabitCard extends StatelessWidget {
  const _HabitCard({
    required this.habit,
    required this.controller,
    required this.date,
    required this.isArchivedView,
    this.isRestDay = false,
    required this.onEdit,
  });

  final HabitModel habit;
  final HabitsController controller;
  final DateTime date;
  final bool isArchivedView;
  final bool isRestDay;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final habitColor = habit.color;
    final isDone = controller.isCompletedOn(habit.id, date);
    final isSkipped = controller.isSkippedOn(habit.id, date);
    final count = controller.completedCountFor(habit.id, date);
    final target = habit.safeTargetCount;
    final targetProgress =
        target <= 0 ? 0.0 : (count / target).clamp(0.0, 1.0);
    final streak = controller.currentStreak(habit.id, referenceDate: date);
    final weeklyDone = habit.frequency == HabitFrequency.weeklyTarget
        ? controller.weeklyCompletedCount(habit.id, referenceDate: date)
        : 0;
    final last7 = controller.last7DaysCompletion(
      habit.id,
      referenceDate: date,
    );
    final last7Skipped = List<bool>.generate(
      7,
      (i) => controller.isSkippedOn(
        habit.id,
        date.subtract(Duration(days: 6 - i)),
      ),
    );

    final innerRadius = math.max(8.0, (shape.cardRadius - 4).clamp(8.0, 14.0));

    final metaParts = <Widget>[];
    void addSeparator() {
      if (metaParts.isEmpty) return;
      metaParts.add(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          child: Text(
            '·',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: palette.textMuted.withValues(alpha: 0.7),
            ),
          ),
        ),
      );
    }

    if (streak > 0) {
      metaParts.add(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              LucideIcons.flame,
              size: 12,
              color: habitColor,
            ),
            const SizedBox(width: 2),
            Text(
              habit.frequency == HabitFrequency.weeklyTarget
                  ? l10n.habitsStreakWeeks(streak)
                  : l10n.habitsStreakDays(streak),
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: habitColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      );
    }

    if (habit.frequency == HabitFrequency.weeklyTarget) {
      addSeparator();
      metaParts.add(
        Text(
          '$weeklyDone/${habit.safeWeeklyTarget} wk',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: palette.textMuted,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      );
    }

    if (target > 1) {
      addSeparator();
      metaParts.add(
        Text(
          habit.hasUnit ? '$count/${habit.formatValue(target)}' : '$count/$target',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: isDone ? palette.success : palette.textSecondary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      );
    }

    if (habit.reminderTime != null) {
      addSeparator();
      metaParts.add(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              LucideIcons.alarmClock,
              size: 11.5,
              color: palette.textMuted,
            ),
            const SizedBox(width: 3),
            Text(
              habit.reminderTime!,
              style: TextStyle(
                fontSize: 11.5,
                color: palette.textMuted,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      );
    }

    if (isSkipped) {
      addSeparator();
      metaParts.add(
        Text(
          l10n.habitSkippedBadge,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: palette.warning,
          ),
        ),
      );
    } else if (isRestDay && !isDone) {
      addSeparator();
      metaParts.add(
        Text(
          l10n.habitsRestDayBadge,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: palette.textMuted,
          ),
        ),
      );
    }

    if (habit.isQuitHabit) {
      addSeparator();
      metaParts.add(
        Text(
          l10n.habitQuitBadge,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: palette.warning,
          ),
        ),
      );
    }

    final showDescription = metaParts.isEmpty && habit.description.isNotEmpty;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: isRestDay && !isDone
          ? 0.65
          : isDone && !isArchivedView
              ? 0.88
              : 1.0,
      child: Container(
        decoration: shape.cardDecoration(palette),
        child: Material(
          color: Colors.transparent,
          shape: shape.outlinedBorder(shape.cardRadius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onEdit,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOutCubic,
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: isDone
                              ? habitColor.withValues(alpha: 0.16)
                              : habitColor.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(innerRadius),
                        ),
                        child: Icon(habit.icon, size: 19, color: habitColor),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              habit.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.15,
                                color: palette.textPrimary,
                              ),
                            ),
                            if (metaParts.isNotEmpty || showDescription) ...[
                              const SizedBox(height: 3),
                              if (metaParts.isNotEmpty)
                                Wrap(
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  runSpacing: 2,
                                  children: metaParts,
                                )
                              else
                                Text(
                                  habit.description,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontSize: 12,
                                    color: palette.textMuted,
                                  ),
                                ),
                            ],
                          ],
                        ),
                      ),
                      if (!isArchivedView) ...[
                        if (habit.hasFocusTimer) ...[
                          const SizedBox(width: 4),
                          Tooltip(
                            message: l10n.habitStartFocusTooltip(
                              habit.focusDurationMinutes,
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: () => FocusScreen.open(
                                context,
                                habitId: habit.id,
                                habitTitle: habit.title,
                                durationMinutes: habit.focusDurationMinutes,
                              ),
                              child: SizedBox(
                                width: 32,
                                height: 32,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: palette.surfaceSubtle,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    LucideIcons.timer,
                                    size: 15,
                                    color: palette.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                        if (target > 1 && count > 0) ...[
                          const SizedBox(width: 4),
                          Tooltip(
                            message: l10n.habitsDecrementTooltip,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: () {
                                HapticFeedback.selectionClick();
                                controller.decrementHabit(habit.id, date);
                              },
                              child: SizedBox(
                                width: 30,
                                height: 30,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: palette.surfaceSubtle,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: palette.hairline,
                                      width: 1,
                                    ),
                                  ),
                                  child: Icon(
                                    LucideIcons.minus,
                                    size: 14,
                                    color: palette.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(width: 6),
                        InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () async {
                            final wasDone =
                                controller.isCompletedOn(habit.id, date);
                            HapticFeedback.lightImpact();
                            await controller.toggleOrIncrementHabit(
                              habit.id,
                              date,
                            );
                            if (!context.mounted) return;
                            final nowDone =
                                controller.isCompletedOn(habit.id, date);
                            if (!wasDone && nowDone) {
                              final milestone = controller.milestoneFor(
                                habit.id,
                                referenceDate: date,
                              );
                              if (milestone != null) {
                                await HabitMilestoneDialog.show(
                                  context,
                                  habit: habit,
                                  streak: milestone,
                                );
                              }
                            }
                          },
                          child: SizedBox(
                            width: 38,
                            height: 38,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                if (target > 1 && !isDone && count > 0)
                                  Positioned.fill(
                                    child: TweenAnimationBuilder<double>(
                                      tween: Tween<double>(end: targetProgress),
                                      duration:
                                          const Duration(milliseconds: 240),
                                      curve: Curves.easeOutCubic,
                                      builder: (context, value, _) =>
                                          CustomPaint(
                                        painter: _CircularProgressPainter(
                                          progress: value,
                                          trackColor: palette.hairline,
                                          progressColor: habitColor,
                                          strokeWidth: 2.5,
                                        ),
                                      ),
                                    ),
                                  ),
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  curve: Curves.easeOutCubic,
                                  width: target > 1 && !isDone && count > 0
                                      ? 32
                                      : 36,
                                  height: target > 1 && !isDone && count > 0
                                      ? 32
                                      : 36,
                                  decoration: BoxDecoration(
                                    color: isDone
                                        ? habitColor
                                        : palette.surfaceSubtle,
                                    shape: BoxShape.circle,
                                    border:
                                        (target > 1 && !isDone && count > 0)
                                            ? null
                                            : Border.all(
                                                color: isDone
                                                    ? habitColor
                                                    : palette.hairline,
                                                width: 1.4,
                                              ),
                                  ),
                                  alignment: Alignment.center,
                                  child: isDone
                                      ? const Icon(
                                          LucideIcons.check,
                                          size: 17,
                                          color: Colors.white,
                                        )
                                      : target > 1 && count > 0
                                          ? Text(
                                              count >= 1000
                                                  ? '${(count / 1000).toStringAsFixed(1)}k'
                                                  : '$count',
                                              style: TextStyle(
                                                fontSize:
                                                    count >= 100 ? 9.5 : 11.5,
                                                fontWeight: FontWeight.w800,
                                                color: habitColor,
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                            )
                                          : Icon(
                                              LucideIcons.plus,
                                              size: 17,
                                              color: palette.textSecondary,
                                            ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      for (var i = 0; i < last7.length; i++) ...[
                        if (i > 0) const SizedBox(width: 4),
                        Expanded(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            height: i == last7.length - 1 ? 6.5 : 5,
                            decoration: BoxDecoration(
                              color: last7[i]
                                  ? habitColor
                                  : last7Skipped[i]
                                      ? palette.warning.withValues(alpha: 0.45)
                                      : palette.surfaceSubtle,
                              borderRadius: BorderRadius.circular(999),
                              border: i == last7.length - 1 &&
                                      !last7[i] &&
                                      !last7Skipped[i]
                                  ? Border.all(
                                      color: habitColor.withValues(alpha: 0.35),
                                      width: 1,
                                    )
                                  : null,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CircularProgressPainter extends CustomPainter {
  const _CircularProgressPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;

    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final sweepAngle = 2 * math.pi * progress.clamp(0.0, 1.0);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweepAngle,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(_CircularProgressPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.progressColor != progressColor ||
      oldDelegate.strokeWidth != strokeWidth;
}
