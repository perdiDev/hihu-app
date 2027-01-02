import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/app_theme_preset.dart';
import '../models/nav_tab.dart';
import '../providers/calendar_controller.dart';
import '../providers/focus_controller.dart';
import '../providers/habits_controller.dart';
import '../providers/journals_controller.dart';
import '../providers/navigation_controller.dart';
import '../providers/nickname_controller.dart';
import '../providers/notes_controller.dart';
import '../providers/sync_status_controller.dart';
import '../providers/tasks_controller.dart';
import '../services/connectivity_service.dart';
import '../services/haptic_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_feedback.dart';
import '../widgets/neko_cat_art.dart';
import '../widgets/nickname_prompt_sheet.dart';
import '../widgets/offline_status_strip.dart';
import '../widgets/sync_status_sheet.dart';
import '../widgets/theme_shape_art.dart';
import 'calendar_screen.dart';
import 'dashboard_screen.dart';
import 'focus_screen.dart';
import 'habits_screen.dart';
import 'todo_screen.dart';
import 'journals_screen.dart';
import 'notes_screen.dart';

/// Root navigation shell driven dynamically by [NavigationController].
///
/// Default visible tabs (5): Beranda (pinned) · Todo · Habits · Kalender · Catatan.
/// [AppNavTab.focus] is optional and can be toggled & sorted in Settings.
class MainShell extends StatefulWidget {
  const MainShell({super.key, this.initialTab = AppNavTab.home});

  final AppNavTab initialTab;

  /// Switches to [tab] if visible in the navbar. When [tab] is
  /// [AppNavTab.focus] and Focus is currently hidden from the navbar, opens
  /// [FocusScreen] on the navigation stack instead.
  static void switchToTab(BuildContext context, AppNavTab tab) {
    final state = context.findAncestorStateOfType<_MainShellState>();
    if (state != null) {
      state._switchOrOpenTab(tab);
      return;
    }
    if (tab == AppNavTab.focus) {
      FocusScreen.open(context);
    } else if (tab == AppNavTab.journal) {
      JournalsScreen.open(context);
    }
  }

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell>
    with SingleTickerProviderStateMixin {
  static const Duration _tabTransitionDuration = Duration(milliseconds: 240);
  static const Duration _navPillDuration = Duration(milliseconds: 260);
  static const Duration _navIconDuration = Duration(milliseconds: 220);

  late AppNavTab _currentTab;
  AppNavTab? _outgoingTab;
  double _slideDirection = 1.0;
  late final Set<AppNavTab> _visitedTabs;
  late final AnimationController _tabAnimController;
  bool _nicknamePromptInFlight = false;
  NavigationController? _navController;

  static _NavItemData _itemFor(AppNavTab tab, AppLocalizations l10n) {
    return switch (tab) {
      AppNavTab.home => _NavItemData(
          tab: tab,
          label: l10n.navHome,
          icon: LucideIcons.house,
          activeIcon: LucideIcons.house,
        ),
      AppNavTab.todo => _NavItemData(
          tab: tab,
          label: l10n.navTodo,
          icon: LucideIcons.circleCheck,
          activeIcon: LucideIcons.circleCheck,
        ),
      AppNavTab.habits => _NavItemData(
          tab: tab,
          label: l10n.navHabits,
          icon: LucideIcons.flame,
          activeIcon: LucideIcons.flame,
        ),
      AppNavTab.calendar => _NavItemData(
          tab: tab,
          label: l10n.navCalendar,
          icon: LucideIcons.calendar,
          activeIcon: LucideIcons.calendar,
        ),
      AppNavTab.notes => _NavItemData(
          tab: tab,
          label: l10n.navNotes,
          icon: LucideIcons.stickyNote,
          activeIcon: LucideIcons.stickyNote,
        ),
      AppNavTab.journal => const _NavItemData(
          tab: AppNavTab.journal,
          label: 'Journal',
          icon: LucideIcons.bookOpen,
          activeIcon: LucideIcons.bookOpen,
        ),
      AppNavTab.focus => _NavItemData(
          tab: tab,
          label: l10n.navFocus,
          icon: LucideIcons.timer,
          activeIcon: LucideIcons.timer,
        ),
    };
  }

  static Widget _screenFor(AppNavTab tab) {
    return KeyedSubtree(
      key: ValueKey<AppNavTab>(tab),
      child: switch (tab) {
        AppNavTab.home => const DashboardScreen(),
        AppNavTab.todo => const TodoScreen(),
        AppNavTab.habits => const HabitsScreen(),
        AppNavTab.calendar => const CalendarScreen(),
        AppNavTab.notes => const NotesScreen(),
        AppNavTab.journal => const JournalsScreen(),
        AppNavTab.focus => const FocusScreen(),
      },
    );
  }

  @override
  void initState() {
    super.initState();
    _currentTab = widget.initialTab;
    _visitedTabs = {widget.initialTab};
    _tabAnimController = AnimationController(
      vsync: this,
      duration: _tabTransitionDuration,
      value: 1.0,
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed &&
            _outgoingTab != null &&
            mounted) {
          setState(() {
            _outgoingTab = null;
          });
        }
      });
    _navController = context.read<NavigationController>()
      ..addListener(_handlePendingTabRequest);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _initializeTabDependencies(_currentTab);
      _handlePendingTabRequest();
    });
  }

  void _handlePendingTabRequest() {
    final requested = _navController?.consumePendingTab();
    if (requested != null && mounted) {
      _switchOrOpenTab(requested);
    }
  }

  @override
  void dispose() {
    _tabAnimController.dispose();
    _navController?.removeListener(_handlePendingTabRequest);
    super.dispose();
  }

  void _initializeTabDependencies(AppNavTab tab) {
    final uid = context.read<TasksController>().currentUserId;
    switch (tab) {
      case AppNavTab.calendar:
        context.read<CalendarController>().initializeIfNeeded(userId: uid);
      case AppNavTab.notes:
        context.read<NotesController>().initializeIfNeeded(userId: uid);
      case AppNavTab.journal:
        context.read<JournalsController>().initializeIfNeeded(userId: uid);
      case AppNavTab.habits:
        context.read<HabitsController>().initializeIfNeeded(userId: uid);
      case AppNavTab.focus:
        context.read<FocusController>().initializeIfNeeded(userId: uid);
      case AppNavTab.home:
      case AppNavTab.todo:
        break;
    }
  }

  void _switchOrOpenTab(AppNavTab tab) {
    final visibleTabs = context.read<NavigationController>().visibleTabs;
    if (!visibleTabs.contains(tab)) {
      if (tab == AppNavTab.focus) {
        FocusScreen.open(context);
      } else if (tab == AppNavTab.journal) {
        JournalsScreen.open(context);
      }
      return;
    }
    _onSelectTab(tab);
  }

  void _onSelectTab(AppNavTab tab) {
    if (tab == _currentTab) return;
    HapticService.navigation();
    final visibleTabs = context.read<NavigationController>().visibleTabs;
    final oldIndex = visibleTabs.indexOf(_currentTab);
    final newIndex = visibleTabs.indexOf(tab);
    final direction = (oldIndex != -1 && newIndex != -1 && newIndex < oldIndex)
        ? -1.0
        : 1.0;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    setState(() {
      _slideDirection = direction;
      _outgoingTab = disableAnimations ? null : _currentTab;
      _currentTab = tab;
      _visitedTabs.add(tab);
    });
    if (disableAnimations) {
      _tabAnimController.value = 1.0;
    } else {
      _tabAnimController.forward(from: 0.0);
    }
    _initializeTabDependencies(tab);
  }

  Future<void> _maybeShowFirstTimeNicknamePrompt() async {
    if (!mounted) return;
    final tasks = context.read<TasksController>();
    final nicknameController = NicknameController.maybeOf(
      context,
      listen: false,
    );
    final userId = tasks.currentUserId;
    if (nicknameController == null ||
        !nicknameController.shouldPromptFor(
          userId,
          isLocalGuest: tasks.isLocalGuest,
        )) {
      _nicknamePromptInFlight = false;
      return;
    }

    final displayName = tasks.user?.displayName ?? tasks.session?.displayName;
    final suggested = tasks.isLocalGuest
        ? null
        : NicknameController.suggestFromDisplayName(displayName);

    try {
      final result = await NicknamePromptSheet.show(
        context,
        suggestedName: suggested,
        isFirstTime: true,
      );
      if (!mounted) return;
      if (result != null && result.nickname.trim().isNotEmpty) {
        await nicknameController.setNickname(
          result.nickname,
          markPromptedForUserId: userId,
          isLocalGuest: tasks.isLocalGuest,
        );
      } else if (userId != null) {
        await nicknameController.markPrompted(userId);
      }
    } finally {
      _nicknamePromptInFlight = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final navController = context.watch<NavigationController>();
    final authMeta = context
        .select<TasksController, ({String? userId, bool isLocalGuest})>(
      (c) => (userId: c.currentUserId, isLocalGuest: c.isLocalGuest),
    );
    final nicknameController = NicknameController.maybeOf(context);
    final userId = authMeta.userId;
    final isLocalGuest = authMeta.isLocalGuest;
    if (nicknameController != null &&
        userId != null &&
        nicknameController.needsRemoteSync(userId, isLocalGuest: isLocalGuest) &&
        !nicknameController.isSyncingRemote) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        nicknameController.syncFromRemote(userId, isLocalGuest: isLocalGuest);
      });
    } else if (!_nicknamePromptInFlight &&
        nicknameController != null &&
        nicknameController.shouldPromptFor(
          userId,
          isLocalGuest: isLocalGuest,
        )) {
      _nicknamePromptInFlight = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _maybeShowFirstTimeNicknamePrompt();
      });
    }
    final visibleTabs = navController.visibleTabs;
    final items = visibleTabs.map((t) => _itemFor(t, l10n)).toList();

    final effectiveTab = visibleTabs.contains(_currentTab)
        ? _currentTab
        : AppNavTab.home;
    final effectiveIndex = visibleTabs.indexOf(effectiveTab);
    final isCompact = items.length >= 6;

    final palette = context.palette;
    final shape = context.shape;
    final isFloating = shape.navStyle == AppNavStyle.floatingPill;
    final showLabels = navController.showLabelsInNavbar;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    final navRow = _NavBarContent(
      items: items,
      effectiveIndex: effectiveIndex,
      compact: isCompact,
      showLabels: showLabels,
      disableAnimations: disableAnimations,
      pillDuration: _navPillDuration,
      iconDuration: _navIconDuration,
      onSelectTab: _onSelectTab,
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
          padding: EdgeInsets.symmetric(horizontal: isCompact ? 4 : 6),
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
              padding: EdgeInsets.fromLTRB(
                isCompact ? 10 : 14,
                0,
                isCompact ? 10 : 14,
                12,
              ),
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
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      DecoratedBox(
                        decoration: shape.cardDecoration(palette, radiusOverride: 4),
                        child: navRow,
                      ),
                    ],
                  ),
                ),
              )
            : Stack(
                clipBehavior: Clip.none,
                children: [
                  DecoratedBox(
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
                  ),
                ],
              );

    final overhang = shape.navTopOverhang;

    return Scaffold(
      extendBody: isFloating,
      body: Builder(
        builder: (bodyContext) {
          final isTransitioning = _outgoingTab != null &&
              _outgoingTab != effectiveTab &&
              visibleTabs.contains(_outgoingTab) &&
              _tabAnimController.isAnimating;
          final syncStatus = bodyContext.watch<SyncStatusController?>();
          final showOfflineStrip = syncStatus != null &&
              syncStatus.isCloudEnabled &&
              syncStatus.isDeviceOffline;
          final rawContent = RepaintBoundary(
            child: ClipRect(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  for (final tab in visibleTabs)
                    _buildTabSlot(
                      tab: tab,
                      isActive: tab == effectiveTab,
                      isOutgoing: isTransitioning && tab == _outgoingTab,
                      isTransitioning: isTransitioning,
                    ),
                ],
              ),
            ),
          );
          final content = Column(
            children: [
              OfflineStatusStrip(
                onTap: () {
                  final tasks = bodyContext.read<TasksController>();
                  final uid = tasks.currentUserId;
                  SyncStatusSheet.show(
                    bodyContext,
                    onSyncNow: () async {
                      if (ConnectivityService.instance.isOffline) {
                        AppFeedback.showInfo(
                          bodyContext,
                          l10n.offlineShowingLocal,
                        );
                        return;
                      }
                      await Future.wait([
                        tasks.refreshAll(silent: true),
                        bodyContext
                            .read<CalendarController>()
                            .refresh(silent: true),
                      ]);
                    },
                    onClearQueue: uid == null || syncStatus == null
                        ? null
                        : () => syncStatus.clearPendingQueue(uid),
                    onRetryFailedMutation: uid == null || syncStatus == null
                        ? null
                        : (id) => syncStatus.retryFailedMutation(uid, id),
                    onDismissFailedMutation: uid == null || syncStatus == null
                        ? null
                        : (id) => syncStatus.dismissFailedMutation(uid, id),
                  );
                },
              ),
              Expanded(
                child: showOfflineStrip
                    ? MediaQuery.removePadding(
                        context: bodyContext,
                        removeTop: true,
                        child: rawContent,
                      )
                    : rawContent,
              ),
            ],
          );
          // Flutter's Scaffold._BodyBuilder only adds bottomNavigationBar
          // height to padding.bottom (not viewPadding.bottom) when
          // extendBody is true, whereas nested Scaffolds position their FAB
          // using minViewPadding.bottom. Keep both in sync with any decorative
          // overhang (e.g. Neko's peeking cat or Bloom's flower) so FABs
          // always float cleanly above the floating pill navbar.
          if (!isFloating) return content;
          final mq = MediaQuery.of(bodyContext);
          // Only include decorative overhang (e.g. Neko's cat, Bloom's flower)
          // while the bottom navbar is still exposed above the keyboard.
          final effectiveOverhang = mq.padding.bottom > 0 ? overhang : 0.0;
          final bottomInset = mq.padding.bottom + effectiveOverhang;
          return MediaQuery(
            data: mq.copyWith(
              padding: mq.padding.copyWith(bottom: bottomInset),
              viewPadding: mq.viewPadding.copyWith(bottom: bottomInset),
            ),
            child: content,
          );
        },
      ),
      bottomNavigationBar: RepaintBoundary(child: navBar),
    );
  }
  Widget _buildTabSlot({
    required AppNavTab tab,
    required bool isActive,
    required bool isOutgoing,
    required bool isTransitioning,
  }) {
    final isVisible = isActive || isOutgoing;
    return Offstage(
      key: ValueKey<AppNavTab>(tab),
      offstage: !isVisible,
      child: TickerMode(
        enabled: isActive,
        child: IgnorePointer(
          ignoring: !isActive,
          child: RepaintBoundary(
            child: _visitedTabs.contains(tab)
                ? AnimatedBuilder(
                    animation: _tabAnimController,
                    child: _screenFor(tab),
                    builder: (context, child) {
                      if (!isTransitioning || !isVisible) {
                        return child!;
                      }
                      final t = _tabAnimController.value;
                      if (isActive) {
                        final slideT = Curves.easeOutCubic.transform(t);
                        final fadeT = const Interval(
                          0.0,
                          0.85,
                          curve: Curves.easeOutCubic,
                        ).transform(t);
                        return Opacity(
                          opacity: fadeT,
                          child: FractionalTranslation(
                            translation: Offset(
                              _slideDirection * 0.045 * (1.0 - slideT),
                              0.0,
                            ),
                            child: child,
                          ),
                        );
                      }
                      // Outgoing tab
                      final slideT = Curves.easeOutCubic.transform(t);
                      final fadeT = 1.0 -
                          const Interval(
                            0.0,
                            0.55,
                            curve: Curves.easeOut,
                          ).transform(t);
                      return Opacity(
                        opacity: fadeT,
                        child: FractionalTranslation(
                          translation: Offset(
                            -_slideDirection * 0.03 * slideT,
                            0.0,
                          ),
                          child: child,
                        ),
                      );
                    },
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}

Decoration _buildNavIndicatorDecoration(
  AppPalette palette,
  AppShapeTokens shape,
) {
  if (shape.beveled) {
    return ShapeDecoration(
      color: palette.accent.withValues(alpha: 0.14),
      shape: BeveledRectangleBorder(
        borderRadius: BorderRadius.circular(shape.navIndicatorRadius),
      ),
    );
  }
  if (shape.preset.isPixel) {
    return ShapeDecoration(
      color: palette.accent.withValues(alpha: 0.20),
      shape: PixelCornerBorder(
        step: 2,
        side: BorderSide(color: palette.hairline, width: 1.5),
      ),
    );
  }
  if (shape.preset.isPetal) {
    return BoxDecoration(
      color: palette.accent.withValues(alpha: 0.16),
      borderRadius: AppShapeTokens.leafBorderRadius(major: 14, minor: 4),
    );
  }
  if (shape.preset.isClay) {
    return BoxDecoration(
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
    );
  }
  if (shape.preset.isFrosted) {
    return BoxDecoration(
      color: palette.accent.withValues(alpha: 0.18),
      borderRadius: BorderRadius.circular(999),
      boxShadow: [
        BoxShadow(
          color: palette.accent.withValues(alpha: 0.22),
          blurRadius: 8,
          spreadRadius: -1,
        ),
      ],
    );
  }
  if (shape.preset.hasFlower) {
    return BoxDecoration(
      color: palette.accent.withValues(alpha: 0.18),
      borderRadius: BorderRadius.circular(999),
    );
  }
  return BoxDecoration(
    color: palette.accent.withValues(alpha: 0.14),
    borderRadius: BorderRadius.circular(shape.navIndicatorRadius),
    border: shape.preset == AppThemePreset.brutalist
        ? Border.all(color: palette.hairline, width: 1.5)
        : null,
  );
}

class _NavBarContent extends StatelessWidget {
  const _NavBarContent({
    required this.items,
    required this.effectiveIndex,
    required this.compact,
    required this.showLabels,
    required this.disableAnimations,
    required this.pillDuration,
    required this.iconDuration,
    required this.onSelectTab,
  });

  final List<_NavItemData> items;
  final int effectiveIndex;
  final bool compact;
  final bool showLabels;
  final bool disableAnimations;
  final Duration pillDuration;
  final Duration iconDuration;
  final ValueChanged<AppNavTab> onSelectTab;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    final pillHeight = showLabels ? 28.0 : 34.0;
    final targetPillWidth = compact ? 38.0 : 48.0;
    final safeIndex = items.isEmpty
        ? 0
        : effectiveIndex.clamp(0, items.length - 1);
    final labelFontSize = compact ? 9.5 : 10.5;
    final labelSpacerHeight = showLabels
        ? MediaQuery.textScalerOf(context).scale(labelFontSize) * 1.1
        : 0.0;

    return SizedBox(
      height: shape.navHeight,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final slotWidth =
              items.isEmpty ? 0.0 : constraints.maxWidth / items.length;
          final pillWidth =
              targetPillWidth.clamp(0.0, slotWidth > 0 ? slotWidth : 0.0);
          final pillLeft =
              safeIndex * slotWidth + (slotWidth - pillWidth) / 2;

          return Stack(
            children: [
              if (items.isNotEmpty)
                Positioned.fill(
                  child: IgnorePointer(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            height: pillHeight,
                            width: double.infinity,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                AnimatedPositioned(
                                  duration: disableAnimations
                                      ? Duration.zero
                                      : pillDuration,
                                  curve: Curves.easeOutCubic,
                                  left: pillLeft,
                                  top: 0,
                                  width: pillWidth,
                                  height: pillHeight,
                                  child: DecoratedBox(
                                    decoration: _buildNavIndicatorDecoration(
                                      palette,
                                      shape,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (showLabels)
                            SizedBox(height: 3 + labelSpacerHeight),
                        ],
                      ),
                    ),
                  ),
                ),
              Positioned.fill(
                child: Row(
                  children: [
                    for (var i = 0; i < items.length; i++)
                      Expanded(
                        child: _NavButton(
                          item: items[i],
                          selected: i == safeIndex,
                          compact: compact,
                          showLabels: showLabels,
                          disableAnimations: disableAnimations,
                          iconDuration: iconDuration,
                          onTap: () => onSelectTab(items[i].tab),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _NavItemData {
  const _NavItemData({
    required this.tab,
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final AppNavTab tab;
  final String label;
  final IconData icon;
  final IconData activeIcon;
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.item,
    required this.selected,
    required this.compact,
    required this.showLabels,
    required this.disableAnimations,
    required this.iconDuration,
    required this.onTap,
  });

  final _NavItemData item;
  final bool selected;
  final bool compact;
  final bool showLabels;
  final bool disableAnimations;
  final Duration iconDuration;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    final targetIconColor = selected ? palette.accent : palette.textMuted;
    final targetLabelColor = selected ? palette.textPrimary : palette.textMuted;
    final animDuration = disableAnimations ? Duration.zero : iconDuration;
    final iconSize = showLabels
        ? (compact ? 18.0 : 19.0)
        : (compact ? 20.0 : 21.0);

    return Semantics(
      selected: selected,
      button: true,
      label: item.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(shape.navIndicatorRadius),
        splashColor: palette.accent.withValues(alpha: 0.08),
        highlightColor: Colors.transparent,
        child: Padding(
          padding: EdgeInsets.symmetric(
            vertical: 6,
            horizontal: compact ? 1 : 0,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                height: showLabels ? 28 : 34,
                child: Center(
                  child: AnimatedScale(
                    scale: selected ? 1.08 : 1.0,
                    duration: animDuration,
                    curve: Curves.easeOutBack,
                    child: TweenAnimationBuilder<Color?>(
                      duration: animDuration,
                      curve: Curves.easeOutCubic,
                      tween: ColorTween(end: targetIconColor),
                      builder: (context, color, _) => Icon(
                        selected ? item.activeIcon : item.icon,
                        size: iconSize,
                        color: color ?? targetIconColor,
                      ),
                    ),
                  ),
                ),
              ),
              if (showLabels) ...[
                const SizedBox(height: 3),
                AnimatedDefaultTextStyle(
                  duration: animDuration,
                  curve: Curves.easeOutCubic,
                  style: TextStyle(
                    fontSize: compact ? 9.5 : 10.5,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: targetLabelColor,
                    letterSpacing: compact ? -0.1 : 0.05,
                    height: 1.1,
                  ),
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
