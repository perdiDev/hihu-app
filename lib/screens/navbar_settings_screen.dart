import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import '../models/nav_tab.dart';
import '../providers/navigation_controller.dart';
import '../theme/app_theme.dart';

/// Settings screen to toggle the optional Focus tab and reorder non-home
/// bottom navigation items. Beranda (Home) is always pinned leftmost.
class NavbarSettingsScreen extends StatelessWidget {
  const NavbarSettingsScreen({super.key});

  IconData _iconFor(AppNavTab tab) => switch (tab) {
        AppNavTab.home => LucideIcons.house,
        AppNavTab.todo => LucideIcons.circleCheck,
        AppNavTab.habits => LucideIcons.flame,
        AppNavTab.calendar => LucideIcons.calendar,
        AppNavTab.notes => LucideIcons.stickyNote,
        AppNavTab.journal => LucideIcons.bookOpen,
        AppNavTab.focus => LucideIcons.timer,
      };

  String _labelFor(AppNavTab tab, AppLocalizations l10n) => switch (tab) {
        AppNavTab.home => l10n.navHome,
        AppNavTab.todo => l10n.navTodo,
        AppNavTab.habits => l10n.navHabits,
        AppNavTab.calendar => l10n.navCalendar,
        AppNavTab.notes => l10n.navNotes,
        AppNavTab.journal => 'Journal',
        AppNavTab.focus => l10n.navFocus,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final nav = context.watch<NavigationController>();
    final visibleTabs = nav.visibleTabs;
    final sortable = nav.visibleSortableTabs;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navbarSettingsTitle),
        actions: [
          TextButton(
            onPressed: nav.resetToDefault,
            child: Text(l10n.navbarResetDefault),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          MediaQuery.paddingOf(context).bottom + 32,
        ),
        children: [
          // Live mini navbar preview
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              l10n.navbarPreviewSection,
              style: theme.textTheme.labelSmall,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            decoration: shape.cardDecoration(palette),
            child: Row(
              children: [
                for (var i = 0; i < visibleTabs.length; i++)
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: i == 0 ? 36 : 28,
                          height: nav.showLabelsInNavbar ? 26 : 32,
                          decoration: i == 0
                              ? BoxDecoration(
                                  color: palette.accent.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(999),
                                )
                              : null,
                          child: Icon(
                            _iconFor(visibleTabs[i]),
                            size: nav.showLabelsInNavbar ? 17 : 19,
                            color: i == 0 ? palette.accent : palette.textMuted,
                          ),
                        ),
                        if (nav.showLabelsInNavbar) ...[
                          const SizedBox(height: 2),
                          Text(
                            _labelFor(visibleTabs[i], l10n),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: visibleTabs.length >= 6 ? 9 : 10,
                              fontWeight:
                                  i == 0 ? FontWeight.w600 : FontWeight.w500,
                              color: i == 0
                                  ? palette.textPrimary
                                  : palette.textMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          Container(
            decoration: shape.cardDecoration(palette),
            child: Material(
              type: MaterialType.transparency,
              shape: shape.outlinedBorder(shape.cardRadius),
              clipBehavior: Clip.antiAlias,
              child: SwitchListTile(
                title: Text(
                  l10n.navbarShowLabelsTitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: palette.textPrimary,
                  ),
                ),
                subtitle: Text(
                  l10n.navbarShowLabelsSubtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.textMuted,
                  ),
                ),
                value: nav.showLabelsInNavbar,
                onChanged: (value) => nav.setShowLabelsInNavbar(value),
              ),
            ),
          ),

          const SizedBox(height: 12),
          Container(
            decoration: shape.cardDecoration(palette),
            child: Material(
              type: MaterialType.transparency,
              shape: shape.outlinedBorder(shape.cardRadius),
              clipBehavior: Clip.antiAlias,
              child: SwitchListTile(
                title: Text(
                  l10n.navbarShowFocusTitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: palette.textPrimary,
                  ),
                ),
                subtitle: Text(
                  l10n.navbarShowFocusSubtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.textMuted,
                  ),
                ),
                value: nav.showFocusInNavbar,
                onChanged: (value) => nav.setShowFocusInNavbar(value),
              ),
            ),
          ),

          const SizedBox(height: 12),
          Container(
            decoration: shape.cardDecoration(palette),
            child: Material(
              type: MaterialType.transparency,
              shape: shape.outlinedBorder(shape.cardRadius),
              clipBehavior: Clip.antiAlias,
              child: SwitchListTile(
                title: Text(
                  'Tampilkan Journal di navbar',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: palette.textPrimary,
                  ),
                ),
                subtitle: Text(
                  'Default tersembunyi. Tetap bisa diakses lewat Notes, Kalender, & Beranda.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.textMuted,
                  ),
                ),
                value: nav.showJournalInNavbar,
                onChanged: (value) => nav.setShowJournalInNavbar(value),
              ),
            ),
          ),

          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              l10n.navbarOrderSection,
              style: theme.textTheme.labelSmall,
            ),
          ),
          // Pinned leftmost Home row
          Container(
            decoration: shape.cardDecoration(palette),
            child: Material(
              type: MaterialType.transparency,
              shape: shape.outlinedBorder(shape.cardRadius),
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                leading: Icon(
                  _iconFor(AppNavTab.home),
                  color: palette.accent,
                  size: 20,
                ),
                title: Text(
                  _labelFor(AppNavTab.home, l10n),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: palette.textPrimary,
                  ),
                ),
                subtitle: Text(
                  l10n.navbarHomePinnedSubtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.textMuted,
                  ),
                ),
                trailing: Icon(
                  LucideIcons.pin,
                  size: 18,
                  color: palette.textMuted,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: shape.cardDecoration(palette),
            child: Material(
              type: MaterialType.transparency,
              shape: shape.outlinedBorder(shape.cardRadius),
              clipBehavior: Clip.antiAlias,
              child: ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                itemCount: sortable.length,
                onReorderItem: (oldIndex, newIndex) =>
                    nav.reorderVisibleSortableTabs(oldIndex, newIndex),
                itemBuilder: (context, index) {
                  final tab = sortable[index];
                  return Column(
                    key: ValueKey<AppNavTab>(tab),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (index > 0)
                        Divider(height: 1, indent: 56, color: palette.hairline),
                      ListTile(
                        leading: Icon(
                          _iconFor(tab),
                          color: palette.textSecondary,
                          size: 20,
                        ),
                        title: Text(
                          _labelFor(tab, l10n),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                            color: palette.textPrimary,
                          ),
                        ),
                        trailing: ReorderableDragStartListener(
                          index: index,
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Icon(
                              LucideIcons.gripHorizontal,
                              color: palette.textMuted,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              l10n.navbarReorderHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: palette.textMuted,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
