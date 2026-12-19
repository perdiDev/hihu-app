import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/app_theme_preset.dart';
import '../providers/calendar_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/neko_cat_art.dart';
import 'calendar_screen.dart';
import 'home_screen.dart';
import 'notes_coming_soon_screen.dart';
import 'settings_screen.dart';
import 'widget_settings_screen.dart';

/// Root navigation shell with tab order:
/// 0: Todo | 1: Calendar | 2: Widget | 3: Note (coming soon) | 4: Setting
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

  static const _items = <_NavItemData>[
    _NavItemData(
      label: 'Todo',
      icon: Icons.check_circle_outline_rounded,
      activeIcon: Icons.check_circle_rounded,
    ),
    _NavItemData(
      label: 'Calendar',
      icon: Icons.calendar_today_outlined,
      activeIcon: Icons.calendar_today_rounded,
    ),
    _NavItemData(
      label: 'Widget',
      icon: Icons.widgets_outlined,
      activeIcon: Icons.widgets_rounded,
    ),
    _NavItemData(
      label: 'Note',
      icon: Icons.sticky_note_2_outlined,
      activeIcon: Icons.sticky_note_2_rounded,
    ),
    _NavItemData(
      label: 'Setting',
      icon: Icons.settings_outlined,
      activeIcon: Icons.settings_rounded,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, _items.length - 1);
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
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    final isFloating = shape.navStyle == AppNavStyle.floatingPill;

    final navRow = SizedBox(
      height: shape.navHeight,
      child: Row(
        children: [
          for (var i = 0; i < _items.length; i++)
            Expanded(
              child: _NavButton(
                item: _items[i],
                selected: i == _currentIndex,
                onTap: () => _onSelectTab(i),
              ),
            ),
        ],
      ),
    );

    final hasCat = shape.preset.hasCat;

    final navBar = isFloating
        ? SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  DecoratedBox(
                    decoration: shape.cardDecoration(
                      palette,
                      radiusOverride: 999,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: navRow,
                    ),
                  ),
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
                ],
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
          WidgetSettingsScreen(),
          NotesComingSoonScreen(),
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
            : BoxDecoration(
                color: palette.accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(shape.navIndicatorRadius),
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
