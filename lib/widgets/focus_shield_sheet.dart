import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import '../providers/focus_controller.dart';
import '../services/focus_shield_service.dart';
import '../theme/app_theme.dart';
import 'hihuu_loading_dots.dart';

class FocusShieldSheet extends StatefulWidget {
  const FocusShieldSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const FocusShieldSheet(),
    );
  }

  @override
  State<FocusShieldSheet> createState() => _FocusShieldSheetState();
}

class _FocusShieldSheetState extends State<FocusShieldSheet>
    with WidgetsBindingObserver {
  final TextEditingController _searchController = TextEditingController();
  List<InstalledAppInfo> _apps = const [];
  bool _loadingApps = true;
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<FocusController>().refreshShieldState();
    }
  }

  Future<void> _initData() async {
    final focus = context.read<FocusController>();
    await focus.refreshShieldState();
    final apps = await focus.loadInstalledApps();
    if (!mounted) return;
    setState(() {
      _apps = apps;
      _loadingApps = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;

    return Consumer<FocusController>(
      builder: (context, focus, _) {
        final config = focus.shieldConfig;
        final perms = focus.shieldPermissions;
        final filtered = _apps.where((app) {
          if (_query.isEmpty) return true;
          final q = _query.toLowerCase();
          return app.appName.toLowerCase().contains(q) ||
              app.packageName.toLowerCase().contains(q);
        }).toList();

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.85,
          minChildSize: 0.55,
          maxChildSize: 0.95,
          builder: (context, scrollController) => Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              10,
              16,
              MediaQuery.viewInsetsOf(context).bottom + 16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: palette.hairline,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Icon(LucideIcons.shield, color: palette.accent, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.focusShieldTitle,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: palette.textPrimary,
                            ),
                      ),
                    ),
                    Switch(
                      value: config.enabled,
                      onChanged: (value) {
                        focus.updateShieldConfig(
                          config.copyWith(enabled: value),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.focusShieldSheetSubtitle,
                  style: TextStyle(fontSize: 12.5, color: palette.textMuted),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    children: [
                      // Permissions section
                      Text(
                        l10n.focusShieldPermissionsHeader,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: palette.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _PermissionRow(
                        icon: LucideIcons.barChart3,
                        title: l10n.focusShieldUsageStatsTitle,
                        subtitle: l10n.focusShieldUsageStatsDesc,
                        granted: perms.usageStatsGranted,
                        grantLabel: l10n.focusShieldGrant,
                        grantedLabel: l10n.focusShieldGranted,
                        onGrant: () => focus.openUsageStatsSettings(),
                      ),
                      const SizedBox(height: 8),
                      _PermissionRow(
                        icon: LucideIcons.layers,
                        title: l10n.focusShieldOverlayTitle,
                        subtitle: l10n.focusShieldOverlayDesc,
                        granted: perms.overlayGranted,
                        grantLabel: l10n.focusShieldGrant,
                        grantedLabel: l10n.focusShieldGranted,
                        onGrant: () => focus.openOverlaySettings(),
                      ),
                      const SizedBox(height: 16),

                      // Mode switcher
                      Text(
                        l10n.focusShieldModeHeader,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: palette.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: shape.cardDecoration(
                          palette,
                          showShadow: false,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _ModeOption(
                                label: l10n.focusShieldModeBlacklist,
                                selected:
                                    config.mode == FocusShieldMode.blacklist,
                                onTap: () => focus.updateShieldConfig(
                                  config.copyWith(
                                    mode: FocusShieldMode.blacklist,
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: _ModeOption(
                                label: l10n.focusShieldModeWhitelist,
                                selected:
                                    config.mode == FocusShieldMode.whitelist,
                                onTap: () => focus.updateShieldConfig(
                                  config.copyWith(
                                    mode: FocusShieldMode.whitelist,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        config.mode == FocusShieldMode.blacklist
                            ? l10n.focusShieldModeBlacklistHint
                            : l10n.focusShieldModeWhitelistHint,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: palette.textMuted,
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Emergency exit note
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: palette.surfaceSubtle,
                          borderRadius: shape.borderRadiusOf(
                            shape.cardRadius.clamp(4, 12),
                          ),
                          border: Border.all(color: palette.hairline),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              LucideIcons.info,
                              size: 16,
                              color: palette.textSecondary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                l10n.focusShieldEmergencyNote,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: palette.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Search + Selected count
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              decoration: InputDecoration(
                                isDense: true,
                                prefixIcon: const Icon(
                                  LucideIcons.search,
                                  size: 18,
                                ),
                                hintText: l10n.focusShieldSearchAppsHint,
                                border: OutlineInputBorder(
                                  borderRadius: shape.borderRadiusOf(
                                    shape.cardRadius.clamp(4, 12),
                                  ),
                                ),
                              ),
                              onChanged: (v) =>
                                  setState(() => _query = v.trim()),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: palette.accent.withValues(alpha: 0.14),
                              borderRadius: shape.borderRadiusOf(
                                shape.chipRadius.clamp(4, 12),
                              ),
                            ),
                            child: Text(
                              l10n.focusShieldSelectedCount(
                                config.packages.length,
                              ),
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: palette.accent,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      if (_loadingApps)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 28),
                          child: Center(child: HihuuLoadingDots()),
                        )
                      else if (filtered.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 28),
                          child: Center(
                            child: Text(
                              l10n.focusShieldNoAppsFound,
                              style: TextStyle(color: palette.textMuted),
                            ),
                          ),
                        )
                      else
                        for (final app in filtered)
                          CheckboxListTile(
                            dense: true,
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 4),
                            value: config.packages.contains(app.packageName),
                            title: Text(
                              app.appName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                color: palette.textPrimary,
                              ),
                            ),
                            subtitle: Text(
                              app.packageName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: palette.textMuted,
                              ),
                            ),
                            onChanged: (checked) {
                              final nextSet = Set<String>.from(config.packages);
                              if (checked == true) {
                                nextSet.add(app.packageName);
                              } else {
                                nextSet.remove(app.packageName);
                              }
                              focus.updateShieldConfig(
                                config.copyWith(packages: nextSet),
                              );
                            },
                          ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.granted,
    required this.grantLabel,
    required this.grantedLabel,
    required this.onGrant,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool granted;
  final String grantLabel;
  final String grantedLabel;
  final VoidCallback onGrant;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: shape.cardDecoration(palette, showShadow: false),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: granted ? const Color(0xFF10B981) : palette.textMuted,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: palette.textPrimary,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 11.5, color: palette.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (granted)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFF10B981).withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                grantedLabel,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF10B981),
                ),
              ),
            )
          else
            FilledButton.tonal(
              onPressed: onGrant,
              style: FilledButton.styleFrom(
                visualDensity: VisualDensity.compact,
              ),
              child: Text(grantLabel),
            ),
        ],
      ),
    );
  }
}

class _ModeOption extends StatelessWidget {
  const _ModeOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: selected ? palette.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? palette.onAccent : palette.textSecondary,
          ),
        ),
      ),
    );
  }
}
