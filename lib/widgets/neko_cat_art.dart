import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

/// Cute chibi peeking kitten drawn as crisp vector art so it scales cleanly
/// at any DPI and automatically adapts to light/dark modes and custom colors.
class NekoPeekingCat extends StatelessWidget {
  const NekoPeekingCat({
    super.key,
    required this.furColor,
    required this.outlineColor,
    required this.accentColor,
    this.width = 56,
    this.showPaws = true,
    this.happyEyes = false,
  });

  final Color furColor;
  final Color outlineColor;
  final Color accentColor;
  final double width;
  final bool showPaws;
  final bool happyEyes;

  @override
  Widget build(BuildContext context) {
    final height = width * 0.74;
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _NekoPeekingCatPainter(
          furColor: furColor,
          outlineColor: outlineColor,
          accentColor: accentColor,
          showPaws: showPaws,
          happyEyes: happyEyes,
        ),
      ),
    );
  }
}

class _NekoPeekingCatPainter extends CustomPainter {
  const _NekoPeekingCatPainter({
    required this.furColor,
    required this.outlineColor,
    required this.accentColor,
    required this.showPaws,
    required this.happyEyes,
  });

  final Color furColor;
  final Color outlineColor;
  final Color accentColor;
  final bool showPaws;
  final bool happyEyes;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final strokeW = (w * 0.042).clamp(1.1, 2.6);

    final furPaint = Paint()
      ..color = furColor
      ..style = PaintingStyle.fill;

    final outlinePaint = Paint()
      ..color = outlineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final earInnerPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.45)
      ..style = PaintingStyle.fill;

    final stripePaint = Paint()
      ..color = accentColor.withValues(alpha: 0.72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.036).clamp(1.0, 2.2)
      ..strokeCap = StrokeCap.round;

    // 1. Left & right pointed ears + rounded head silhouette
    final headPath = Path()
      ..moveTo(w * 0.14, h * 0.88)
      ..quadraticBezierTo(w * 0.10, h * 0.54, w * 0.21, h * 0.36)
      // Left ear
      ..quadraticBezierTo(w * 0.18, h * 0.10, w * 0.25, h * 0.07)
      ..quadraticBezierTo(w * 0.33, h * 0.06, w * 0.40, h * 0.25)
      // Top forehead curve
      ..quadraticBezierTo(w * 0.50, h * 0.20, w * 0.60, h * 0.25)
      // Right ear
      ..quadraticBezierTo(w * 0.67, h * 0.06, w * 0.75, h * 0.07)
      ..quadraticBezierTo(w * 0.82, h * 0.10, w * 0.79, h * 0.36)
      ..quadraticBezierTo(w * 0.90, h * 0.54, w * 0.86, h * 0.88)
      ..close();

    canvas.drawPath(headPath, furPaint);
    canvas.drawPath(headPath, outlinePaint);

    // 2. Soft tinted inner ears
    final leftEarInner = Path()
      ..moveTo(w * 0.25, h * 0.31)
      ..quadraticBezierTo(w * 0.23, h * 0.16, w * 0.27, h * 0.14)
      ..quadraticBezierTo(w * 0.31, h * 0.14, w * 0.36, h * 0.28)
      ..close();
    final rightEarInner = Path()
      ..moveTo(w * 0.75, h * 0.31)
      ..quadraticBezierTo(w * 0.77, h * 0.16, w * 0.73, h * 0.14)
      ..quadraticBezierTo(w * 0.69, h * 0.14, w * 0.64, h * 0.28)
      ..close();
    canvas.drawPath(leftEarInner, earInnerPaint);
    canvas.drawPath(rightEarInner, earInnerPaint);

    // 3. Cute forehead tabby stripes
    canvas.drawLine(
      Offset(w * 0.50, h * 0.24),
      Offset(w * 0.50, h * 0.36),
      stripePaint,
    );
    canvas.drawLine(
      Offset(w * 0.43, h * 0.26),
      Offset(w * 0.44, h * 0.34),
      stripePaint,
    );
    canvas.drawLine(
      Offset(w * 0.57, h * 0.26),
      Offset(w * 0.56, h * 0.34),
      stripePaint,
    );

    // 4. Rosy blush cheeks
    final blushPaint = Paint()
      ..color = const Color(0xFFFF8FAB).withValues(alpha: 0.42)
      ..style = PaintingStyle.fill;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.28, h * 0.66),
        width: w * 0.14,
        height: h * 0.11,
      ),
      blushPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.72, h * 0.66),
        width: w * 0.14,
        height: h * 0.11,
      ),
      blushPaint,
    );

    // 5. Eyes (glossy with sparkle, or happy ^ ^ arcs)
    final eyeColor = outlineColor;
    if (happyEyes) {
      final eyeArcPaint = Paint()
        ..color = eyeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = (w * 0.044).clamp(1.1, 2.5)
        ..strokeCap = StrokeCap.round;

      final leftEye = Path()
        ..moveTo(w * 0.30, h * 0.56)
        ..quadraticBezierTo(w * 0.355, h * 0.46, w * 0.41, h * 0.56);
      final rightEye = Path()
        ..moveTo(w * 0.59, h * 0.56)
        ..quadraticBezierTo(w * 0.645, h * 0.46, w * 0.70, h * 0.56);
      canvas.drawPath(leftEye, eyeArcPaint);
      canvas.drawPath(rightEye, eyeArcPaint);
    } else {
      final eyePaint = Paint()
        ..color = eyeColor
        ..style = PaintingStyle.fill;
      final sparklePaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill;

      final eyeRadius = w * 0.056;
      final leftCenter = Offset(w * 0.355, h * 0.55);
      final rightCenter = Offset(w * 0.645, h * 0.55);

      canvas.drawCircle(leftCenter, eyeRadius, eyePaint);
      canvas.drawCircle(rightCenter, eyeRadius, eyePaint);

      // Sparkle highlights
      canvas.drawCircle(
        Offset(leftCenter.dx - eyeRadius * 0.28, leftCenter.dy - eyeRadius * 0.30),
        eyeRadius * 0.36,
        sparklePaint,
      );
      canvas.drawCircle(
        Offset(rightCenter.dx - eyeRadius * 0.28, rightCenter.dy - eyeRadius * 0.30),
        eyeRadius * 0.36,
        sparklePaint,
      );
    }

    // 6. Tiny cute nose & smiling "w" mouth
    final nosePaint = Paint()
      ..color = const Color(0xFFFF7A9A)
      ..style = PaintingStyle.fill;
    final nosePath = Path()
      ..moveTo(w * 0.50, h * 0.64)
      ..lineTo(w * 0.468, h * 0.59)
      ..quadraticBezierTo(w * 0.50, h * 0.575, w * 0.532, h * 0.59)
      ..close();
    canvas.drawPath(nosePath, nosePaint);

    final mouthPaint = Paint()
      ..color = outlineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.032).clamp(0.9, 1.9)
      ..strokeCap = StrokeCap.round;

    final mouthPath = Path()
      ..moveTo(w * 0.425, h * 0.665)
      ..quadraticBezierTo(w * 0.462, h * 0.72, w * 0.50, h * 0.655)
      ..quadraticBezierTo(w * 0.538, h * 0.72, w * 0.575, h * 0.665);
    canvas.drawPath(mouthPath, mouthPaint);

    // 7. Delicate whiskers
    final whiskerPaint = Paint()
      ..color = outlineColor.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.022).clamp(0.75, 1.35)
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(w * 0.16, h * 0.58),
      Offset(w * 0.03, h * 0.54),
      whiskerPaint,
    );
    canvas.drawLine(
      Offset(w * 0.15, h * 0.66),
      Offset(w * 0.02, h * 0.68),
      whiskerPaint,
    );
    canvas.drawLine(
      Offset(w * 0.84, h * 0.58),
      Offset(w * 0.97, h * 0.54),
      whiskerPaint,
    );
    canvas.drawLine(
      Offset(w * 0.85, h * 0.66),
      Offset(w * 0.98, h * 0.68),
      whiskerPaint,
    );

    // 8. Cute resting paws peeking over the bottom edge
    if (showPaws) {
      final pawW = w * 0.19;
      final pawH = h * 0.22;
      final leftPaw = Rect.fromCenter(
        center: Offset(w * 0.29, h * 0.87),
        width: pawW,
        height: pawH,
      );
      final rightPaw = Rect.fromCenter(
        center: Offset(w * 0.71, h * 0.87),
        width: pawW,
        height: pawH,
      );
      final pawRadius = Radius.circular(pawH * 0.5);

      canvas.drawRRect(RRect.fromRectAndRadius(leftPaw, pawRadius), furPaint);
      canvas.drawRRect(RRect.fromRectAndRadius(leftPaw, pawRadius), outlinePaint);
      canvas.drawRRect(RRect.fromRectAndRadius(rightPaw, pawRadius), furPaint);
      canvas.drawRRect(RRect.fromRectAndRadius(rightPaw, pawRadius), outlinePaint);

      // Tiny toe divider lines
      canvas.drawLine(
        Offset(leftPaw.center.dx - pawW * 0.16, leftPaw.top + pawH * 0.35),
        Offset(leftPaw.center.dx - pawW * 0.16, leftPaw.bottom - pawH * 0.22),
        whiskerPaint,
      );
      canvas.drawLine(
        Offset(leftPaw.center.dx + pawW * 0.16, leftPaw.top + pawH * 0.35),
        Offset(leftPaw.center.dx + pawW * 0.16, leftPaw.bottom - pawH * 0.22),
        whiskerPaint,
      );
      canvas.drawLine(
        Offset(rightPaw.center.dx - pawW * 0.16, rightPaw.top + pawH * 0.35),
        Offset(rightPaw.center.dx - pawW * 0.16, rightPaw.bottom - pawH * 0.22),
        whiskerPaint,
      );
      canvas.drawLine(
        Offset(rightPaw.center.dx + pawW * 0.16, rightPaw.top + pawH * 0.35),
        Offset(rightPaw.center.dx + pawW * 0.16, rightPaw.bottom - pawH * 0.22),
        whiskerPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _NekoPeekingCatPainter oldDelegate) {
    return oldDelegate.furColor != furColor ||
        oldDelegate.outlineColor != outlineColor ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.showPaws != showPaws ||
        oldDelegate.happyEyes != happyEyes;
  }
}

/// Cute crisp cat paw print used as the task checkbox in the Neko theme.
class NekoPawPrint extends StatelessWidget {
  const NekoPawPrint({
    super.key,
    required this.checked,
    required this.ringColor,
    required this.fillColor,
    this.size = 20,
    this.strokeWidth = 1.5,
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
        painter: _NekoPawPainter(
          checked: checked,
          color: checked ? fillColor : ringColor,
          strokeWidth: strokeWidth,
        ),
      ),
    );
  }
}

class _NekoPawPainter extends CustomPainter {
  const _NekoPawPainter({
    required this.checked,
    required this.color,
    required this.strokeWidth,
  });

  final bool checked;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final paint = Paint()
      ..color = checked ? color : color.withValues(alpha: 0.78)
      ..style = checked ? PaintingStyle.fill : PaintingStyle.stroke
      ..strokeWidth = (strokeWidth * 0.72).clamp(0.9, 1.8)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // 4 cute toe beans arranged in an arc
    void drawToe(double cx, double cy, double rx, double ry, double angle) {
      canvas.save();
      canvas.translate(w * cx, h * cy);
      canvas.rotate(angle);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: w * rx, height: h * ry),
        paint,
      );
      canvas.restore();
    }

    drawToe(0.18, 0.44, 0.19, 0.24, -0.45);
    drawToe(0.38, 0.24, 0.19, 0.26, -0.14);
    drawToe(0.62, 0.24, 0.19, 0.26, 0.14);
    drawToe(0.82, 0.44, 0.19, 0.24, 0.45);

    // Main cushion pad
    final pad = Path()
      ..moveTo(w * 0.50, h * 0.48)
      ..cubicTo(w * 0.68, h * 0.48, w * 0.78, h * 0.66, w * 0.73, h * 0.80)
      ..cubicTo(w * 0.69, h * 0.90, w * 0.58, h * 0.86, w * 0.50, h * 0.82)
      ..cubicTo(w * 0.42, h * 0.86, w * 0.31, h * 0.90, w * 0.27, h * 0.80)
      ..cubicTo(w * 0.22, h * 0.66, w * 0.32, h * 0.48, w * 0.50, h * 0.48)
      ..close();

    canvas.drawPath(pad, paint);

    // Tiny glossy highlight dot on checked main pad
    if (checked) {
      final highlight = Paint()
        ..color = Colors.white.withValues(alpha: 0.45)
        ..style = PaintingStyle.fill;
      canvas.save();
      canvas.translate(w * 0.43, h * 0.63);
      canvas.rotate(-math.pi / 6);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: w * 0.12, height: h * 0.08),
        highlight,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _NekoPawPainter oldDelegate) {
    return oldDelegate.checked != checked ||
        oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
