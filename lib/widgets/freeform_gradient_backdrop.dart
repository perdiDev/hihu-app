import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Soft, GPU-friendly freeform/mesh-style ambient gradient backdrop.
///
/// Renders layered asymmetric radial blobs with smooth multi-stop falloff
/// rather than expensive real-time [BackdropFilter] blurs so it stays crisp
/// and fluid on cards and calendar headers in both light and dark themes.
class FreeformGradientBackdrop extends StatelessWidget {
  const FreeformGradientBackdrop({
    super.key,
    required this.child,
    this.primaryColor,
    this.secondaryColor,
    this.tertiaryColor,
    this.borderRadius,
    this.intensity = 1.0,
    this.animate = false,
  });

  final Widget child;
  final Color? primaryColor;
  final Color? secondaryColor;
  final Color? tertiaryColor;
  final BorderRadius? borderRadius;

  /// Multiplier for blob opacity (`0.0` to `1.5`). Keep around `0.85–1.1`
  /// so foreground text keeps strong WCAG contrast.
  final double intensity;

  /// Optional gentle ambient breathing (off by default to stay calm and save battery).
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cs = theme.colorScheme;

    final primary = primaryColor ?? cs.primary;
    final secondary = secondaryColor ??
        Color.lerp(primary, isDark ? const Color(0xFF38BDF8) : const Color(0xFF60A5FA), 0.58) ??
        primary;
    final tertiary = tertiaryColor ??
        Color.lerp(primary, isDark ? const Color(0xFFC084FC) : const Color(0xFFF472B6), 0.52) ??
        primary;

    final painter = _FreeformMeshPainter(
      primary: primary,
      secondary: secondary,
      tertiary: tertiary,
      isDark: isDark,
      intensity: intensity.clamp(0.0, 1.5),
    );

    final content = Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(painter: painter),
            ),
          ),
        ),
        child,
      ],
    );

    if (borderRadius != null) {
      return ClipRRect(
        borderRadius: borderRadius!,
        child: content,
      );
    }
    return content;
  }
}

class _FreeformMeshPainter extends CustomPainter {
  const _FreeformMeshPainter({
    required this.primary,
    required this.secondary,
    required this.tertiary,
    required this.isDark,
    required this.intensity,
  });

  final Color primary;
  final Color secondary;
  final Color tertiary;
  final bool isDark;
  final double intensity;

  void _paintBlob(
    Canvas canvas,
    Size size, {
    required Offset centerFactor,
    required double radiusFactor,
    required Color color,
    required double alpha,
    double aspectX = 1.15,
    double aspectY = 0.9,
  }) {
    final baseRadius = math.max(size.width, size.height) * radiusFactor;
    if (baseRadius <= 0 || alpha <= 0) return;

    final center = Offset(
      size.width * centerFactor.dx,
      size.height * centerFactor.dy,
    );

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(aspectX, aspectY);

    final rect = Rect.fromCircle(center: Offset.zero, radius: baseRadius);
    final shader = RadialGradient(
      colors: [
        color.withValues(alpha: alpha),
        color.withValues(alpha: alpha * 0.52),
        color.withValues(alpha: alpha * 0.16),
        color.withValues(alpha: 0.0),
      ],
      stops: const [0.0, 0.36, 0.72, 1.0],
    ).createShader(rect);

    final paint = Paint()
      ..shader = shader
      ..isAntiAlias = true;

    canvas.drawCircle(Offset.zero, baseRadius, paint);
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    // Keep opacity very subtle and translucent so the ambient tint adds depth
    // without competing with foreground content in either theme.
    final baseAlpha = (isDark ? 0.08 : 0.05) * intensity;

    _paintBlob(
      canvas,
      size,
      centerFactor: const Offset(0.08, -0.05),
      radiusFactor: 0.68,
      color: primary,
      alpha: baseAlpha,
      aspectX: 1.25,
      aspectY: 0.85,
    );

    _paintBlob(
      canvas,
      size,
      centerFactor: const Offset(0.92, 0.12),
      radiusFactor: 0.56,
      color: secondary,
      alpha: baseAlpha * 0.82,
      aspectX: 1.1,
      aspectY: 0.95,
    );

    _paintBlob(
      canvas,
      size,
      centerFactor: const Offset(0.55, 1.08),
      radiusFactor: 0.62,
      color: tertiary,
      alpha: baseAlpha * 0.65,
      aspectX: 1.35,
      aspectY: 0.75,
    );
  }

  @override
  bool shouldRepaint(covariant _FreeformMeshPainter oldDelegate) {
    return oldDelegate.primary != primary ||
        oldDelegate.secondary != secondary ||
        oldDelegate.tertiary != tertiary ||
        oldDelegate.isDark != isDark ||
        oldDelegate.intensity != intensity;
  }
}
