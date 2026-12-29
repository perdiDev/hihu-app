import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

/// Stepped/notched 8-bit pixel rectangle border with crisp right-angle corners
/// and zero smooth curves.
class PixelCornerBorder extends OutlinedBorder {
  const PixelCornerBorder({
    this.step = 4.0,
    super.side = BorderSide.none,
  });

  final double step;

  Path _buildPath(Rect rect) {
    final s = step.clamp(0.0, math.min(rect.width, rect.height) / 3);
    return Path()
      ..moveTo(rect.left + s, rect.top)
      ..lineTo(rect.right - s, rect.top)
      ..lineTo(rect.right - s, rect.top + s)
      ..lineTo(rect.right, rect.top + s)
      ..lineTo(rect.right, rect.bottom - s)
      ..lineTo(rect.right - s, rect.bottom - s)
      ..lineTo(rect.right - s, rect.bottom)
      ..lineTo(rect.left + s, rect.bottom)
      ..lineTo(rect.left + s, rect.bottom - s)
      ..lineTo(rect.left, rect.bottom - s)
      ..lineTo(rect.left, rect.top + s)
      ..lineTo(rect.left + s, rect.top + s)
      ..close();
  }

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.strokeInset);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    return _buildPath(rect.deflate(side.width));
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    return _buildPath(rect);
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none || side.width <= 0) return;
    final path = _buildPath(rect.deflate(side.width / 2));
    final paint = side.toPaint()
      ..strokeJoin = StrokeJoin.miter
      ..strokeMiterLimit = 4;
    canvas.drawPath(path, paint);
  }

  @override
  ShapeBorder scale(double t) => PixelCornerBorder(
        step: step * t,
        side: side.scale(t),
      );

  @override
  OutlinedBorder copyWith({BorderSide? side, double? step}) {
    return PixelCornerBorder(
      step: step ?? this.step,
      side: side ?? this.side,
    );
  }

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) {
    if (a is PixelCornerBorder) {
      return PixelCornerBorder(
        step: a.step + (step - a.step) * t,
        side: BorderSide.lerp(a.side, side, t),
      );
    }
    return super.lerpFrom(a, t);
  }

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) {
    if (b is PixelCornerBorder) {
      return PixelCornerBorder(
        step: step + (b.step - step) * t,
        side: BorderSide.lerp(side, b.side, t),
      );
    }
    return super.lerpTo(b, t);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PixelCornerBorder &&
        other.step == step &&
        other.side == side;
  }

  @override
  int get hashCode => Object.hash(step, side);
}

/// Soft scalloped flower silhouette border used for Bloom's '+' button and FAB.
class ScallopedFlowerBorder extends OutlinedBorder {
  const ScallopedFlowerBorder({
    this.petals = 8,
    this.depth = 0.14,
    super.side = BorderSide.none,
  });

  final int petals;
  final double depth;

  Path _buildPath(Rect rect) {
    final center = rect.center;
    final outerR = math.min(rect.width, rect.height) / 2;
    final amp = outerR * depth;
    final baseR = outerR - amp * 0.5;
    final steps = petals * 12;
    final path = Path();
    for (var i = 0; i <= steps; i++) {
      final theta = (i / steps) * math.pi * 2 - math.pi / 2;
      final r = baseR + math.cos(theta * petals) * amp * 0.5;
      final p = Offset(
        center.dx + math.cos(theta) * r,
        center.dy + math.sin(theta) * r,
      );
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    return path;
  }

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.strokeInset);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _buildPath(rect.deflate(side.width));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _buildPath(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none || side.width <= 0) return;
    final path = _buildPath(rect.deflate(side.width / 2));
    canvas.drawPath(path, side.toPaint());
  }

  @override
  ShapeBorder scale(double t) => ScallopedFlowerBorder(
        petals: petals,
        depth: depth,
        side: side.scale(t),
      );

  @override
  OutlinedBorder copyWith({BorderSide? side, int? petals, double? depth}) {
    return ScallopedFlowerBorder(
      petals: petals ?? this.petals,
      depth: depth ?? this.depth,
      side: side ?? this.side,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ScallopedFlowerBorder &&
        other.petals == petals &&
        other.depth == depth &&
        other.side == side;
  }

  @override
  int get hashCode => Object.hash(petals, depth, side);
}

/// Delicate 5-petal sakura/daisy vector flower used as a peeking ornament
/// for the Bloom theme. All colors are derived from active theme tokens.
class BloomFlowerArt extends StatelessWidget {
  const BloomFlowerArt({
    super.key,
    required this.petalColor,
    required this.accentColor,
    required this.outlineColor,
    required this.centerColor,
    this.size = 28,
    this.showLeaf = true,
  });

  final Color petalColor;
  final Color accentColor;
  final Color outlineColor;
  final Color centerColor;
  final double size;
  final bool showLeaf;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _BloomFlowerArtPainter(
          petalColor: petalColor,
          accentColor: accentColor,
          outlineColor: outlineColor,
          centerColor: centerColor,
          showLeaf: showLeaf,
        ),
      ),
    );
  }
}

class _BloomFlowerArtPainter extends CustomPainter {
  const _BloomFlowerArtPainter({
    required this.petalColor,
    required this.accentColor,
    required this.outlineColor,
    required this.centerColor,
    required this.showLeaf,
  });

  final Color petalColor;
  final Color accentColor;
  final Color outlineColor;
  final Color centerColor;
  final bool showLeaf;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    final center = Offset(size.width / 2, size.height / 2);

    if (showLeaf) {
      final leafPaint = Paint()
        ..color = accentColor.withValues(alpha: 0.35)
        ..style = PaintingStyle.fill;
      final leafStroke = Paint()
        ..color = outlineColor.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.04).clamp(0.8, 1.4);

      void drawLeaf(double angle, double dist) {
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate(angle);
        final path = Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(s * 0.14, -dist * 0.55, 0, -dist)
          ..quadraticBezierTo(-s * 0.14, -dist * 0.55, 0, 0)
          ..close();
        canvas.drawPath(path, leafPaint);
        canvas.drawPath(path, leafStroke);
        canvas.restore();
      }

      drawLeaf(2.2, s * 0.48);
      drawLeaf(-2.35, s * 0.44);
    }

    final fillPaint = Paint()
      ..color = petalColor
      ..style = PaintingStyle.fill;
    final tintPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.28)
      ..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..color = outlineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = (s * 0.045).clamp(0.9, 1.6)
      ..strokeJoin = StrokeJoin.round;

    const petalCount = 5;
    final petalDist = s * 0.24;
    final petalR = s * 0.18;

    for (var i = 0; i < petalCount; i++) {
      final angle = -math.pi / 2 + i * (2 * math.pi / petalCount);
      final p = Offset(
        center.dx + math.cos(angle) * petalDist,
        center.dy + math.sin(angle) * petalDist,
      );
      canvas.drawCircle(p, petalR, fillPaint);
      canvas.drawCircle(p, petalR, tintPaint);
      canvas.drawCircle(p, petalR, strokePaint);
    }

    final centerFill = Paint()
      ..color = centerColor
      ..style = PaintingStyle.fill;
    final innerDot = Paint()
      ..color = accentColor
      ..style = PaintingStyle.fill;

    canvas.drawCircle(center, s * 0.15, centerFill);
    canvas.drawCircle(center, s * 0.15, strokePaint);
    canvas.drawCircle(center, s * 0.065, innerDot);
  }

  @override
  bool shouldRepaint(covariant _BloomFlowerArtPainter oldDelegate) {
    return oldDelegate.petalColor != petalColor ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.outlineColor != outlineColor ||
        oldDelegate.centerColor != centerColor ||
        oldDelegate.showLeaf != showLeaf;
  }
}

/// 5-petal flower checkbox for the Bloom theme.
class BloomFlowerCheck extends StatelessWidget {
  const BloomFlowerCheck({
    super.key,
    required this.checked,
    required this.ringColor,
    required this.fillColor,
    required this.centerColor,
    this.size = 20,
    this.strokeWidth = 1.5,
  });

  final bool checked;
  final Color ringColor;
  final Color fillColor;
  final Color centerColor;
  final double size;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _BloomFlowerCheckPainter(
          checked: checked,
          color: checked ? fillColor : ringColor,
          centerColor: centerColor,
          strokeWidth: strokeWidth,
        ),
      ),
    );
  }
}

class _BloomFlowerCheckPainter extends CustomPainter {
  const _BloomFlowerCheckPainter({
    required this.checked,
    required this.color,
    required this.centerColor,
    required this.strokeWidth,
  });

  final bool checked;
  final Color color;
  final Color centerColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    final center = Offset(size.width / 2, size.height / 2);
    const petalCount = 5;
    final outerR = s * 0.46;
    final innerR = s * 0.25;

    // Build a continuous 5-petal silhouette path so unchecked outlines look clean
    final path = Path();
    for (var i = 0; i < petalCount; i++) {
      final a0 = -math.pi / 2 + i * (2 * math.pi / petalCount);
      final aMid = a0 + math.pi / petalCount;
      final aNext = a0 + (2 * math.pi / petalCount);
      final pMid = Offset(
        center.dx + math.cos(aMid) * innerR,
        center.dy + math.sin(aMid) * innerR,
      );
      final pTip1 = Offset(
        center.dx + math.cos(a0 - 0.34) * outerR,
        center.dy + math.sin(a0 - 0.34) * outerR,
      );
      final pTip2 = Offset(
        center.dx + math.cos(a0 + 0.34) * outerR,
        center.dy + math.sin(a0 + 0.34) * outerR,
      );
      final pNextMid = Offset(
        center.dx + math.cos(aNext - math.pi / petalCount) * innerR,
        center.dy + math.sin(aNext - math.pi / petalCount) * innerR,
      );
      if (i == 0) {
        path.moveTo(pNextMid.dx, pNextMid.dy);
      }
      path.cubicTo(pTip1.dx, pTip1.dy, pTip2.dx, pTip2.dy, pMid.dx, pMid.dy);
    }
    path.close();

    final paint = Paint()
      ..color = color
      ..style = checked ? PaintingStyle.fill : PaintingStyle.stroke
      ..strokeWidth = (strokeWidth * 0.85).clamp(1.0, 2.0)
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, paint);

    if (checked) {
      canvas.drawCircle(
        center,
        s * 0.145,
        Paint()..color = centerColor,
      );
    } else {
      canvas.drawCircle(
        center,
        s * 0.10,
        Paint()
          ..color = color.withValues(alpha: 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = (strokeWidth * 0.65).clamp(0.8, 1.4),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BloomFlowerCheckPainter oldDelegate) {
    return oldDelegate.checked != checked ||
        oldDelegate.color != color ||
        oldDelegate.centerColor != centerColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

/// Minimalist botanical leaf checkbox for the Petal theme.
class PetalLeafCheck extends StatelessWidget {
  const PetalLeafCheck({
    super.key,
    required this.checked,
    required this.ringColor,
    required this.fillColor,
    required this.veinColor,
    this.size = 20,
    this.strokeWidth = 1.5,
  });

  final bool checked;
  final Color ringColor;
  final Color fillColor;
  final Color veinColor;
  final double size;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _PetalLeafCheckPainter(
          checked: checked,
          color: checked ? fillColor : ringColor,
          veinColor: veinColor,
          strokeWidth: strokeWidth,
        ),
      ),
    );
  }
}

class _PetalLeafCheckPainter extends CustomPainter {
  const _PetalLeafCheckPainter({
    required this.checked,
    required this.color,
    required this.veinColor,
    required this.strokeWidth,
  });

  final bool checked;
  final Color color;
  final Color veinColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final leaf = Path()
      ..moveTo(w * 0.16, h * 0.84)
      ..cubicTo(w * 0.10, h * 0.36, w * 0.42, h * 0.12, w * 0.86, h * 0.14)
      ..cubicTo(w * 0.88, h * 0.58, w * 0.64, h * 0.90, w * 0.16, h * 0.84)
      ..close();

    final paint = Paint()
      ..color = color
      ..style = checked ? PaintingStyle.fill : PaintingStyle.stroke
      ..strokeWidth = (strokeWidth * 0.9).clamp(1.0, 2.0)
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(leaf, paint);

    if (checked) {
      final vein = Paint()
        ..color = veinColor.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (w * 0.08).clamp(1.0, 1.8)
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(w * 0.24, h * 0.76),
        Offset(w * 0.68, h * 0.32),
        vein,
      );
    } else {
      final subtleVein = Paint()
        ..color = color.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (w * 0.055).clamp(0.75, 1.2)
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(w * 0.22, h * 0.78),
        Offset(w * 0.58, h * 0.42),
        subtleVein,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PetalLeafCheckPainter oldDelegate) {
    return oldDelegate.checked != checked ||
        oldDelegate.color != color ||
        oldDelegate.veinColor != veinColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

/// Paints a crisp 1px specular gradient border (brighter at top-left, softer at
/// bottom-right) around a rounded rectangle for the Frosted glass theme.
class SpecularBorderPainter extends CustomPainter {
  const SpecularBorderPainter({
    required this.radius,
    required this.strokeWidth,
    required this.highlightColor,
    required this.shadowEdgeColor,
  });

  final double radius;
  final double strokeWidth;
  final Color highlightColor;
  final Color shadowEdgeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(strokeWidth / 2),
      Radius.circular(radius),
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          highlightColor,
          shadowEdgeColor,
          highlightColor.withValues(alpha: highlightColor.a * 0.35),
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant SpecularBorderPainter oldDelegate) {
    return oldDelegate.radius != radius ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.highlightColor != highlightColor ||
        oldDelegate.shadowEdgeColor != shadowEdgeColor;
  }
}

/// Shared helper to shift a color's lightness slightly for dynamic Neumorphism
/// highlights/shadows while preserving hue and respecting user overrides.
Color shiftColorLightness(Color color, double delta) {
  final hsl = HSLColor.fromColor(color);
  final nextLightness = (hsl.lightness + delta).clamp(0.0, 1.0);
  return hsl.withLightness(nextLightness).toColor();
}

/// Crisp 4-point cosmic sparkle star checkmark used by the Aurora theme.
class AuroraStarCheck extends StatelessWidget {
  const AuroraStarCheck({
    super.key,
    required this.checked,
    required this.ringColor,
    required this.fillColor,
    this.size = 20,
    this.strokeWidth = 1.6,
  });

  final bool checked;
  final Color ringColor;
  final Color fillColor;
  final double size;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _AuroraStarPainter(
          checked: checked,
          color: checked ? fillColor : ringColor,
          strokeWidth: strokeWidth,
        ),
      ),
    );
  }
}

class _AuroraStarPainter extends CustomPainter {
  const _AuroraStarPainter({
    required this.checked,
    required this.color,
    required this.strokeWidth,
  });

  final bool checked;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = math.min(size.width, size.height) * 0.45;
    final inner = r * 0.28;

    final star = Path()
      ..moveTo(cx, cy - r)
      ..quadraticBezierTo(cx, cy - inner, cx + r, cy)
      ..quadraticBezierTo(cx, cy + inner, cx, cy + r)
      ..quadraticBezierTo(cx, cy + inner, cx - r, cy)
      ..quadraticBezierTo(cx, cy - inner, cx, cy - r)
      ..close();

    if (checked) {
      canvas.drawPath(
        star,
        Paint()
          ..color = color.withValues(alpha: 0.30)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0),
      );
      canvas.drawPath(star, Paint()..color = color);
      canvas.drawCircle(
        Offset(cx, cy),
        r * 0.22,
        Paint()..color = Colors.white.withValues(alpha: 0.85),
      );
    } else {
      canvas.drawPath(
        star,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth * 0.9
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AuroraStarPainter oldDelegate) {
    return oldDelegate.checked != checked ||
        oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
