import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

/// Facial expression presets for the Hihuu Dino mascot, inspired by the
/// official Dino icon set (sparkling happy, playful tongue-out, winking,
/// sleepy, thinking/curious, etc.).
enum DinoExpression {
  /// Big sparkling eyes + joyful open smile (dino_senang_berbinar).
  happy,

  /// Big sparkling eyes + cute tongue sticking out (dino_melet_berbinar).
  playful,

  /// Left eye winking + open happy smile (dino_kedip).
  wink,

  /// Calm closed `u u` eyes + gentle smile (dino_tidur).
  sleepy,

  /// Big sparkling eyes + subtle raised brows & curious mouth (dino_berpikir).
  curious,

  /// Crisp determined sparkling eyes + confident smile.
  focused,

  /// Gentle happy `^ ^` eyes + open smile.
  cheerful,
}

/// Full-body 3D-shaded vector illustration of the official Hihuu Dino mascot:
/// chubby vibrant green dino with creamy white belly, red-and-white striped
/// party hat with 3-strand orange tassel, 4 colorful rounded dorsal spikes
/// (red, yellow, light pink, hot pink), sparkling eyes, and rosy pink cheeks.
class DinoCharacterArt extends StatelessWidget {
  const DinoCharacterArt({
    super.key,
    this.size = 64,
    this.expression = DinoExpression.happy,
    this.showFlair = false,
  });

  final double size;
  final DinoExpression expression;
  final bool showFlair;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _DinoCharacterPainter(
          expression: expression,
          showFlair: showFlair,
        ),
      ),
    );
  }
}

/// Upper-body peeking version of the Hihuu Dino mascot designed to sit cleanly
/// on top of the floating navigation bar or beside the Home header title.
class DinoPeekingArt extends StatelessWidget {
  const DinoPeekingArt({
    super.key,
    this.width = 52,
    this.showHands = true,
    this.expression = DinoExpression.happy,
  });

  final double width;
  final bool showHands;
  final DinoExpression expression;

  @override
  Widget build(BuildContext context) {
    final height = width * (showHands ? 0.88 : 0.84);
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _DinoPeekingPainter(
          showHands: showHands,
          expression: expression,
        ),
      ),
    );
  }
}

/// Cute 3-toed dinosaur footprint used as the task checkbox in the Dino theme.
class DinoFootprintCheck extends StatelessWidget {
  const DinoFootprintCheck({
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
        painter: _DinoFootprintPainter(
          checked: checked,
          color: checked ? fillColor : ringColor,
          strokeWidth: strokeWidth,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Shared Dino painting primitives (faithful to the official Dino JPEG set)
// ---------------------------------------------------------------------------

void _drawPartyHat(
  Canvas canvas, {
  required double tipX,
  required double tipY,
  required double baseLeftX,
  required double baseRightX,
  required double baseY,
  required double scale,
}) {
  final hatPath = Path()
    ..moveTo(tipX, tipY)
    ..quadraticBezierTo(
      (tipX + baseRightX) * 0.5 + scale * 0.008,
      (tipY + baseY) * 0.5,
      baseRightX,
      baseY,
    )
    ..quadraticBezierTo(
      (baseLeftX + baseRightX) * 0.5,
      baseY - scale * 0.024,
      baseLeftX,
      baseY,
    )
    ..quadraticBezierTo(
      (tipX + baseLeftX) * 0.5 - scale * 0.008,
      (tipY + baseY) * 0.5,
      tipX,
      tipY,
    )
    ..close();

  final hatBounds = hatPath.getBounds();

  // Clip to cone and draw alternating red & white curved stripes
  canvas.save();
  canvas.clipPath(hatPath);

  // Base white fill
  canvas.drawRect(
    hatBounds,
    Paint()..color = const Color(0xFFFFFFFF),
  );

  // Horizontal curved red stripes (matching the 4 red bands in the JPEG)
  final redPaint = Paint()..color = const Color(0xFFE8261E);
  final h = hatBounds.height;
  const stripeBands = [
    (0.00, 0.14),
    (0.24, 0.42),
    (0.56, 0.74),
    (0.86, 1.04),
  ];
  for (final (topFrac, botFrac) in stripeBands) {
    final yTop = hatBounds.top + h * topFrac;
    final yBot = hatBounds.top + h * botFrac;
    final curve = scale * 0.024;
    final stripe = Path()
      ..moveTo(hatBounds.left - 4, yTop)
      ..quadraticBezierTo(
        hatBounds.center.dx,
        yTop - curve,
        hatBounds.right + 4,
        yTop,
      )
      ..lineTo(hatBounds.right + 4, yBot)
      ..quadraticBezierTo(
        hatBounds.center.dx,
        yBot - curve,
        hatBounds.left - 4,
        yBot,
      )
      ..close();
    canvas.drawPath(stripe, redPaint);
  }

  // Soft 3D cylindrical shading across the cone (bright left, warm shade right)
  final shadePaint = Paint()
    ..shader = LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: [
        Colors.white.withValues(alpha: 0.22),
        Colors.transparent,
        Colors.black.withValues(alpha: 0.22),
      ],
      stops: const [0.0, 0.48, 1.0],
    ).createShader(hatBounds);
  canvas.drawRect(hatBounds, shadePaint);
  canvas.restore();

  // Signature 3-strand orange tassel drooping from the tip to the left
  final tasselBase = Offset(tipX, tipY + scale * 0.006);
  final strandWidth = (scale * 0.028).clamp(1.2, 4.2);

  void drawStrand(Offset ctrl, Offset end, Color startColor, Color endColor) {
    final p = Path()
      ..moveTo(tasselBase.dx, tasselBase.dy)
      ..quadraticBezierTo(ctrl.dx, ctrl.dy, end.dx, end.dy);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strandWidth
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [startColor, endColor],
      ).createShader(Rect.fromPoints(tasselBase, end).inflate(strandWidth));
    canvas.drawPath(p, paint);
  }

  // Top-left strand
  drawStrand(
    Offset(tipX - scale * 0.06, tipY - scale * 0.004),
    Offset(tipX - scale * 0.115, tipY + scale * 0.036),
    const Color(0xFFFF6E1A),
    const Color(0xFFFFA524),
  );
  // Middle-left strand
  drawStrand(
    Offset(tipX - scale * 0.055, tipY + scale * 0.026),
    Offset(tipX - scale * 0.110, tipY + scale * 0.088),
    const Color(0xFFFF6514),
    const Color(0xFFFF981A),
  );
  // Lower-left strand
  drawStrand(
    Offset(tipX - scale * 0.032, tipY + scale * 0.044),
    Offset(tipX - scale * 0.066, tipY + scale * 0.106),
    const Color(0xFFFF5E10),
    const Color(0xFFFF9218),
  );

  // Small rounded orange knot right at the tip
  canvas.drawCircle(
    Offset(tipX - scale * 0.006, tipY + scale * 0.006),
    strandWidth * 0.62,
    Paint()..color = const Color(0xFFFF6818),
  );
}

void _drawDorsalSpikes(
  Canvas canvas,
  List<({Offset center, double radius, Color light, Color mid, Color dark})>
      spikes,
) {
  for (final s in spikes) {
    final rect = Rect.fromCircle(center: s.center, radius: s.radius);
    final fill = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.38, -0.42),
        radius: 1.05,
        colors: [s.light, s.mid, s.dark],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(rect);
    canvas.drawCircle(s.center, s.radius, fill);

    // Subtle glossy rim highlight
    final gloss = Paint()..color = Colors.white.withValues(alpha: 0.36);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(
          s.center.dx - s.radius * 0.28,
          s.center.dy - s.radius * 0.30,
        ),
        width: s.radius * 0.46,
        height: s.radius * 0.26,
      ),
      gloss,
    );
  }
}

void _drawSparkleStar(Canvas canvas, Offset center, double r, Paint paint) {
  final inner = r * 0.28;
  final path = Path()
    ..moveTo(center.dx, center.dy - r)
    ..quadraticBezierTo(center.dx, center.dy - inner, center.dx + r, center.dy)
    ..quadraticBezierTo(center.dx, center.dy + inner, center.dx, center.dy + r)
    ..quadraticBezierTo(center.dx, center.dy + inner, center.dx - r, center.dy)
    ..quadraticBezierTo(center.dx, center.dy - inner, center.dx, center.dy - r)
    ..close();
  canvas.drawPath(path, paint);
}

void _drawSparklingEye(
  Canvas canvas,
  Offset center,
  double rx,
  double ry, {
  bool withStars = true,
}) {
  final eyeRect = Rect.fromCenter(
    center: center,
    width: rx * 2,
    height: ry * 2,
  );

  // Thin glossy white rim glow on top-left (matches the 3D eye sheen in JPEG)
  final rimPaint = Paint()
    ..color = const Color(0xFF141E0A)
    ..style = PaintingStyle.fill;
  canvas.drawOval(eyeRect, rimPaint);

  // Subtle green-olive depth gradient inside the iris
  final irisGrad = Paint()
    ..shader = const RadialGradient(
      center: Alignment(0.15, 0.45),
      radius: 0.9,
      colors: [
        Color(0xFF476322),
        Color(0xFF1D2B0D),
        Color(0xFF0E1506),
      ],
      stops: [0.0, 0.55, 1.0],
    ).createShader(eyeRect);
  canvas.drawOval(eyeRect.deflate(rx * 0.08), irisGrad);

  // Soft curved white highlight arc along upper-left rim
  final whitePaint = Paint()..color = Colors.white;
  if (withStars) {
    // Primary 4-point star sparkle (signature of dino_senang & dino_melet)
    _drawSparkleStar(
      canvas,
      Offset(center.dx - rx * 0.16, center.dy - ry * 0.22),
      rx * 0.44,
      whitePaint,
    );
    // Secondary tiny star sparkle lower-right
    _drawSparkleStar(
      canvas,
      Offset(center.dx + rx * 0.34, center.dy + ry * 0.22),
      rx * 0.22,
      Paint()..color = Colors.white.withValues(alpha: 0.90),
    );
    // Tiny specular dot
    canvas.drawCircle(
      Offset(center.dx + rx * 0.12, center.dy + ry * 0.44),
      rx * 0.09,
      Paint()..color = Colors.white.withValues(alpha: 0.72),
    );
  } else {
    // Smooth round catchlight (like dino_kedip right eye)
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx - rx * 0.22, center.dy - ry * 0.26),
        width: rx * 0.54,
        height: ry * 0.46,
      ),
      whitePaint,
    );
    canvas.drawCircle(
      Offset(center.dx + rx * 0.28, center.dy + ry * 0.28),
      rx * 0.14,
      Paint()..color = Colors.white.withValues(alpha: 0.65),
    );
  }
}

void _drawDinoFace(
  Canvas canvas, {
  required Offset headCenter,
  required double headW,
  required double headH,
  required DinoExpression expression,
}) {
  final eyeY = headCenter.dy + headH * 0.04;
  final eyeOffsetX = headW * 0.275;
  final leftEyeCenter = Offset(headCenter.dx - eyeOffsetX, eyeY);
  final rightEyeCenter = Offset(headCenter.dx + eyeOffsetX, eyeY);
  final eyeRx = headW * 0.098;
  final eyeRy = headH * 0.126;

  final darkStroke = Paint()
    ..color = const Color(0xFF1E2B0D)
    ..style = PaintingStyle.stroke
    ..strokeWidth = (headW * 0.036).clamp(1.2, 3.6)
    ..strokeCap = StrokeCap.round;

  // Rosy pink oval cheeks (signature bright coral-pink ovals below eyes)
  final blushPaint = Paint()..color = const Color(0xFFFF689D);
  final blushY = headCenter.dy + headH * 0.215;
  canvas.drawOval(
    Rect.fromCenter(
      center: Offset(headCenter.dx - headW * 0.345, blushY),
      width: headW * 0.145,
      height: headH * 0.098,
    ),
    blushPaint,
  );
  canvas.drawOval(
    Rect.fromCenter(
      center: Offset(headCenter.dx + headW * 0.345, blushY),
      width: headW * 0.145,
      height: headH * 0.098,
    ),
    blushPaint,
  );

  // Subtle cute eyebrows for happy / curious
  if (expression == DinoExpression.happy ||
      expression == DinoExpression.curious) {
    final browPaint = Paint()
      ..color = const Color(0xFF1D2C0C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (headW * 0.020).clamp(0.8, 2.0)
      ..strokeCap = StrokeCap.round;
    final browY = eyeY - eyeRy * 1.42;
    final leftBrow = Path()
      ..moveTo(leftEyeCenter.dx - eyeRx * 0.45, browY + headH * 0.02)
      ..quadraticBezierTo(
        leftEyeCenter.dx,
        browY - headH * 0.025,
        leftEyeCenter.dx + eyeRx * 0.42,
        browY,
      );
    final rightBrow = Path()
      ..moveTo(rightEyeCenter.dx - eyeRx * 0.42, browY)
      ..quadraticBezierTo(
        rightEyeCenter.dx,
        browY - headH * 0.025,
        rightEyeCenter.dx + eyeRx * 0.45,
        browY + headH * 0.02,
      );
    canvas.drawPath(leftBrow, browPaint);
    canvas.drawPath(rightBrow, browPaint);
  }

  void drawWinkArc(Offset c) {
    final arc = Path()
      ..moveTo(c.dx - eyeRx * 0.92, c.dy + eyeRy * 0.16)
      ..quadraticBezierTo(
        c.dx,
        c.dy - eyeRy * 0.78,
        c.dx + eyeRx * 0.92,
        c.dy + eyeRy * 0.16,
      );
    canvas.drawPath(arc, darkStroke);
  }

  void drawSleepyArc(Offset c) {
    final arc = Path()
      ..moveTo(c.dx - eyeRx * 0.85, c.dy - eyeRy * 0.08)
      ..quadraticBezierTo(
        c.dx,
        c.dy + eyeRy * 0.62,
        c.dx + eyeRx * 0.85,
        c.dy - eyeRy * 0.08,
      );
    canvas.drawPath(arc, darkStroke);
  }

  // Eyes by expression
  switch (expression) {
    case DinoExpression.happy:
    case DinoExpression.playful:
    case DinoExpression.curious:
    case DinoExpression.focused:
      _drawSparklingEye(canvas, leftEyeCenter, eyeRx, eyeRy, withStars: true);
      _drawSparklingEye(canvas, rightEyeCenter, eyeRx, eyeRy, withStars: true);
    case DinoExpression.wink:
      drawWinkArc(leftEyeCenter);
      _drawSparklingEye(canvas, rightEyeCenter, eyeRx, eyeRy, withStars: false);
    case DinoExpression.cheerful:
      drawWinkArc(leftEyeCenter);
      drawWinkArc(rightEyeCenter);
    case DinoExpression.sleepy:
      drawSleepyArc(leftEyeCenter);
      drawSleepyArc(rightEyeCenter);
  }

  // Mouth
  final mouthCenterX = headCenter.dx;
  final mouthTopY = headCenter.dy + headH * 0.145;
  final mouthHalfW = headW * 0.145;

  switch (expression) {
    case DinoExpression.happy:
    case DinoExpression.wink:
    case DinoExpression.cheerful:
      // Joyful open D-mouth with soft pink tongue (dino_senang / dino_kedip)
      final mouthPath = Path()
        ..moveTo(mouthCenterX - mouthHalfW, mouthTopY)
        ..quadraticBezierTo(
          mouthCenterX,
          mouthTopY + headH * 0.055,
          mouthCenterX + mouthHalfW,
          mouthTopY,
        )
        ..cubicTo(
          mouthCenterX + mouthHalfW * 0.92,
          mouthTopY + headH * 0.245,
          mouthCenterX - mouthHalfW * 0.92,
          mouthTopY + headH * 0.245,
          mouthCenterX - mouthHalfW,
          mouthTopY,
        )
        ..close();

      canvas.drawPath(
        mouthPath,
        Paint()..color = const Color(0xFF5D1D17),
      );

      // Clipped coral-pink tongue inside bottom of open mouth
      canvas.save();
      canvas.clipPath(mouthPath);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(mouthCenterX, mouthTopY + headH * 0.205),
          width: mouthHalfW * 1.48,
          height: headH * 0.145,
        ),
        Paint()..color = const Color(0xFFF67570),
      );
      canvas.restore();

    case DinoExpression.playful:
      // Cute smile curve with playful pink tongue sticking out on the left
      // (matches dino_melet_berbinar)
      final smileStroke = Paint()
        ..color = const Color(0xFF4B2111)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (headW * 0.032).clamp(1.1, 3.0)
        ..strokeCap = StrokeCap.round;

      final mouthOpen = Path()
        ..moveTo(mouthCenterX - mouthHalfW * 0.85, mouthTopY + headH * 0.01)
        ..quadraticBezierTo(
          mouthCenterX + mouthHalfW * 0.08,
          mouthTopY + headH * 0.17,
          mouthCenterX + mouthHalfW * 0.85,
          mouthTopY + headH * 0.01,
        )
        ..quadraticBezierTo(
          mouthCenterX,
          mouthTopY + headH * 0.07,
          mouthCenterX - mouthHalfW * 0.85,
          mouthTopY + headH * 0.01,
        )
        ..close();
      canvas.drawPath(mouthOpen, Paint()..color = const Color(0xFF6B2219));

      // Tongue poking out to bottom-left
      canvas.save();
      canvas.translate(mouthCenterX - mouthHalfW * 0.34, mouthTopY + headH * 0.10);
      canvas.rotate(0.34);
      final tongueRect = Rect.fromCenter(
        center: Offset.zero,
        width: mouthHalfW * 0.70,
        height: headH * 0.125,
      );
      canvas.drawOval(
        tongueRect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFF93A2), Color(0xFFE8566D)],
          ).createShader(tongueRect),
      );
      canvas.restore();

      final smileArc = Path()
        ..moveTo(mouthCenterX - mouthHalfW * 0.88, mouthTopY)
        ..quadraticBezierTo(
          mouthCenterX,
          mouthTopY + headH * 0.135,
          mouthCenterX + mouthHalfW * 0.88,
          mouthTopY,
        );
      canvas.drawPath(smileArc, smileStroke);

    case DinoExpression.curious:
      // Cute tiny questioning curve (dino_berpikir)
      final curiousMouth = Path()
        ..moveTo(mouthCenterX - mouthHalfW * 0.45, mouthTopY + headH * 0.08)
        ..quadraticBezierTo(
          mouthCenterX,
          mouthTopY + headH * 0.02,
          mouthCenterX + mouthHalfW * 0.48,
          mouthTopY + headH * 0.06,
        );
      canvas.drawPath(
        curiousMouth,
        Paint()
          ..color = const Color(0xFF284111)
          ..style = PaintingStyle.stroke
          ..strokeWidth = (headW * 0.028).clamp(1.0, 2.5)
          ..strokeCap = StrokeCap.round,
      );

    case DinoExpression.sleepy:
    case DinoExpression.focused:
      // Soft happy smile arc
      final smile = Path()
        ..moveTo(mouthCenterX - mouthHalfW * 0.62, mouthTopY + headH * 0.03)
        ..quadraticBezierTo(
          mouthCenterX,
          mouthTopY + headH * 0.125,
          mouthCenterX + mouthHalfW * 0.62,
          mouthTopY + headH * 0.03,
        );
      canvas.drawPath(
        smile,
        Paint()
          ..color = const Color(0xFF263B0F)
          ..style = PaintingStyle.stroke
          ..strokeWidth = (headW * 0.030).clamp(1.0, 2.6)
          ..strokeCap = StrokeCap.round,
      );
  }
}

// ---------------------------------------------------------------------------
// Full-body Dino Painter
// ---------------------------------------------------------------------------

class _DinoCharacterPainter extends CustomPainter {
  const _DinoCharacterPainter({
    required this.expression,
    required this.showFlair,
  });

  final DinoExpression expression;
  final bool showFlair;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final s = math.min(w, h);

    // 1. Cute short tail curving out on the lower-left
    final tailPath = Path()
      ..moveTo(w * 0.30, h * 0.72)
      ..quadraticBezierTo(w * 0.18, h * 0.74, w * 0.15, h * 0.78)
      ..quadraticBezierTo(w * 0.14, h * 0.85, w * 0.29, h * 0.865)
      ..close();
    final tailBounds = tailPath.getBounds();
    canvas.drawPath(
      tailPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFC5EB2F),
            Color(0xFF72C61E),
            Color(0xFF3E8C14),
          ],
        ).createShader(tailBounds),
    );

    // 2. Signature 4 colorful rounded dorsal spikes along the left of head
    _drawDorsalSpikes(canvas, [
      (
        center: Offset(w * 0.425, h * 0.255),
        radius: s * 0.062,
        light: const Color(0xFFFF6B5B),
        mid: const Color(0xFFE92820),
        dark: const Color(0xFFB31410),
      ),
      (
        center: Offset(w * 0.352, h * 0.312),
        radius: s * 0.056,
        light: const Color(0xFFFFF282),
        mid: const Color(0xFFFFD52E),
        dark: const Color(0xFFD99A00),
      ),
      (
        center: Offset(w * 0.302, h * 0.402),
        radius: s * 0.058,
        light: const Color(0xFFFFC1D9),
        mid: const Color(0xFFFF8CB6),
        dark: const Color(0xFFD95384),
      ),
      (
        center: Offset(w * 0.296, h * 0.505),
        radius: s * 0.055,
        light: const Color(0xFFFF91B6),
        mid: const Color(0xFFF64D87),
        dark: const Color(0xFFC2255C),
      ),
    ]);

    // 3. Chubby legs & feet
    void drawFoot(double cx, bool isLeft) {
      final footRect = Rect.fromCenter(
        center: Offset(w * cx, h * 0.905),
        width: w * 0.165,
        height: h * 0.092,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(footRect, Radius.circular(s * 0.045)),
        Paint()
          ..shader = RadialGradient(
            center: Alignment(isLeft ? -0.35 : -0.25, -0.45),
            radius: 1.0,
            colors: const [
              Color(0xFF9EE026),
              Color(0xFF5FB81B),
              Color(0xFF2E7A12),
            ],
          ).createShader(footRect),
      );
    }

    drawFoot(0.37, true);
    drawFoot(0.63, false);

    // 4. Chubby pear-shaped torso
    final bodyRect = Rect.fromCenter(
      center: Offset(w * 0.50, h * 0.725),
      width: w * 0.50,
      height: h * 0.38,
    );
    final bodyPath = Path()
      ..moveTo(w * 0.31, h * 0.55)
      ..cubicTo(w * 0.21, h * 0.64, w * 0.22, h * 0.88, w * 0.38, h * 0.91)
      ..quadraticBezierTo(w * 0.50, h * 0.925, w * 0.62, h * 0.91)
      ..cubicTo(w * 0.78, h * 0.88, w * 0.79, h * 0.64, w * 0.69, h * 0.55)
      ..close();
    canvas.drawPath(
      bodyPath,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.42, -0.22),
          radius: 1.05,
          colors: [
            Color(0xFFC2EA30),
            Color(0xFF72C820),
            Color(0xFF429816),
            Color(0xFF286E10),
          ],
          stops: [0.0, 0.42, 0.78, 1.0],
        ).createShader(bodyRect),
    );

    // 5. Creamy white belly patch with subtle soft edge shading
    final bellyRect = Rect.fromCenter(
      center: Offset(w * 0.50, h * 0.725),
      width: w * 0.365,
      height: h * 0.305,
    );
    canvas.drawOval(
      bellyRect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.22, -0.18),
          radius: 0.95,
          colors: [
            Color(0xFFFFFFFF),
            Color(0xFFF3F4EE),
            Color(0xFFDDE0D5),
          ],
          stops: [0.0, 0.70, 1.0],
        ).createShader(bellyRect),
    );

    // Soft chin shadow on top of belly
    canvas.save();
    canvas.clipPath(Path()..addOval(bellyRect));
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.50, h * 0.575),
        width: w * 0.40,
        height: h * 0.08,
      ),
      Paint()..color = const Color(0xFF2B5E10).withValues(alpha: 0.16),
    );
    canvas.restore();

    // 6. Stubby rounded arms sticking out left & right
    void drawArm(double cx, double cy, double angle, bool isLeft) {
      canvas.save();
      canvas.translate(w * cx, h * cy);
      canvas.rotate(angle);
      final armRect = Rect.fromCenter(
        center: Offset.zero,
        width: w * 0.155,
        height: h * 0.112,
      );
      canvas.drawOval(
        armRect,
        Paint()
          ..shader = RadialGradient(
            center: Alignment(isLeft ? -0.35 : -0.20, -0.45),
            radius: 1.0,
            colors: const [
              Color(0xFFCAEE36),
              Color(0xFF72C820),
              Color(0xFF398713),
            ],
          ).createShader(armRect),
      );
      canvas.restore();
    }

    drawArm(0.245, 0.635, -0.46, true);
    drawArm(0.755, 0.635, 0.46, false);

    // 7. Party hat on top of head (drawn just before head so base tucks smoothly)
    _drawPartyHat(
      canvas,
      tipX: w * 0.49,
      tipY: h * 0.085,
      baseLeftX: w * 0.44,
      baseRightX: w * 0.59,
      baseY: h * 0.275,
      scale: s,
    );

    // 8. Large chubby rounded head
    final headCenter = Offset(w * 0.51, h * 0.425);
    final headW = w * 0.455;
    final headH = h * 0.345;
    final headRect = Rect.fromCenter(
      center: headCenter,
      width: headW,
      height: headH,
    );
    final headPath = Path()
      ..moveTo(headCenter.dx - headW * 0.49, headCenter.dy + headH * 0.10)
      ..cubicTo(
        headCenter.dx - headW * 0.50,
        headCenter.dy - headH * 0.34,
        headCenter.dx - headW * 0.26,
        headCenter.dy - headH * 0.52,
        headCenter.dx,
        headCenter.dy - headH * 0.52,
      )
      ..cubicTo(
        headCenter.dx + headW * 0.26,
        headCenter.dy - headH * 0.52,
        headCenter.dx + headW * 0.50,
        headCenter.dy - headH * 0.34,
        headCenter.dx + headW * 0.49,
        headCenter.dy + headH * 0.10,
      )
      ..cubicTo(
        headCenter.dx + headW * 0.48,
        headCenter.dy + headH * 0.46,
        headCenter.dx + headW * 0.24,
        headCenter.dy + headH * 0.51,
        headCenter.dx,
        headCenter.dy + headH * 0.51,
      )
      ..cubicTo(
        headCenter.dx - headW * 0.24,
        headCenter.dy + headH * 0.51,
        headCenter.dx - headW * 0.48,
        headCenter.dy + headH * 0.46,
        headCenter.dx - headW * 0.49,
        headCenter.dy + headH * 0.10,
      )
      ..close();

    canvas.drawPath(
      headPath,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.36, -0.34),
          radius: 1.05,
          colors: [
            Color(0xFFC8EE32),
            Color(0xFF83D422),
            Color(0xFF4CA818),
            Color(0xFF2B7511),
          ],
          stops: [0.0, 0.38, 0.76, 1.0],
        ).createShader(headRect),
    );

    // Subtle soft glossy sheen on upper-left forehead
    canvas.save();
    canvas.translate(headCenter.dx - headW * 0.18, headCenter.dy - headH * 0.27);
    canvas.rotate(-0.42);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset.zero,
        width: headW * 0.22,
        height: headH * 0.10,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.22),
    );
    canvas.restore();

    // 9. Facial features (eyes, blush, mouth)
    _drawDinoFace(
      canvas,
      headCenter: headCenter,
      headW: headW,
      headH: headH,
      expression: expression,
    );

    // 10. Optional cute sparkle flair
    if (showFlair) {
      final starPaint = Paint()..color = const Color(0xFFFFD84D);
      _drawSparkleStar(
        canvas,
        Offset(w * 0.80, h * 0.22),
        s * 0.055,
        starPaint,
      );
      _drawSparkleStar(
        canvas,
        Offset(w * 0.88, h * 0.32),
        s * 0.032,
        Paint()..color = const Color(0xFFFFD84D).withValues(alpha: 0.8),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DinoCharacterPainter oldDelegate) {
    return oldDelegate.expression != expression ||
        oldDelegate.showFlair != showFlair;
  }
}

// ---------------------------------------------------------------------------
// Peeking Dino Painter (for floating nav bar & Home header)
// ---------------------------------------------------------------------------

class _DinoPeekingPainter extends CustomPainter {
  const _DinoPeekingPainter({
    required this.showHands,
    required this.expression,
  });

  final bool showHands;
  final DinoExpression expression;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final s = math.min(w, h);

    // 1. Dorsal spikes along the left side of the peeking head
    _drawDorsalSpikes(canvas, [
      (
        center: Offset(w * 0.38, h * 0.34),
        radius: s * 0.095,
        light: const Color(0xFFFF6B5B),
        mid: const Color(0xFFE92820),
        dark: const Color(0xFFB31410),
      ),
      (
        center: Offset(w * 0.26, h * 0.44),
        radius: s * 0.088,
        light: const Color(0xFFFFF282),
        mid: const Color(0xFFFFD52E),
        dark: const Color(0xFFD99A00),
      ),
      (
        center: Offset(w * 0.19, h * 0.59),
        radius: s * 0.090,
        light: const Color(0xFFFFC1D9),
        mid: const Color(0xFFFF8CB6),
        dark: const Color(0xFFD95384),
      ),
      (
        center: Offset(w * 0.18, h * 0.74),
        radius: s * 0.085,
        light: const Color(0xFFFF91B6),
        mid: const Color(0xFFF64D87),
        dark: const Color(0xFFC2255C),
      ),
    ]);

    // 2. Party hat on top
    _drawPartyHat(
      canvas,
      tipX: w * 0.49,
      tipY: h * 0.05,
      baseLeftX: w * 0.40,
      baseRightX: w * 0.65,
      baseY: h * 0.38,
      scale: s * 1.45,
    );

    // 3. Plump green peeking head
    final headCenter = Offset(w * 0.52, h * 0.64);
    final headW = w * 0.70;
    final headH = h * 0.58;
    final headRect = Rect.fromCenter(
      center: headCenter,
      width: headW,
      height: headH,
    );
    final headPath = Path()
      ..moveTo(headCenter.dx - headW * 0.49, headCenter.dy + headH * 0.10)
      ..cubicTo(
        headCenter.dx - headW * 0.50,
        headCenter.dy - headH * 0.35,
        headCenter.dx - headW * 0.26,
        headCenter.dy - headH * 0.52,
        headCenter.dx,
        headCenter.dy - headH * 0.52,
      )
      ..cubicTo(
        headCenter.dx + headW * 0.26,
        headCenter.dy - headH * 0.52,
        headCenter.dx + headW * 0.50,
        headCenter.dy - headH * 0.35,
        headCenter.dx + headW * 0.49,
        headCenter.dy + headH * 0.10,
      )
      ..cubicTo(
        headCenter.dx + headW * 0.48,
        headCenter.dy + headH * 0.47,
        headCenter.dx + headW * 0.24,
        headCenter.dy + headH * 0.52,
        headCenter.dx,
        headCenter.dy + headH * 0.52,
      )
      ..cubicTo(
        headCenter.dx - headW * 0.24,
        headCenter.dy + headH * 0.52,
        headCenter.dx - headW * 0.48,
        headCenter.dy + headH * 0.47,
        headCenter.dx - headW * 0.49,
        headCenter.dy + headH * 0.10,
      )
      ..close();

    canvas.drawPath(
      headPath,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.36, -0.34),
          radius: 1.05,
          colors: [
            Color(0xFFC8EE32),
            Color(0xFF83D422),
            Color(0xFF4CA818),
            Color(0xFF2B7511),
          ],
          stops: [0.0, 0.38, 0.76, 1.0],
        ).createShader(headRect),
    );

    // Subtle highlight
    canvas.save();
    canvas.translate(headCenter.dx - headW * 0.18, headCenter.dy - headH * 0.27);
    canvas.rotate(-0.42);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset.zero,
        width: headW * 0.22,
        height: headH * 0.10,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.24),
    );
    canvas.restore();

    // 4. Face
    _drawDinoFace(
      canvas,
      headCenter: headCenter,
      headW: headW,
      headH: headH,
      expression: expression,
    );

    // 5. Cute stubby green paws resting on the bottom edge
    if (showHands) {
      void drawHand(double cx, bool isLeft) {
        final handRect = Rect.fromCenter(
          center: Offset(w * cx, h * 0.90),
          width: w * 0.21,
          height: h * 0.17,
        );
        canvas.drawOval(
          handRect,
          Paint()
            ..shader = RadialGradient(
              center: Alignment(isLeft ? -0.35 : -0.20, -0.40),
              radius: 1.0,
              colors: const [
                Color(0xFFCAEE36),
                Color(0xFF72C820),
                Color(0xFF398713),
              ],
            ).createShader(handRect),
        );
      }

      drawHand(0.24, true);
      drawHand(0.80, false);
    }
  }

  @override
  bool shouldRepaint(covariant _DinoPeekingPainter oldDelegate) {
    return oldDelegate.showHands != showHands ||
        oldDelegate.expression != expression;
  }
}

// ---------------------------------------------------------------------------
// Dino Footprint Checkmark Painter
// ---------------------------------------------------------------------------

class _DinoFootprintPainter extends CustomPainter {
  const _DinoFootprintPainter({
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
      ..color = checked ? color : color.withValues(alpha: 0.80)
      ..style = checked ? PaintingStyle.fill : PaintingStyle.stroke
      ..strokeWidth = (strokeWidth * 0.78).clamp(1.0, 1.9)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // 3 plump dino toes fanned across the top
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

    drawToe(0.22, 0.34, 0.21, 0.28, -0.34);
    drawToe(0.50, 0.22, 0.22, 0.30, 0.0);
    drawToe(0.78, 0.34, 0.21, 0.28, 0.34);

    // Rounded dino heel pad
    final padRect = Rect.fromCenter(
      center: Offset(w * 0.50, h * 0.69),
      width: w * 0.56,
      height: h * 0.42,
    );
    canvas.drawOval(padRect, paint);

    if (checked) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(w * 0.44, h * 0.64),
          width: w * 0.14,
          height: h * 0.08,
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.42),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DinoFootprintPainter oldDelegate) {
    return oldDelegate.checked != checked ||
        oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
