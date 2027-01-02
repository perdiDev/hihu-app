import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import '../models/task_filter.dart';
import '../models/task_priority.dart';
import '../models/task_status.dart';
import '../services/haptic_service.dart';
import '../theme/app_theme.dart';
import '../utils/date_format_cache.dart';

class TaskFilterSheet extends StatefulWidget {
  const TaskFilterSheet({
    super.key,
    required this.initialFilter,
  });

  final TaskFilter initialFilter;

  static Future<TaskFilter?> show(
    BuildContext context, {
    required TaskFilter initialFilter,
  }) {
    return showModalBottomSheet<TaskFilter>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TaskFilterSheet(initialFilter: initialFilter),
    );
  }

  @override
  State<TaskFilterSheet> createState() => _TaskFilterSheetState();
}

class _TaskFilterSheetState extends State<TaskFilterSheet> {
  late TaskFilter _draft;

  @override
  void initState() {
    super.initState();
    _draft = widget.initialFilter;
  }

  void _toggleStatus(TaskStatus status) {
    HapticService.selection();
    final next = Set<TaskStatus>.from(_draft.statuses);
    if (!next.add(status)) {
      next.remove(status);
    }
    setState(() => _draft = _draft.copyWith(statuses: next));
  }

  void _togglePriority(TaskPriority priority) {
    HapticService.selection();
    final next = Set<TaskPriority>.from(_draft.priorities);
    if (!next.add(priority)) {
      next.remove(priority);
    }
    setState(() => _draft = _draft.copyWith(priorities: next));
  }

  Future<void> _pickSpecificDate() async {
    HapticService.selection();
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _draft.specificDate ?? now,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 5, 12, 31),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _draft = _draft.copyWith(
        dateMode: TaskDateFilterMode.specificDate,
        specificDate: picked,
        clearDateRange: true,
      );
    });
  }

  Future<void> _pickDateRange() async {
    HapticService.selection();
    final now = DateTime.now();
    final initialRange = (_draft.dateRangeStart != null &&
            _draft.dateRangeEnd != null)
        ? DateTimeRange(start: _draft.dateRangeStart!, end: _draft.dateRangeEnd!)
        : DateTimeRange(
            start: DateTime(now.year, now.month, now.day - 6),
            end: DateTime(now.year, now.month, now.day),
          );
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: initialRange,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 5, 12, 31),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _draft = _draft.copyWith(
        dateMode: TaskDateFilterMode.dateRange,
        dateRangeStart: picked.start,
        dateRangeEnd: picked.end,
        clearSpecificDate: true,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final palette = context.palette;
    final shape = context.shape;

    final maxHeight = MediaQuery.of(context).size.height * 0.86;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: palette.hairline),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: palette.hairline,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
            child: Row(
              children: [
                Icon(
                  LucideIcons.slidersHorizontal,
                  size: 18,
                  color: palette.accent,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.todoFilterTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (_draft.hasActiveFilters)
                  TextButton(
                    onPressed: () {
                      HapticService.selection();
                      setState(() => _draft = _draft.resetCriteria());
                    },
                    child: Text(l10n.todoFilterReset),
                  ),
                IconButton(
                  icon: const Icon(LucideIcons.x, size: 20),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: palette.hairline),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              children: [
                // Show dates toggle
                Container(
                  decoration: BoxDecoration(
                    color: palette.surfaceSubtle,
                    borderRadius:
                        shape.borderRadiusOf(shape.cardRadius.clamp(8, 16)),
                    border: Border.all(color: palette.hairline),
                  ),
                  child: SwitchListTile.adaptive(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 2,
                    ),
                    value: _draft.showDates,
                    activeTrackColor: palette.accent,
                    onChanged: (value) {
                      HapticService.selection();
                      setState(() => _draft = _draft.copyWith(showDates: value));
                    },
                    secondary: Icon(
                      LucideIcons.calendarDays,
                      size: 18,
                      color: _draft.showDates
                          ? palette.accent
                          : palette.textMuted,
                    ),
                    title: Text(
                      l10n.todoFilterShowDatesTitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      l10n.todoFilterShowDatesSubtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.textMuted,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // Date basis
                _SectionLabel(l10n.todoFilterDateBasisSection),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _FilterOptionChip(
                      label: l10n.todoFilterDateBasisAny,
                      selected: _draft.dateBasis == TaskDateBasis.any,
                      onTap: () {
                        HapticService.selection();
                        setState(() => _draft =
                            _draft.copyWith(dateBasis: TaskDateBasis.any));
                      },
                    ),
                    _FilterOptionChip(
                      label: l10n.todoFilterDateBasisDue,
                      icon: LucideIcons.calendar,
                      selected: _draft.dateBasis == TaskDateBasis.due,
                      onTap: () {
                        HapticService.selection();
                        setState(() => _draft =
                            _draft.copyWith(dateBasis: TaskDateBasis.due));
                      },
                    ),
                    _FilterOptionChip(
                      label: l10n.todoFilterDateBasisCompleted,
                      icon: LucideIcons.circleCheck,
                      selected: _draft.dateBasis == TaskDateBasis.completed,
                      onTap: () {
                        HapticService.selection();
                        setState(() => _draft = _draft.copyWith(
                              dateBasis: TaskDateBasis.completed,
                            ));
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Date filter
                _SectionLabel(l10n.todoFilterDateSection),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _FilterOptionChip(
                      label: l10n.todoFilterDateAll,
                      selected: _draft.dateMode == TaskDateFilterMode.all,
                      onTap: () {
                        HapticService.selection();
                        setState(() => _draft = _draft.copyWith(
                              dateMode: TaskDateFilterMode.all,
                              clearSpecificDate: true,
                              clearDateRange: true,
                            ));
                      },
                    ),
                    _FilterOptionChip(
                      label: l10n.dateToday,
                      selected: _draft.dateMode == TaskDateFilterMode.today,
                      onTap: () {
                        HapticService.selection();
                        setState(() => _draft = _draft.copyWith(
                              dateMode: TaskDateFilterMode.today,
                              clearSpecificDate: true,
                              clearDateRange: true,
                            ));
                      },
                    ),
                    _FilterOptionChip(
                      label: l10n.dateYesterday,
                      selected: _draft.dateMode == TaskDateFilterMode.yesterday,
                      onTap: () {
                        HapticService.selection();
                        setState(() => _draft = _draft.copyWith(
                              dateMode: TaskDateFilterMode.yesterday,
                              clearSpecificDate: true,
                              clearDateRange: true,
                            ));
                      },
                    ),
                    _FilterOptionChip(
                      label: l10n.todoFilterDateLast7Days,
                      selected: _draft.dateMode == TaskDateFilterMode.last7Days,
                      onTap: () {
                        HapticService.selection();
                        setState(() => _draft = _draft.copyWith(
                              dateMode: TaskDateFilterMode.last7Days,
                              clearSpecificDate: true,
                              clearDateRange: true,
                            ));
                      },
                    ),
                    _FilterOptionChip(
                      label: l10n.todoFilterDateThisMonth,
                      selected: _draft.dateMode == TaskDateFilterMode.thisMonth,
                      onTap: () {
                        HapticService.selection();
                        setState(() => _draft = _draft.copyWith(
                              dateMode: TaskDateFilterMode.thisMonth,
                              clearSpecificDate: true,
                              clearDateRange: true,
                            ));
                      },
                    ),
                    _FilterOptionChip(
                      label: l10n.todoFilterDateOverdue,
                      icon: LucideIcons.circleAlert,
                      accentColor: palette.danger,
                      selected: _draft.dateMode == TaskDateFilterMode.overdue,
                      onTap: () {
                        HapticService.selection();
                        setState(() => _draft = _draft.copyWith(
                              dateMode: TaskDateFilterMode.overdue,
                              clearSpecificDate: true,
                              clearDateRange: true,
                            ));
                      },
                    ),
                    _FilterOptionChip(
                      label: l10n.todoFilterDateNoDate,
                      selected: _draft.dateMode == TaskDateFilterMode.noDate,
                      onTap: () {
                        HapticService.selection();
                        setState(() => _draft = _draft.copyWith(
                              dateMode: TaskDateFilterMode.noDate,
                              clearSpecificDate: true,
                              clearDateRange: true,
                            ));
                      },
                    ),
                    _FilterOptionChip(
                      label: _draft.dateMode ==
                                  TaskDateFilterMode.specificDate &&
                              _draft.specificDate != null
                          ? DateFormatCache.format(
                              'd MMM yyyy',
                              _draft.specificDate!,
                            )
                          : l10n.todoFilterDatePick,
                      icon: LucideIcons.calendarSearch,
                      selected:
                          _draft.dateMode == TaskDateFilterMode.specificDate,
                      onTap: _pickSpecificDate,
                    ),
                    _FilterOptionChip(
                      label:
                          _draft.dateMode == TaskDateFilterMode.dateRange &&
                                  _draft.dateRangeStart != null &&
                                  _draft.dateRangeEnd != null
                              ? '${DateFormatCache.format('d MMM', _draft.dateRangeStart!)} – ${DateFormatCache.format('d MMM', _draft.dateRangeEnd!)}'
                              : l10n.todoFilterDateRange,
                      icon: LucideIcons.calendarRange,
                      selected: _draft.dateMode == TaskDateFilterMode.dateRange,
                      onTap: _pickDateRange,
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Status multi-select
                _SectionLabel(l10n.todoFilterStatusSection),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final status in TaskStatus.values)
                      _FilterOptionChip(
                        label: status.localizedLabel(l10n),
                        icon: status.icon,
                        accentColor: status.color,
                        selected: _draft.statuses.contains(status),
                        onTap: () => _toggleStatus(status),
                      ),
                  ],
                ),
                const SizedBox(height: 18),

                // Priority multi-select
                _SectionLabel(l10n.todoFilterPrioritySection),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final priority in [
                      TaskPriority.high,
                      TaskPriority.medium,
                      TaskPriority.low,
                      TaskPriority.none,
                    ])
                      _FilterOptionChip(
                        label: priority.label,
                        icon: LucideIcons.flag,
                        accentColor: priority.color,
                        selected: _draft.priorities.contains(priority),
                        onTap: () => _togglePriority(priority),
                      ),
                  ],
                ),
                const SizedBox(height: 18),

                // Attributes
                _SectionLabel(l10n.todoFilterAttributesSection),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _FilterOptionChip(
                      label: l10n.homeStarredChip,
                      icon: LucideIcons.star,
                      accentColor: const Color(0xFFF59E0B),
                      selected: _draft.starredOnly,
                      onTap: () {
                        HapticService.selection();
                        setState(() => _draft = _draft.copyWith(
                              starredOnly: !_draft.starredOnly,
                            ));
                      },
                    ),
                    _FilterOptionChip(
                      label: l10n.todoFilterRecurring,
                      icon: LucideIcons.repeat,
                      selected: _draft.recurringOnly,
                      onTap: () {
                        HapticService.selection();
                        setState(() => _draft = _draft.copyWith(
                              recurringOnly: !_draft.recurringOnly,
                            ));
                      },
                    ),
                    _FilterOptionChip(
                      label: l10n.todoFilterHasSubtasks,
                      icon: LucideIcons.listChecks,
                      selected: _draft.hasSubtasksOnly,
                      onTap: () {
                        HapticService.selection();
                        setState(() => _draft = _draft.copyWith(
                              hasSubtasksOnly: !_draft.hasSubtasksOnly,
                            ));
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Sort order
                _SectionLabel(l10n.todoFilterSortSection),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final option in [
                      (TaskSortOption.defaultOrder, l10n.todoFilterSortDefault),
                      (
                        TaskSortOption.dueSoonest,
                        l10n.todoFilterSortDueSoonest
                      ),
                      (
                        TaskSortOption.priorityHighFirst,
                        l10n.todoFilterSortPriority
                      ),
                      (
                        TaskSortOption.completedNewest,
                        l10n.todoFilterSortCompletedNewest
                      ),
                      (
                        TaskSortOption.completedOldest,
                        l10n.todoFilterSortCompletedOldest
                      ),
                      (TaskSortOption.titleAZ, l10n.todoFilterSortTitleAZ),
                    ])
                      _FilterOptionChip(
                        label: option.$2,
                        selected: _draft.sort == option.$1,
                        onTap: () {
                          HapticService.selection();
                          setState(() => _draft = _draft.copyWith(sort: option.$1));
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
          Divider(height: 1, color: palette.hairline),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  HapticService.action();
                  Navigator.of(context).pop(_draft);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: palette.accent,
                  foregroundColor: palette.onAccent,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: shape.outlinedBorder(
                    shape.buttonRadius.clamp(8, 16),
                  ),
                ),
                child: Text(
                  _draft.activeFilterCount > 0
                      ? '${l10n.todoFilterApply} (${_draft.activeFilterCount})'
                      : l10n.todoFilterApply,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Text(
      text,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: palette.textSecondary,
            letterSpacing: 0.2,
          ),
    );
  }
}

class _FilterOptionChip extends StatelessWidget {
  const _FilterOptionChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.accentColor,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    final color = accentColor ?? palette.accent;
    final radius = shape.borderRadiusOf(shape.chipRadius.clamp(4, 12));

    return InkWell(
      borderRadius: radius,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: palette.isDark ? 0.22 : 0.14)
              : palette.surfaceSubtle,
          borderRadius: radius,
          border: Border.all(
            color: selected ? color : palette.hairline,
            width: selected ? 1.2 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 13.5,
                color: selected ? color : palette.textMuted,
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: selected ? palette.textPrimary : palette.textSecondary,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
