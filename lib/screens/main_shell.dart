import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/app_theme_preset.dart';
import '../providers/calendar_controller.dart';
import '../providers/notes_controller.dart';
import '../providers/tasks_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/neko_cat_art.dart';
import '../widgets/theme_shape_art.dart';
import 'calendar_screen.dart';
import 'focus_screen.dart';
import 'home_screen.dart';
import 'notes_screen.dart';
import 'settings_screen.dart';

/// Root navigation shell with tab order:
/// 0: Todo | 1: Calendar | 2: Focus | 3: Note | 4: Setting
class MainShell extends StatefulWidget {
  const MainShell({super.key, this.initialIndex = 0});

  final int initialIndex;

  static void switchToTab(BuildContext context, int index) {
    final state = context.findAncestorStateOfType<_MainShellState>();
    state?._onSelectTab(index);
  }

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int _currentIndex;

  static List<_NavItemData> _buildItems(AppLocalizations l10n) => [
    _NavItemData(
      label: l10n.navTodo,
      icon: Icons.check_circle_outline_rounded,
      activeIcon: Icons.check_circle_rounded,
    ),
    _NavItemData(
      label: l10n.navCalendar,
      icon: Icons.calendar_today_outlined,
      activeIcon: Icons.calendar_today_rounded,
    ),
    _NavItemData(
      label: l10n.navFocus,
      icon: Icons.timer_outlined,
      activeIcon: Icons.timer_rounded,
    ),
    _NavItemData(
      label: l10n.navNotes,
      icon: Icons.sticky_note_2_outlined,
      activeIcon: Icons.sticky_note_2_rounded,
    ),
    _NavItemData(
      label: l10n.navSettings,
      icon: Icons.settings_outlined,
      activeIcon: Icons.settings_rounded,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, 4);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<CalendarController>().initializeIfNeeded();
    });
  }

  void _onSelectTab(int index) {
    if (index == _currentIndex) return;
    setState(() => _currentIndex = index);
    if (index == 1) {
      context.read<CalendarController>().initializeIfNeeded();
    } else if (index == 3) {
      final userId = context.read<TasksController>().currentUserId;
      context.read<NotesController>().initializeIfNeeded(userId: userId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final items = _buildItems(l10n);
    final palette = context.palette;
    final shape = context.shape;
    final isFloating = shape.navStyle == AppNavStyle.floatingPill;

    final navRow = SizedBox(
      height: shape.navHeight,
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++)
            Expanded(
              child: _NavButton(
                item: items[i],
                selected: i == _currentIndex,
                onTap: () => _onSelectTab(i),
              ),
            ),
        ],
      ),
    );

    final hasCat = shape.preset.hasCat;
    final hasFlower = shape.preset.hasFlower;
    final isFrosted = shape.preset.isFrosted;
    final isPixel = shape.preset.isPixel;
    final isPetal = shape.preset.isPetal;
    final floatingRadius = isFrosted
        ? 28.0
        : isPetal
            ? 24.0
            : 999.0;

    Widget floatingBody = DecoratedBox(
      decoration: shape.cardDecoration(
        palette,
        radiusOverride: floatingRadius,
      ),
      child: CustomPaint(
        foregroundPainter: isFrosted
            ? SpecularBorderPainter(
                radius: floatingRadius,
                strokeWidth: 1.0,
                highlightColor: palette.isDark
                    ? Colors.white.withValues(alpha: 0.34)
                    : Colors.white.withValues(alpha: 0.92),
                shadowEdgeColor: palette.hairline.withValues(
                  alpha: palette.isDark ? 0.16 : 0.24,
                ),
              )
            : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: navRow,
        ),
      ),
    );

    if (isFrosted) {
      floatingBody = ClipRRect(
        borderRadius: BorderRadius.circular(floatingRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 11, sigmaY: 11),
          child: floatingBody,
        ),
      );
    }

    final navBar = isFloating
        ? SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  floatingBody,
                  if (hasCat)
                    Positioned(
                      right: 26,
                      top: -32,
                      child: IgnorePointer(
                        child: NekoPeekingCat(
                          width: 52,
                          furColor: palette.surface,
                          outlineColor: palette.textPrimary,
                          accentColor: palette.accent,
                          happyEyes: true,
                        ),
                      ),
                    ),
                  if (hasFlower)
                    Positioned(
                      right: 24,
                      top: -16,
                      child: IgnorePointer(
                        child: BloomFlowerArt(
                          size: 32,
                          petalColor: palette.surface,
                          accentColor: palette.accent,
                          outlineColor: palette.hairline,
                          centerColor: palette.onAccent,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          )
        : isPixel
            ? SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
                  child: DecoratedBox(
                    decoration: shape.cardDecoration(palette, radiusOverride: 4),
                    child: navRow,
                  ),
                ),
              )
            : DecoratedBox(
                decoration: BoxDecoration(
                  color: palette.surface,
                  border: Border(
                    top: BorderSide(
                      color: palette.hairline,
                      width: shape.borderWidth,
                    ),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: navRow,
                ),
              );

    return Scaffold(
      extendBody: isFloating,
      body: IndexedStack(
        index: _currentIndex,
        children: const [
          HomeScreen(),
          CalendarScreen(),
          FocusScreen(),
          NotesScreen(),
          SettingsScreen(),
        ],
      ),
      bottomNavigationBar: navBar,
    );
  }
}

class _NavItemData {
  const _NavItemData({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _NavItemData item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    final iconColor = selected ? palette.accent : palette.textMuted;
    final labelColor = selected ? palette.textPrimary : palette.textMuted;

    final indicatorDecoration = selected
        ? shape.beveled
            ? ShapeDecoration(
                color: palette.accent.withValues(alpha: 0.14),
                shape: BeveledRectangleBorder(
                  borderRadius: BorderRadius.circular(shape.navIndicatorRadius),
                ),
              )
            : shape.preset.isPixel
                ? ShapeDecoration(
                    color: palette.accent.withValues(alpha: 0.20),
                    shape: PixelCornerBorder(
                      step: 2,
                      side: BorderSide(color: palette.hairline, width: 1.5),
                    ),
                  )
                : shape.preset.isPetal
                    ? BoxDecoration(
                        color: palette.accent.withValues(alpha: 0.16),
                        borderRadius: AppShapeTokens.leafBorderRadius(
                          major: 14,
                          minor: 4,
                        ),
                      )
                    : shape.preset.isClay
                        ? BoxDecoration(
                            color: palette.surface,
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: [
                              BoxShadow(
                                color: palette.isDark
                                    ? shiftColorLightness(palette.canvas, 0.09)
                                    : Colors.white.withValues(alpha: 0.90),
                                offset: const Offset(-2, -2),
                                blurRadius: 4,
                              ),
                              BoxShadow(
                                color: palette.isDark
                                    ? Colors.black.withValues(alpha: 0.45)
                                    : shiftColorLightness(palette.canvas, -0.14)
                                        .withValues(alpha: 0.72),
                                offset: const Offset(2, 2),
                                blurRadius: 5,
                              ),
                            ],
                          )
                        : shape.preset.isFrosted
                            ? BoxDecoration(
                                color: palette.accent.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(999),
                                boxShadow: [
                                  BoxShadow(
                                    color: palette.accent.withValues(alpha: 0.22),
                                    blurRadius: 8,
                                    spreadRadius: -1,
                                  ),
                                ],
                              )
                            : shape.preset.hasFlower
                                ? BoxDecoration(
                                    color: palette.accent.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(999),
                                  )
                                : BoxDecoration(
                                    color: palette.accent.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(
                                      shape.navIndicatorRadius,
                                    ),
                                    border: shape.preset == AppThemePreset.brutalist
                                        ? Border.all(
                                            color: palette.hairline,
                                            width: 1.5,
                                          )
                                        : null,
                                  )
        : const BoxDecoration(color: Colors.transparent);

    return Semantics(
      selected: selected,
      button: true,
      label: item.label,
      child: InkWell(
        onTap: onTap,
        splashColor: palette.accent.withValues(alpha: 0.08),
        highlightColor: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                width: selected ? 44 : 28,
                height: 28,
                decoration: indicatorDecoration,
                child: Icon(
                  selected ? item.activeIcon : item.icon,
                  size: 19,
                  color: iconColor,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: labelColor,
                  letterSpacing: 0.05,
                  height: 1.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
