import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import '../providers/tasks_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/misa_mascot.dart';

class AuthScreen extends StatelessWidget {
  const AuthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    final controller = context.watch<TasksController>();

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(child: _BrandMark()),
                      MisaMascot(
                        size: 96,
                        pose: MisaPose.standing,
                        expression: MisaExpression.happy,
                        animation: MisaAnimation.wave,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.authHeadline,
                    style: theme.textTheme.headlineLarge,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.authSubtitle,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: palette.textSecondary,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 28),
                  _PreviewTeaser(palette: palette),
                  const SizedBox(height: 28),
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
                    height: 50,
                    child: FilledButton(
                      onPressed: controller.isLoading
                          ? null
                          : () => controller.signIn(),
                      child: controller.isLoading
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: palette.textMuted,
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(LucideIcons.circleUser, size: 19),
                                const SizedBox(width: 10),
                                Text(l10n.authContinueWithGoogle),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: OutlinedButton.icon(
                      onPressed: controller.isLoading
                          ? null
                          : () => controller.continueAsGuest(),
                      icon: const Icon(LucideIcons.circleCheck, size: 18),
                      label: Text(l10n.authContinueLocal),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Center(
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
          ),
        ),
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            gradient: const RadialGradient(
              center: Alignment(-0.45, -0.6),
              radius: 1.5,
              colors: [
                Color(0xFF202532),
                Color(0xFF13151B),
                Color(0xFF0D0E12),
              ],
            ),
            border: Border.all(
              color: palette.isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.black.withValues(alpha: 0.08),
            ),
          ),
          child: CustomPaint(
            painter: _HihuuMarkPainter(accentColor: palette.accent),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          'hihuu',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
              ),
        ),
        Container(
          width: 6,
          height: 6,
          margin: const EdgeInsets.only(left: 4, top: 2),
          decoration: BoxDecoration(
            color: palette.accent,
            shape: BoxShape.circle,
          ),
        ),
      ],
    );
  }
}

class _HihuuMarkPainter extends CustomPainter {
  const _HihuuMarkPainter({required this.accentColor});

  final Color accentColor;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 108;
    final strokePaint = Paint()
      ..color = const Color(0xFFF5F6FA)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11 * scale
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawLine(
      Offset(39.5 * scale, 32.5 * scale),
      Offset(39.5 * scale, 75.5 * scale),
      strokePaint,
    );

    final archPath = Path()
      ..moveTo(39.5 * scale, 60 * scale)
      ..arcToPoint(
        Offset(67.5 * scale, 60 * scale),
        radius: Radius.circular(14 * scale),
        clockwise: true,
      )
      ..lineTo(67.5 * scale, 75.5 * scale);
    canvas.drawPath(archPath, strokePaint);

    final dotPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
      Offset(67.5 * scale, 34.5 * scale),
      6.4 * scale,
      dotPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _HihuuMarkPainter oldDelegate) =>
      oldDelegate.accentColor != accentColor;
}

class _PreviewTeaser extends StatelessWidget {
  const _PreviewTeaser({required this.palette});

  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: context.shape.cardDecoration(palette),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: palette.accent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                l10n.dateToday,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: palette.textPrimary,
                    ),
              ),
              const Spacer(),
              Text(
                '3',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: palette.textMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(color: palette.hairline),
          const SizedBox(height: 10),
          _TeaserRow(
            palette: palette,
            title: l10n.authTeaserTask1,
            meta: l10n.dateToday,
            ringColor: const Color(0xFFD14343),
          ),
          const SizedBox(height: 10),
          _TeaserRow(
            palette: palette,
            title: l10n.authTeaserTask2,
            meta: l10n.authTeaserDayThu,
            ringColor: palette.textMuted,
          ),
          const SizedBox(height: 10),
          _TeaserRow(
            palette: palette,
            title: l10n.authTeaserTask3,
            done: true,
            ringColor: palette.accent,
          ),
        ],
      ),
    );
  }
}

class _TeaserRow extends StatelessWidget {
  const _TeaserRow({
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
          width: 17,
          height: 17,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done ? palette.accent : Colors.transparent,
            border: Border.all(
              color: done ? palette.accent : ringColor,
              width: 1.6,
            ),
          ),
          child: done
              ? Icon(LucideIcons.check, size: 11, color: palette.onAccent)
              : null,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: done ? palette.textMuted : palette.textPrimary,
                  decoration: done ? TextDecoration.lineThrough : null,
                ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (meta != null)
          Text(
            meta!,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 11.5,
                  color: palette.textMuted,
                ),
          ),
      ],
    );
  }
}
