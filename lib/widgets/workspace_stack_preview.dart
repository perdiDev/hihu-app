import 'dart:async';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';

enum _WorkspacePillar { todo, calendar, habits, notes, journal }

/// Compact, circular-feeling animated stacked card deck showcasing hihuu's
/// five core pillars: Todo, Calendar, Habits, Notes, and Journaling.
class WorkspaceStackPreview extends StatefulWidget {
  const WorkspaceStackPreview({
    super.key,
    this.autoPlay = true,
    this.cycleDuration = const Duration(milliseconds: 3000),
  });

  final bool autoPlay;
  final Duration cycleDuration;

  @override
  State<WorkspaceStackPreview> createState() => _WorkspaceStackPreviewState();
}

class _WorkspaceStackPreviewState extends State<WorkspaceStackPreview> {
  static const List<_WorkspacePillar> _pillars = _WorkspacePillar.values;
  static const double _cardHeight = 132;
  static const double _stackFootprint = 176;
  static const double _cardRadius = 28;

  int _activeIndex = 0;
  Timer? _autoTimer;

  @override
  void initState() {
    super.initState();
    _restartAutoTimer();
  }

  @override
  void didUpdateWidget(covariant WorkspaceStackPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.autoPlay != widget.autoPlay ||
        oldWidget.cycleDuration != widget.cycleDuration) {
      _restartAutoTimer();
    }
  }

  @override
  void dispose() {
    _autoTimer?.cancel();
    super.dispose();
  }

  void _restartAutoTimer() {
    _autoTimer?.cancel();
    if (!widget.autoPlay) return;
    _autoTimer = Timer.periodic(widget.cycleDuration, (_) {
      if (!mounted) return;
      setState(() {
        _activeIndex = (_activeIndex + 1) % _pillars.length;
      });
    });
  }

  void _selectIndex(int index) {
    final normalized =
        ((index % _pillars.length) + _pillars.length) % _pillars.length;
    setState(() => _activeIndex = normalized);
    _restartAutoTimer();
  }

  void _next() => _selectIndex(_activeIndex + 1);
  void _previous() => _selectIndex(_activeIndex - 1);

  IconData _iconFor(_WorkspacePillar pillar) {
    switch (pillar) {
      case _WorkspacePillar.todo:
        return LucideIcons.circleCheck;
      case _WorkspacePillar.calendar:
        return LucideIcons.calendarDays;
      case _WorkspacePillar.habits:
        return LucideIcons.flame;
      case _WorkspacePillar.notes:
        return LucideIcons.fileText;
      case _WorkspacePillar.journal:
        return LucideIcons.bookOpen;
    }
  }

  String _tooltipFor(_WorkspacePillar pillar, AppLocalizations l10n) {
    switch (pillar) {
      case _WorkspacePillar.todo:
        return l10n.authDeckTodo;
      case _WorkspacePillar.calendar:
        return l10n.authDeckCalendar;
      case _WorkspacePillar.habits:
        return l10n.authDeckHabits;
      case _WorkspacePillar.notes:
        return l10n.authDeckNotes;
      case _WorkspacePillar.journal:
        return l10n.authDeckJournal;
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);

    // Order layers back-to-front so depth 0 (front) always paints last.
    final paintOrder = List<int>.generate(_pillars.length, (i) => i)
      ..sort((a, b) => _depthOf(b).compareTo(_depthOf(a)));

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 336),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _next,
              onHorizontalDragEnd: (details) {
                final velocity = details.primaryVelocity ?? 0;
                if (velocity < -120) {
                  _next();
                } else if (velocity > 120) {
                  _previous();
                }
              },
              child: SizedBox(
                height: _stackFootprint,
                width: double.infinity,
                child: Stack(
                  alignment: Alignment.topCenter,
                  clipBehavior: Clip.none,
                  children: [
                    for (final index in paintOrder)
                      _buildStackedCard(
                        context: context,
                        palette: palette,
                        l10n: l10n,
                        index: index,
                        depth: _depthOf(index),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < _pillars.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              _IconDot(
                icon: _iconFor(_pillars[i]),
                tooltip: _tooltipFor(_pillars[i], l10n),
                active: i == _activeIndex,
                palette: palette,
                onTap: () => _selectIndex(i),
              ),
            ],
          ],
        ),
      ],
    );
  }

  int _depthOf(int index) {
    return (index - _activeIndex + _pillars.length) % _pillars.length;
  }

  Widget _buildStackedCard({
    required BuildContext context,
    required AppPalette palette,
    required AppLocalizations l10n,
    required int index,
    required int depth,
  }) {
    final pillar = _pillars[index];
    final isFront = depth == 0;
    final isVisible = depth <= 3;

    final double topOffset;
    final double scale;
    final double opacity;

    switch (depth) {
      case 0:
        topOffset = 0;
        scale = 1.0;
        opacity = 1.0;
      case 1:
        topOffset = 18;
        scale = 0.86;
        opacity = palette.isDark ? 0.82 : 0.90;
      case 2:
        topOffset = 33;
        scale = 0.72;
        opacity = palette.isDark ? 0.52 : 0.66;
      case 3:
        topOffset = 46;
        scale = 0.59;
        opacity = palette.isDark ? 0.28 : 0.40;
      default:
        topOffset = 52;
        scale = 0.48;
        opacity = 0.0;
    }

    final surfaceColor = isFront
        ? palette.surface
        : (depth == 1
            ? Color.lerp(palette.surface, palette.surfaceSubtle, 0.45)!
            : palette.surfaceSubtle);

    return AnimatedPositioned(
      key: ValueKey(pillar),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      top: topOffset,
      left: 0,
      right: 0,
      child: IgnorePointer(
        ignoring: !isVisible,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          opacity: opacity,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOutCubic,
            transformAlignment: Alignment.bottomCenter,
            transform: Matrix4.diagonal3Values(scale, scale, 1.0),
            height: _cardHeight,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(_cardRadius),
              border: Border.all(
                color: isFront
                    ? palette.hairline
                    : palette.hairline.withValues(alpha: 0.72),
              ),
              boxShadow: isFront
                  ? [
                      BoxShadow(
                        color: palette.shadowColor.withValues(
                          alpha: palette.isDark ? 0.32 : 0.07,
                        ),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ]
                  : const [],
            ),
            child: _buildCardContent(context, palette, l10n, pillar),
          ),
        ),
      ),
    );
  }

  Widget _buildCardContent(
    BuildContext context,
    AppPalette palette,
    AppLocalizations l10n,
    _WorkspacePillar pillar,
  ) {
    switch (pillar) {
      case _WorkspacePillar.todo:
        return _TodoCard(palette: palette, l10n: l10n);
      case _WorkspacePillar.calendar:
        return _CalendarCard(palette: palette, l10n: l10n);
      case _WorkspacePillar.habits:
        return _HabitsCard(palette: palette, l10n: l10n);
      case _WorkspacePillar.notes:
        return _NotesCard(palette: palette, l10n: l10n);
      case _WorkspacePillar.journal:
        return _JournalCard(palette: palette, l10n: l10n);
    }
  }
}

class _CardHeader extends StatelessWidget {
  const _CardHeader({
    required this.palette,
    required this.icon,
    required this.title,
    this.trailing,
  });

  final AppPalette palette;
  final IconData icon;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: palette.accent),
        const SizedBox(width: 6),
        Text(
          title,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: palette.textPrimary,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.1,
              ),
        ),
        const Spacer(),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class _MicroBadge extends StatelessWidget {
  const _MicroBadge({
    required this.palette,
    required this.label,
    this.accented = false,
  });

  final AppPalette palette;
  final String label;
  final bool accented;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: accented
            ? palette.accent.withValues(alpha: 0.12)
            : palette.surfaceSubtle,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: accented ? palette.accent : palette.textSecondary,
          fontWeight: FontWeight.w700,
          fontSize: 10,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

class _TodoCard extends StatelessWidget {
  const _TodoCard({required this.palette, required this.l10n});

  final AppPalette palette;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _CardHeader(
          palette: palette,
          icon: LucideIcons.circleCheck,
          title: l10n.authDeckTodo,
          trailing: _MicroBadge(palette: palette, label: '2'),
        ),
        const SizedBox(height: 10),
        _TodoRow(
          palette: palette,
          title: l10n.authTeaserTask1,
          meta: l10n.dateToday,
          ringColor: const Color(0xFFD14343),
        ),
        const SizedBox(height: 8),
        _TodoRow(
          palette: palette,
          title: l10n.authTeaserTask3,
          done: true,
          ringColor: palette.accent,
        ),
      ],
    );
  }
}

class _TodoRow extends StatelessWidget {
  const _TodoRow({
    required this.palette,
    required this.title,
    required this.ringColor,
    this.meta,
    this.done = false,
  });

  final AppPalette palette;
  final String title;
  final String? meta;
  final Color ringColor;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 15,
          height: 15,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done ? palette.accent : Colors.transparent,
            border: Border.all(
              color: done ? palette.accent : ringColor,
              width: 1.5,
            ),
          ),
          child: done
              ? Icon(LucideIcons.check, size: 9.5, color: palette.onAccent)
              : null,
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontSize: 13,
                  color: done ? palette.textMuted : palette.textPrimary,
                  decoration: done ? TextDecoration.lineThrough : null,
                ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (meta != null) ...[
          const SizedBox(width: 8),
          Text(
            meta!,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  color: palette.textMuted,
                ),
          ),
        ],
      ],
    );
  }
}

class _CalendarCard extends StatelessWidget {
  const _CalendarCard({required this.palette, required this.l10n});

  final AppPalette palette;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _CardHeader(
          palette: palette,
          icon: LucideIcons.calendarDays,
          title: l10n.authDeckCalendar,
          trailing: _MicroBadge(palette: palette, label: l10n.dateToday),
        ),
        const SizedBox(height: 10),
        _EventRow(
          palette: palette,
          time: '09:30',
          title: l10n.authDeckEvent1,
          barColor: palette.accent,
        ),
        const SizedBox(height: 8),
        _EventRow(
          palette: palette,
          time: '13:00',
          title: l10n.authDeckEvent2,
          barColor: const Color(0xFF3B82F6),
        ),
      ],
    );
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow({
    required this.palette,
    required this.time,
    required this.title,
    required this.barColor,
  });

  final AppPalette palette;
  final String time;
  final String title;
  final Color barColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 38,
          child: Text(
            time,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: palette.textMuted,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        Container(
          width: 3,
          height: 14,
          decoration: BoxDecoration(
            color: barColor,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontSize: 13,
                  color: palette.textPrimary,
                ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _HabitsCard extends StatelessWidget {
  const _HabitsCard({required this.palette, required this.l10n});

  final AppPalette palette;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _CardHeader(
          palette: palette,
          icon: LucideIcons.flame,
          title: l10n.authDeckHabits,
          trailing: _MicroBadge(palette: palette, label: '14d', accented: true),
        ),
        const SizedBox(height: 10),
        _HabitRow(
          palette: palette,
          title: l10n.authDeckHabit1,
          streak: '14',
          filled: const [true, true, true, true, true, false, true],
        ),
        const SizedBox(height: 9),
        _HabitRow(
          palette: palette,
          title: l10n.authDeckHabit2,
          streak: '9',
          filled: const [true, true, false, true, true, true, true],
        ),
      ],
    );
  }
}

class _HabitRow extends StatelessWidget {
  const _HabitRow({
    required this.palette,
    required this.title,
    required this.streak,
    required this.filled,
  });

  final AppPalette palette;
  final String title;
  final String streak;
  final List<bool> filled;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: palette.textPrimary,
                    ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              streak,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontSize: 10.5,
                color: palette.accent,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            for (var i = 0; i < filled.length; i++) ...[
              if (i > 0) const SizedBox(width: 4),
              Expanded(
                child: Container(
                  height: 5,
                  decoration: BoxDecoration(
                    color: filled[i]
                        ? palette.accent.withValues(alpha: i == 6 ? 1.0 : 0.65)
                        : palette.surfaceSubtle,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _NotesCard extends StatelessWidget {
  const _NotesCard({required this.palette, required this.l10n});

  final AppPalette palette;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _CardHeader(
          palette: palette,
          icon: LucideIcons.fileText,
          title: l10n.authDeckNotes,
          trailing: Icon(
            LucideIcons.lock,
            size: 13,
            color: palette.textMuted,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Icon(LucideIcons.squareCheck, size: 13.5, color: palette.accent),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                l10n.authDeckNoteLine1,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontSize: 13,
                      color: palette.textPrimary,
                    ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
          decoration: BoxDecoration(
            color: palette.accent.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            l10n.authDeckNoteTag,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: palette.accent,
                  fontWeight: FontWeight.w600,
                  fontSize: 10.5,
                ),
          ),
        ),
      ],
    );
  }
}

class _JournalCard extends StatelessWidget {
  const _JournalCard({required this.palette, required this.l10n});

  final AppPalette palette;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _CardHeader(
          palette: palette,
          icon: LucideIcons.bookOpen,
          title: l10n.authDeckJournal,
          trailing: _MicroBadge(
            palette: palette,
            label: l10n.authDeckJournalMood,
            accented: true,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.authDeckJournalBody,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontSize: 12.5,
                color: palette.textSecondary,
                height: 1.4,
              ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _IconDot extends StatelessWidget {
  const _IconDot({
    required this.icon,
    required this.tooltip,
    required this.active,
    required this.palette,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool active;
  final AppPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: active
            ? palette.accent.withValues(alpha: 0.14)
            : palette.surfaceSubtle,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: active
                    ? palette.accent.withValues(alpha: 0.4)
                    : palette.hairline,
              ),
            ),
            child: Icon(
              icon,
              size: 14,
              color: active ? palette.accent : palette.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}
