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
import 'home_screen.dart';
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

class _MainShellState extends State<MainShell> {
  late AppNavTab _currentTab;
  late final Set<AppNavTab> _visitedTabs;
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
        AppNavTab.todo => const HomeScreen(),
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
    setState(() {
      _currentTab = tab;
      _visitedTabs.add(tab);
    });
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

    final navRow = SizedBox(
      height: shape.navHeight,
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++)
            Expanded(
              child: _NavButton(
                item: items[i],
                selected: i == effectiveIndex,
                compact: isCompact,
                showLabels: navController.showLabelsInNavbar,
                onTap: () => _onSelectTab(items[i].tab),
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
          final syncStatus = bodyContext.watch<SyncStatusController?>();
          final showOfflineStrip = syncStatus != null &&
              syncStatus.isCloudEnabled &&
              syncStatus.isDeviceOffline;
          final rawContent = RepaintBoundary(
            child: IndexedStack(
              index: effectiveIndex,
              children: [
                for (final tab in visibleTabs)
                  TickerMode(
                    enabled: tab == effectiveTab,
                    child: _visitedTabs.contains(tab)
                        ? _screenFor(tab)
                        : const SizedBox.shrink(),
                  ),
              ],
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
    required this.onTap,
  });

  final _NavItemData item;
  final bool selected;
  final bool compact;
  final bool showLabels;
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
          padding: EdgeInsets.symmetric(
            vertical: 6,
            horizontal: compact ? 1 : 0,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                width: selected
                    ? (compact ? 38 : 48)
                    : (compact ? 26 : 30),
                height: showLabels ? 28 : 34,
                decoration: indicatorDecoration,
                child: Icon(
                  selected ? item.activeIcon : item.icon,
                  size: showLabels
                      ? (compact ? 18 : 19)
                      : (compact ? 20 : 21),
                  color: iconColor,
                ),
              ),
              if (showLabels) ...[
                const SizedBox(height: 3),
                Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 9.5 : 10.5,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: labelColor,
                    letterSpacing: compact ? -0.1 : 0.05,
                    height: 1.1,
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
