import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../providers/tasks_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/misa_mascot.dart';
import '../widgets/workspace_stack_preview.dart';

class AuthScreen extends StatelessWidget {
  const AuthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    final controller = context.watch<TasksController>();

    return Scaffold(
      backgroundColor: palette.canvas,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Quiet brand wordmark
                  _BrandWordmark(palette: palette),
                  const SizedBox(height: 44),
                  // Hero headline with Misa peeking playfully from above
                  Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.topLeft,
                    children: [
                      const Positioned(
                        top: -54,
                        left: -4,
                        child: IgnorePointer(
                          child: MisaMascot(
                            size: 80,
                            pose: MisaPose.peeking,
                            expression: MisaExpression.happy,
                            animation: MisaAnimation.wave,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(
                          l10n.authHeadline,
                          style: theme.textTheme.headlineLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.8,
                            height: 1.12,
                            color: palette.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.authSubtitle,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: palette.textSecondary,
                      height: 1.48,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const WorkspaceStackPreview(),
                  const SizedBox(height: 26),
                  if (controller.errorMessage != null) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: context.shape.cardDecoration(
                        palette,
                        radiusOverride: context.shape.cardRadius.clamp(4, 14),
                        colorOverride: palette.dangerSurface,
                        borderColorOverride:
                            palette.danger.withValues(alpha: 0.25),
                        showShadow: false,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            LucideIcons.circleAlert,
                            size: 18,
                            color: palette.danger,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              controller.errorMessage!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: palette.danger,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      onPressed: controller.isLoading
                          ? null
                          : () => controller.signIn(),
                      style: FilledButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: controller.isLoading
                          ? const _HihuuLoadingDots()
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(LucideIcons.circleUser, size: 19),
                                const SizedBox(width: 10),
                                Text(
                                  l10n.authContinueWithGoogle,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _LocalModeButton(
                    label: l10n.authContinueLocal,
                    badge: l10n.authContinueLocalBadge,
                    enabled: !controller.isLoading,
                    onTap: () => controller.continueAsGuest(),
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          LucideIcons.shieldCheck,
                          size: 13.5,
                          color: palette.textMuted,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            l10n.authPrivacyNote,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 12,
                              color: palette.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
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

class _BrandWordmark extends StatelessWidget {
  const _BrandWordmark({required this.palette});

  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: palette.accent,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 7),
        Text(
          'hihuu',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                color: palette.textPrimary,
              ),
        ),
      ],
    );
  }
}

class _LocalModeButton extends StatelessWidget {
  const _LocalModeButton({
    required this.label,
    required this.badge,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final String badge;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(14);

    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: Material(
        color: palette.surfaceSubtle,
        borderRadius: radius,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: radius,
          child: Container(
            width: double.infinity,
            height: 50,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: palette.hairline),
            ),
            child: Row(
              children: [
                Icon(
                  LucideIcons.smartphone,
                  size: 17,
                  color: palette.textSecondary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: palette.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: palette.accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badge,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: palette.accent,
                      letterSpacing: 0.1,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HihuuLoadingDots extends StatefulWidget {
  const _HihuuLoadingDots();

  @override
  State<_HihuuLoadingDots> createState() => _HihuuLoadingDotsState();
}

class _HihuuLoadingDotsState extends State<_HihuuLoadingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final style = TextStyle(
      fontWeight: FontWeight.w700,
      color: palette.textMuted,
      letterSpacing: -0.2,
    );

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final step = (_controller.value * 4).floor();
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('hihuu', style: style),
            for (var i = 1; i <= 3; i++)
              Opacity(
                opacity: step >= i ? 1.0 : 0.2,
                child: Text('.', style: style),
              ),
          ],
        );
      },
    );
  }
}
