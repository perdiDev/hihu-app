import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../models/app_theme_preset.dart';
import '../models/widget_config.dart';
import 'dino_character_art.dart';
import 'misa_mascot.dart';

/// Distinct facial expression / botanical variant so every widget feels alive
/// and unique rather than repeating the exact same stamp everywhere.
enum WidgetMascotExpression {
  /// Smiling `^ ^` eyes, cheerful vibe (Task List).
  happy,

  /// Crisp sparkling determined eyes (Focus Pin).
  focused,

  /// Calm closed `u u` eyes with gentle floating Zzz / soft bud (Quiet Focus).
  sleepy,

  /// Wide bright eyes, tiny sparkle, inquisitive head tilt (Today & Due).
  curious,

  /// Happy wink `; )` with subtle star/sparkle (Progress Summary).
  proud,

  /// Open joyful smile with playful bounce tilt (Quick Capture).
  playful,

  /// Cozy peeking pose with resting paws / side leaf (Calendar).
  peeking,

  /// Soft dreamy gaze with tiny floating heart/petal (Notes).
  dreamy,

  /// Calm neutral eyes (Time & Date).
  calm,

  /// Crisp bright eyes (Time Now).
  bright,

  /// Peaceful gentle eyes (Time & Date 2×2).
  serene,

  /// Upbeat happy eyes (Music).
  groovy,

  /// Warm cozy closed eyes (Time Now 2×2).
  cozy,

  /// Relaxed vibing wink (Music 2×2).
  vibing,

  /// Determined sparkly smile (Habits).
  determined,

  /// Cheerful proud streak glow (Habit Streak 2×2).
  cheerful,

  /// Zen deep-work focus gaze (Focus Timer).
  zen,

  /// Sunny morning greeting eyes (Daily Brief).
  sunny,

  /// Zippy energetic wink (Quick Actions).
  zippy,
}

/// Non-monotonous placement & expression recipe for each widget type.
class WidgetMascotPlacement {
  const WidgetMascotPlacement({
    required this.alignment,
    required this.offset,
    required this.size,
    required this.angleDeg,
    required this.expression,
    required this.opacity,
  });

  final Alignment alignment;
  final Offset offset;
  final double size;
  final double angleDeg;
  final WidgetMascotExpression expression;
  final double opacity;

  static WidgetMascotPlacement forKind(WidgetKind kind) {
    return switch (kind) {
      WidgetKind.taskList => const WidgetMascotPlacement(
          alignment: Alignment.bottomRight,
          offset: Offset(-10, -4),
          size: 56,
          angleDeg: -7,
          expression: WidgetMascotExpression.happy,
          opacity: 0.90,
        ),
      WidgetKind.focusTask => const WidgetMascotPlacement(
          alignment: Alignment.bottomRight,
          offset: Offset(-6, 4),
          size: 54,
          angleDeg: -10,
          expression: WidgetMascotExpression.focused,
          opacity: 0.90,
        ),
      WidgetKind.quietFocus => const WidgetMascotPlacement(
          alignment: Alignment.topRight,
          offset: Offset(-8, 6),
          size: 52,
          angleDeg: 8,
          expression: WidgetMascotExpression.sleepy,
          opacity: 0.88,
        ),
      WidgetKind.todayDue => const WidgetMascotPlacement(
          alignment: Alignment.bottomLeft,
          offset: Offset(8, 3),
          size: 54,
          angleDeg: 9,
          expression: WidgetMascotExpression.curious,
          opacity: 0.90,
        ),
      WidgetKind.progressSummary => const WidgetMascotPlacement(
          alignment: Alignment.topRight,
          offset: Offset(-52, 2),
          size: 46,
          angleDeg: -5,
          expression: WidgetMascotExpression.proud,
          opacity: 0.88,
        ),
      WidgetKind.quickCapture => const WidgetMascotPlacement(
          alignment: Alignment.bottomLeft,
          offset: Offset(4, 8),
          size: 38,
          angleDeg: 12,
          expression: WidgetMascotExpression.playful,
          opacity: 0.88,
        ),
      WidgetKind.calendar => const WidgetMascotPlacement(
          alignment: Alignment.bottomRight,
          offset: Offset(-10, 4),
          size: 62,
          angleDeg: -8,
          expression: WidgetMascotExpression.peeking,
          opacity: 0.90,
        ),
      WidgetKind.notes => const WidgetMascotPlacement(
          alignment: Alignment.bottomRight,
          offset: Offset(-8, 2),
          size: 52,
          angleDeg: 7,
          expression: WidgetMascotExpression.dreamy,
          opacity: 0.88,
        ),
      WidgetKind.timeDate => const WidgetMascotPlacement(
          alignment: Alignment.bottomRight,
          offset: Offset(-12, 2),
          size: 50,
          angleDeg: -6,
          expression: WidgetMascotExpression.calm,
          opacity: 0.84,
        ),
      WidgetKind.timeNow => const WidgetMascotPlacement(
          alignment: Alignment.centerRight,
          offset: Offset(-10, 4),
          size: 40,
          angleDeg: 10,
          expression: WidgetMascotExpression.bright,
          opacity: 0.86,
        ),
      WidgetKind.timeDateSquare => const WidgetMascotPlacement(
          alignment: Alignment.topRight,
          offset: Offset(-6, 4),
          size: 40,
          angleDeg: -9,
          expression: WidgetMascotExpression.serene,
          opacity: 0.84,
        ),
      WidgetKind.timeNowSquare => const WidgetMascotPlacement(
          alignment: Alignment.bottomRight,
          offset: Offset(-6, 4),
          size: 42,
          angleDeg: 6,
          expression: WidgetMascotExpression.cozy,
          opacity: 0.84,
        ),
      WidgetKind.music => const WidgetMascotPlacement(
          alignment: Alignment.topRight,
          offset: Offset(-10, -2),
          size: 44,
          angleDeg: -11,
          expression: WidgetMascotExpression.groovy,
          opacity: 0.82,
        ),
      WidgetKind.musicSquare => const WidgetMascotPlacement(
          alignment: Alignment.topRight,
          offset: Offset(-4, 2),
          size: 38,
          angleDeg: 13,
          expression: WidgetMascotExpression.vibing,
          opacity: 0.80,
        ),
      WidgetKind.habits => const WidgetMascotPlacement(
          alignment: Alignment.bottomRight,
          offset: Offset(-9, 3),
          size: 50,
          angleDeg: -6,
          expression: WidgetMascotExpression.determined,
          opacity: 0.86,
        ),
      WidgetKind.habitStreak => const WidgetMascotPlacement(
          alignment: Alignment.topRight,
          offset: Offset(-5, 3),
          size: 38,
          angleDeg: 11,
          expression: WidgetMascotExpression.cheerful,
          opacity: 0.82,
        ),
      WidgetKind.focusTimer => const WidgetMascotPlacement(
          alignment: Alignment.bottomRight,
          offset: Offset(-11, 5),
          size: 48,
          angleDeg: -9,
          expression: WidgetMascotExpression.zen,
          opacity: 0.86,
        ),
      WidgetKind.dailyBrief => const WidgetMascotPlacement(
          alignment: Alignment.bottomRight,
          offset: Offset(-7, 5),
          size: 46,
          angleDeg: 8,
          expression: WidgetMascotExpression.sunny,
          opacity: 0.84,
        ),
      WidgetKind.quickActions => const WidgetMascotPlacement(
          alignment: Alignment.bottomRight,
          offset: Offset(-3, 7),
          size: 34,
          angleDeg: -12,
          expression: WidgetMascotExpression.zippy,
          opacity: 0.82,
        ),
    };
  }
}

/// Whether [preset] has a unique mascot ornament rendered inside widgets.
bool themeHasWidgetMascot(
  AppThemePreset preset, {
  bool showDefaultMascot = false,
}) =>
    preset == AppThemePreset.dino ||
    preset == AppThemePreset.neko ||
    preset == AppThemePreset.mochi ||
    preset == AppThemePreset.bloom ||
    preset == AppThemePreset.petal ||
    showDefaultMascot;

/// Resolves which mascot preset should be rendered for [preset].
/// Non-character themes fall back to [AppThemePreset.dino] when
/// [showDefaultMascot] is enabled.
AppThemePreset? resolveWidgetMascotPreset(
  AppThemePreset preset, {
  bool showDefaultMascot = false,
}) {
  if (preset.hasCharacterMascot) return preset;
  if (showDefaultMascot) return AppThemePreset.dino;
  return null;
}

/// Maps each widget expression to the closest Dino facial expression so every
/// widget feels distinct and expressive.
DinoExpression dinoExpressionForWidget(WidgetMascotExpression expression) {
  return switch (expression) {
    WidgetMascotExpression.happy ||
    WidgetMascotExpression.sunny ||
    WidgetMascotExpression.bright =>
      DinoExpression.happy,
    WidgetMascotExpression.playful ||
    WidgetMascotExpression.groovy =>
      DinoExpression.playful,
    WidgetMascotExpression.proud ||
    WidgetMascotExpression.vibing ||
    WidgetMascotExpression.zippy =>
      DinoExpression.wink,
    WidgetMascotExpression.sleepy ||
    WidgetMascotExpression.cozy ||
    WidgetMascotExpression.serene =>
      DinoExpression.sleepy,
    WidgetMascotExpression.curious ||
    WidgetMascotExpression.peeking ||
    WidgetMascotExpression.dreamy =>
      DinoExpression.curious,
    WidgetMascotExpression.focused ||
    WidgetMascotExpression.determined ||
    WidgetMascotExpression.zen ||
    WidgetMascotExpression.calm =>
      DinoExpression.focused,
    WidgetMascotExpression.cheerful => DinoExpression.cheerful,
  };
}

MisaExpression _misaExpressionForWidget(WidgetMascotExpression expression) {
  return switch (expression) {
    WidgetMascotExpression.happy ||
    WidgetMascotExpression.sunny ||
    WidgetMascotExpression.bright =>
      MisaExpression.happy,
    WidgetMascotExpression.playful ||
    WidgetMascotExpression.groovy =>
      MisaExpression.playful,
    WidgetMascotExpression.proud ||
    WidgetMascotExpression.vibing ||
    WidgetMascotExpression.zippy =>
      MisaExpression.winking,
    WidgetMascotExpression.sleepy ||
    WidgetMascotExpression.cozy ||
    WidgetMascotExpression.serene =>
      MisaExpression.sleepy,
    WidgetMascotExpression.curious ||
    WidgetMascotExpression.peeking ||
    WidgetMascotExpression.dreamy =>
      MisaExpression.thinking,
    WidgetMascotExpression.focused ||
    WidgetMascotExpression.determined ||
    WidgetMascotExpression.zen ||
    WidgetMascotExpression.calm =>
      MisaExpression.cool,
    WidgetMascotExpression.cheerful => MisaExpression.celebrating,
  };
}

/// Draws a soft, high-craft theme mascot (dino, neko cat, mochi dumpling,
/// bloom blossom, or petal sprout) with varied expressions positioned calmly
/// inside a widget preview surface.
class WidgetThemeMascotOverlay extends StatelessWidget {
  const WidgetThemeMascotOverlay({
    super.key,
    required this.preset,
    required this.kind,
    required this.accentColor,
    required this.isDark,
    this.showDefaultMascot = false,
  });

  final AppThemePreset preset;
  final WidgetKind kind;
  final Color accentColor;
  final bool isDark;
  final bool showDefaultMascot;

  @override
  Widget build(BuildContext context) {
    final effectivePreset = resolveWidgetMascotPreset(
      preset,
      showDefaultMascot: showDefaultMascot,
    );
    if (effectivePreset == null) return const SizedBox.shrink();

    final placement = WidgetMascotPlacement.forKind(kind);

    return IgnorePointer(
      child: Align(
        alignment: placement.alignment,
        child: Transform.translate(
          offset: placement.offset,
          child: Transform.rotate(
            angle: placement.angleDeg * math.pi / 180.0,
            child: Opacity(
              opacity: placement.opacity,
              child: WidgetThemeMascotArt(
                preset: effectivePreset,
                expression: placement.expression,
                accentColor: accentColor,
                isDark: isDark,
                size: placement.size,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Reusable vector illustration widget for the mascot themes.
class WidgetThemeMascotArt extends StatelessWidget {
  const WidgetThemeMascotArt({
    super.key,
    required this.preset,
    required this.expression,
    required this.accentColor,
    required this.isDark,
    this.size = 54,
  });

  final AppThemePreset preset;
  final WidgetMascotExpression expression;
  final Color accentColor;
  final bool isDark;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (preset == AppThemePreset.dino) {
      return MisaMascot(
        size: size,
        pose: MisaPose.standing,
        expression: _misaExpressionForWidget(expression),
        animation: MisaAnimation.idle,
      );
    }
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _WidgetThemeMascotPainter(
          preset: preset,
          expression: expression,
          accentColor: accentColor,
          isDark: isDark,
        ),
      ),
    );
  }
}

class _WidgetThemeMascotPainter extends CustomPainter {
  const _WidgetThemeMascotPainter({
    required this.preset,
    required this.expression,
    required this.accentColor,
    required this.isDark,
  });

  final AppThemePreset preset;
  final WidgetMascotExpression expression;
  final Color accentColor;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    switch (preset) {
      case AppThemePreset.neko:
        _paintNeko(canvas, size);
      case AppThemePreset.mochi:
        _paintMochi(canvas, size);
      case AppThemePreset.bloom:
        _paintBloom(canvas, size);
      case AppThemePreset.petal:
        _paintPetal(canvas, size);
      default:
        break;
    }
  }

  void _paintNeko(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final fur = isDark ? const Color(0xFFFFF1E6) : const Color(0xFFFFF7F0);
    final outline = isDark ? const Color(0xFF3E2D24) : const Color(0xFF4A372D);
    final strokeW = (w * 0.042).clamp(1.0, 2.2);

    final furPaint = Paint()..color = fur;
    final outlinePaint = Paint()
      ..color = outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Head + pointed ears
    final head = Path()
      ..moveTo(w * 0.14, h * 0.88)
      ..quadraticBezierTo(w * 0.09, h * 0.56, w * 0.21, h * 0.37)
      ..quadraticBezierTo(w * 0.18, h * 0.12, w * 0.26, h * 0.09)
      ..quadraticBezierTo(w * 0.34, h * 0.08, w * 0.40, h * 0.27)
      ..quadraticBezierTo(w * 0.50, h * 0.22, w * 0.60, h * 0.27)
      ..quadraticBezierTo(w * 0.66, h * 0.08, w * 0.74, h * 0.09)
      ..quadraticBezierTo(w * 0.82, h * 0.12, w * 0.79, h * 0.37)
      ..quadraticBezierTo(w * 0.91, h * 0.56, w * 0.86, h * 0.88)
      ..close();

    canvas.drawPath(head, furPaint);
    canvas.drawPath(head, outlinePaint);

    // Inner ears
    final earPaint = Paint()..color = accentColor.withValues(alpha: 0.45);
    final leftEar = Path()
      ..moveTo(w * 0.25, h * 0.32)
      ..quadraticBezierTo(w * 0.23, h * 0.18, w * 0.27, h * 0.16)
      ..quadraticBezierTo(w * 0.31, h * 0.16, w * 0.36, h * 0.29)
      ..close();
    final rightEar = Path()
      ..moveTo(w * 0.75, h * 0.32)
      ..quadraticBezierTo(w * 0.77, h * 0.18, w * 0.73, h * 0.16)
      ..quadraticBezierTo(w * 0.69, h * 0.16, w * 0.64, h * 0.29)
      ..close();
    canvas.drawPath(leftEar, earPaint);
    canvas.drawPath(rightEar, earPaint);

    // Tabby forehead stripes
    final stripePaint = Paint()
      ..color = accentColor.withValues(alpha: 0.78)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.036).clamp(0.9, 2.0)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(w * 0.50, h * 0.26), Offset(w * 0.50, h * 0.37), stripePaint);
    canvas.drawLine(Offset(w * 0.43, h * 0.28), Offset(w * 0.44, h * 0.35), stripePaint);
    canvas.drawLine(Offset(w * 0.57, h * 0.28), Offset(w * 0.56, h * 0.35), stripePaint);

    // Rosy blush
    final blushPaint = Paint()
      ..color = const Color(0xFFFF8FAB).withValues(alpha: 0.48);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.28, h * 0.66), width: w * 0.14, height: h * 0.10),
      blushPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.72, h * 0.66), width: w * 0.14, height: h * 0.10),
      blushPaint,
    );

    // Expression eyes + mouth
    _paintChibiFace(
      canvas,
      size,
      outline: outline,
      accent: accentColor,
      eyeY: 0.56,
      noseColor: const Color(0xFFFF7A9A),
      catMouth: true,
    );

    // Whiskers
    final whiskerPaint = Paint()
      ..color = outline.withValues(alpha: 0.60)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.022).clamp(0.7, 1.3)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(w * 0.16, h * 0.58), Offset(w * 0.04, h * 0.55), whiskerPaint);
    canvas.drawLine(Offset(w * 0.15, h * 0.66), Offset(w * 0.03, h * 0.68), whiskerPaint);
    canvas.drawLine(Offset(w * 0.84, h * 0.58), Offset(w * 0.96, h * 0.55), whiskerPaint);
    canvas.drawLine(Offset(w * 0.85, h * 0.66), Offset(w * 0.97, h * 0.68), whiskerPaint);

    // Resting paws for peeking/happy variants
    if (expression == WidgetMascotExpression.peeking ||
        expression == WidgetMascotExpression.happy) {
      final pawW = w * 0.19;
      final pawH = h * 0.18;
      final r = Radius.circular(pawH * 0.5);
      final leftPaw = Rect.fromCenter(center: Offset(w * 0.29, h * 0.87), width: pawW, height: pawH);
      final rightPaw = Rect.fromCenter(center: Offset(w * 0.71, h * 0.87), width: pawW, height: pawH);
      canvas.drawRRect(RRect.fromRectAndRadius(leftPaw, r), furPaint);
      canvas.drawRRect(RRect.fromRectAndRadius(leftPaw, r), outlinePaint);
      canvas.drawRRect(RRect.fromRectAndRadius(rightPaw, r), furPaint);
      canvas.drawRRect(RRect.fromRectAndRadius(rightPaw, r), outlinePaint);
    }

    _paintExpressionFlair(canvas, size, accentColor, outline);
  }

  void _paintMochi(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final fill = isDark ? const Color(0xFFFFF4F7) : const Color(0xFFFFF0F5);
    final outline = isDark ? const Color(0xFF5D3A4A) : const Color(0xFF6B4154);
    final strokeW = (w * 0.040).clamp(1.0, 2.1);

    final fillPaint = Paint()..color = fill;
    final outlinePaint = Paint()
      ..color = outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Optional cute tiny bunny ears on playful/peeking variants
    if (expression == WidgetMascotExpression.playful ||
        expression == WidgetMascotExpression.peeking) {
      final earFill = Paint()..color = fill;
      final earInner = Paint()..color = accentColor.withValues(alpha: 0.35);
      void drawEar(double cx, double angle) {
        canvas.save();
        canvas.translate(w * cx, h * 0.28);
        canvas.rotate(angle);
        final rect = Rect.fromCenter(center: Offset(0, -h * 0.09), width: w * 0.16, height: h * 0.28);
        canvas.drawOval(rect, earFill);
        canvas.drawOval(rect, outlinePaint);
        canvas.drawOval(rect.deflate(w * 0.038), earInner);
        canvas.restore();
      }
      drawEar(0.34, -0.22);
      drawEar(0.66, 0.22);
    }

    // Squishy plump mochi body
    final body = Path()
      ..moveTo(w * 0.12, h * 0.72)
      ..cubicTo(w * 0.10, h * 0.34, w * 0.28, h * 0.24, w * 0.50, h * 0.24)
      ..cubicTo(w * 0.72, h * 0.24, w * 0.90, h * 0.34, w * 0.88, h * 0.72)
      ..cubicTo(w * 0.86, h * 0.88, w * 0.70, h * 0.90, w * 0.50, h * 0.90)
      ..cubicTo(w * 0.30, h * 0.90, w * 0.14, h * 0.88, w * 0.12, h * 0.72)
      ..close();

    canvas.drawPath(body, fillPaint);

    // Subtle soft bottom shading
    final shade = Paint()..color = accentColor.withValues(alpha: 0.16);
    canvas.save();
    canvas.clipPath(body);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.50, h * 0.92), width: w * 0.92, height: h * 0.26),
      shade,
    );
    canvas.restore();

    canvas.drawPath(body, outlinePaint);

    // Soft glossy marshmallow highlight
    final gloss = Paint()..color = Colors.white.withValues(alpha: 0.75);
    canvas.save();
    canvas.translate(w * 0.33, h * 0.38);
    canvas.rotate(-0.45);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: w * 0.16, height: h * 0.08),
      gloss,
    );
    canvas.restore();

    // Cute tiny leaf sprout on focused/curious/happy mochi
    if (expression == WidgetMascotExpression.focused ||
        expression == WidgetMascotExpression.curious ||
        expression == WidgetMascotExpression.happy) {
      final leafPaint = Paint()..color = const Color(0xFF7CB342).withValues(alpha: 0.88);
      final leafStroke = Paint()
        ..color = outline.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (w * 0.028).clamp(0.8, 1.5);
      final leaf = Path()
        ..moveTo(w * 0.50, h * 0.25)
        ..quadraticBezierTo(w * 0.48, h * 0.10, w * 0.62, h * 0.08)
        ..quadraticBezierTo(w * 0.60, h * 0.22, w * 0.50, h * 0.25)
        ..close();
      canvas.drawPath(leaf, leafPaint);
      canvas.drawPath(leaf, leafStroke);
    }

    // Rosy cheeks
    final blushPaint = Paint()..color = accentColor.withValues(alpha: 0.42);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.27, h * 0.66), width: w * 0.15, height: h * 0.10),
      blushPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.73, h * 0.66), width: w * 0.15, height: h * 0.10),
      blushPaint,
    );

    _paintChibiFace(
      canvas,
      size,
      outline: outline,
      accent: accentColor,
      eyeY: 0.58,
      noseColor: accentColor,
      catMouth: false,
    );

    _paintExpressionFlair(canvas, size, accentColor, outline);
  }

  void _paintBloom(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w * 0.50, h * 0.52);
    final outline = isDark ? const Color(0xFF5B3146) : const Color(0xFF7D3C5C);
    final petalFill = isDark ? const Color(0xFFFFE4EF) : const Color(0xFFFFF0F6);
    final strokeW = (w * 0.036).clamp(0.9, 1.8);

    // Side botanical leaves
    final leafFill = Paint()..color = const Color(0xFF86EFAC).withValues(alpha: 0.55);
    final leafStroke = Paint()
      ..color = outline.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW * 0.8;
    void drawLeaf(double angle, double len) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(angle);
      final p = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(w * 0.14, -len * 0.55, 0, -len)
        ..quadraticBezierTo(-w * 0.14, -len * 0.55, 0, 0)
        ..close();
      canvas.drawPath(p, leafFill);
      canvas.drawPath(p, leafStroke);
      canvas.restore();
    }
    drawLeaf(2.25, w * 0.44);
    drawLeaf(-2.35, w * 0.40);

    // 5 or 6 rounded sakura petals depending on expression
    final petalCount = (expression == WidgetMascotExpression.proud ||
            expression == WidgetMascotExpression.dreamy)
        ? 6
        : 5;
    final baseAngle = expression == WidgetMascotExpression.sleepy ? -0.3 : -math.pi / 2;
    final petalDist = w * 0.23;
    final petalR = w * 0.175;
    final fillPaint = Paint()..color = petalFill;
    final tintPaint = Paint()..color = accentColor.withValues(alpha: 0.30);
    final strokePaint = Paint()
      ..color = outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..strokeJoin = StrokeJoin.round;

    for (var i = 0; i < petalCount; i++) {
      final a = baseAngle + i * (2 * math.pi / petalCount);
      final pc = Offset(
        center.dx + math.cos(a) * petalDist,
        center.dy + math.sin(a) * petalDist,
      );
      canvas.drawCircle(pc, petalR, fillPaint);
      canvas.drawCircle(pc, petalR, tintPaint);
      canvas.drawCircle(pc, petalR, strokePaint);
    }

    // Soft glowing center with subtle chibi face
    final centerR = w * 0.20;
    canvas.drawCircle(center, centerR, Paint()..color = const Color(0xFFFFF3B0));
    canvas.drawCircle(center, centerR, strokePaint);

    // Tiny cute eyes & blush inside the flower center
    _paintMiniFace(canvas, center, centerR, outline, accentColor);
    _paintExpressionFlair(canvas, size, accentColor, outline);
  }

  void _paintPetal(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final outline = isDark ? const Color(0xFF284220) : const Color(0xFF365314);
    final leafLight = isDark ? const Color(0xFFD9F99D) : const Color(0xFFECFCCB);
    final leafMid = accentColor.withValues(alpha: 0.65);
    final strokeW = (w * 0.036).clamp(0.9, 1.9);

    final strokePaint = Paint()
      ..color = outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Gentle stem
    final stem = Path()
      ..moveTo(w * 0.50, h * 0.90)
      ..quadraticBezierTo(w * 0.48, h * 0.66, w * 0.52, h * 0.46);
    canvas.drawPath(stem, strokePaint);

    // Secondary side leaf
    final sideLeaf = Path()
      ..moveTo(w * 0.49, h * 0.72)
      ..cubicTo(w * 0.24, h * 0.74, w * 0.14, h * 0.54, w * 0.18, h * 0.42)
      ..cubicTo(w * 0.34, h * 0.44, w * 0.46, h * 0.54, w * 0.49, h * 0.72)
      ..close();
    canvas.drawPath(sideLeaf, Paint()..color = leafMid);
    canvas.drawPath(sideLeaf, strokePaint);

    // Main plump organic petal leaf with calm chibi face
    final mainLeaf = Path()
      ..moveTo(w * 0.50, h * 0.66)
      ..cubicTo(w * 0.30, h * 0.46, w * 0.36, h * 0.14, w * 0.74, h * 0.12)
      ..cubicTo(w * 0.90, h * 0.38, w * 0.78, h * 0.68, w * 0.50, h * 0.66)
      ..close();
    canvas.drawPath(mainLeaf, Paint()..color = leafLight);
    canvas.drawPath(mainLeaf, strokePaint);

    // Dewdrop accent for sleepy/dreamy/curious variants
    if (expression == WidgetMascotExpression.sleepy ||
        expression == WidgetMascotExpression.dreamy ||
        expression == WidgetMascotExpression.curious) {
      canvas.drawCircle(
        Offset(w * 0.28, h * 0.24),
        w * 0.055,
        Paint()..color = const Color(0xFFBAE6FD).withValues(alpha: 0.85),
      );
      canvas.drawCircle(
        Offset(w * 0.28, h * 0.24),
        w * 0.055,
        strokePaint..strokeWidth = strokeW * 0.65,
      );
    }

    // Mini face on the main leaf
    _paintMiniFace(
      canvas,
      Offset(w * 0.61, h * 0.41),
      w * 0.22,
      outline,
      const Color(0xFFFF8FAB),
    );
    _paintExpressionFlair(canvas, size, accentColor, outline);
  }

  void _paintChibiFace(
    Canvas canvas,
    Size size, {
    required Color outline,
    required Color accent,
    required double eyeY,
    required Color noseColor,
    required bool catMouth,
  }) {
    final w = size.width;
    final h = size.height;
    final eyeStroke = Paint()
      ..color = outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.044).clamp(1.0, 2.2)
      ..strokeCap = StrokeCap.round;
    final eyeFill = Paint()..color = outline;
    final sparkle = Paint()..color = Colors.white;
    final eyeR = w * 0.052;
    final leftX = w * 0.36;
    final rightX = w * 0.64;
    final ey = h * eyeY;

    void drawDotEye(double cx, double cy, double r) {
      canvas.drawCircle(Offset(cx, cy), r, eyeFill);
      canvas.drawCircle(Offset(cx - r * 0.28, cy - r * 0.30), r * 0.36, sparkle);
    }

    void drawHappyArc(double cx, double cy) {
      final arc = Path()
        ..moveTo(cx - w * 0.06, cy + h * 0.01)
        ..quadraticBezierTo(cx, cy - h * 0.08, cx + w * 0.06, cy + h * 0.01);
      canvas.drawPath(arc, eyeStroke);
    }

    void drawSleepyArc(double cx, double cy) {
      final arc = Path()
        ..moveTo(cx - w * 0.055, cy - h * 0.01)
        ..quadraticBezierTo(cx, cy + h * 0.055, cx + w * 0.055, cy - h * 0.01);
      canvas.drawPath(arc, eyeStroke);
    }

    switch (expression) {
      case WidgetMascotExpression.happy:
      case WidgetMascotExpression.playful:
        drawHappyArc(leftX, ey);
        drawHappyArc(rightX, ey);
      case WidgetMascotExpression.sleepy:
        drawSleepyArc(leftX, ey + h * 0.01);
        drawSleepyArc(rightX, ey + h * 0.01);
      case WidgetMascotExpression.proud:
        drawDotEye(leftX, ey, eyeR);
        drawHappyArc(rightX, ey);
      case WidgetMascotExpression.curious:
        drawDotEye(leftX, ey, eyeR * 1.12);
        drawDotEye(rightX, ey, eyeR * 1.12);
      case WidgetMascotExpression.dreamy:
        drawDotEye(leftX, ey - h * 0.02, eyeR * 0.96);
        drawDotEye(rightX, ey - h * 0.02, eyeR * 0.96);
      case WidgetMascotExpression.focused:
      case WidgetMascotExpression.peeking:
      case WidgetMascotExpression.calm:
      case WidgetMascotExpression.bright:
      case WidgetMascotExpression.serene:
        drawDotEye(leftX, ey, eyeR);
        drawDotEye(rightX, ey, eyeR);
      case WidgetMascotExpression.groovy:
        drawHappyArc(leftX, ey);
        drawHappyArc(rightX, ey);
      case WidgetMascotExpression.cozy:
        drawSleepyArc(leftX, ey + h * 0.01);
        drawSleepyArc(rightX, ey + h * 0.01);
      case WidgetMascotExpression.vibing:
      case WidgetMascotExpression.zippy:
        drawHappyArc(leftX, ey);
        drawDotEye(rightX, ey, eyeR);
      case WidgetMascotExpression.determined:
      case WidgetMascotExpression.zen:
        drawDotEye(leftX, ey, eyeR);
        drawDotEye(rightX, ey, eyeR);
      case WidgetMascotExpression.cheerful:
      case WidgetMascotExpression.sunny:
        drawHappyArc(leftX, ey);
        drawHappyArc(rightX, ey);
    }

    // Nose & mouth
    if (catMouth) {
      final nose = Path()
        ..moveTo(w * 0.50, h * (eyeY + 0.09))
        ..lineTo(w * 0.468, h * (eyeY + 0.045))
        ..quadraticBezierTo(w * 0.50, h * (eyeY + 0.03), w * 0.532, h * (eyeY + 0.045))
        ..close();
      canvas.drawPath(nose, Paint()..color = noseColor);
    }

    final mouthPaint = Paint()
      ..color = outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.032).clamp(0.85, 1.8)
      ..strokeCap = StrokeCap.round;

    final my = h * (eyeY + 0.115);
    if (expression == WidgetMascotExpression.playful) {
      final openSmile = Path()
        ..moveTo(w * 0.44, my - h * 0.01)
        ..quadraticBezierTo(w * 0.50, my + h * 0.08, w * 0.56, my - h * 0.01)
        ..close();
      canvas.drawPath(openSmile, Paint()..color = noseColor.withValues(alpha: 0.85));
      canvas.drawPath(openSmile, mouthPaint);
    } else if (expression == WidgetMascotExpression.curious) {
      canvas.drawCircle(Offset(w * 0.50, my + h * 0.015), w * 0.026, mouthPaint);
    } else if (catMouth) {
      final wMouth = Path()
        ..moveTo(w * 0.425, my)
        ..quadraticBezierTo(w * 0.462, my + h * 0.055, w * 0.50, my - h * 0.008)
        ..quadraticBezierTo(w * 0.538, my + h * 0.055, w * 0.575, my);
      canvas.drawPath(wMouth, mouthPaint);
    } else {
      final smile = Path()
        ..moveTo(w * 0.445, my - h * 0.005)
        ..quadraticBezierTo(w * 0.50, my + h * 0.05, w * 0.555, my - h * 0.005);
      canvas.drawPath(smile, mouthPaint);
    }
  }

  void _paintMiniFace(
    Canvas canvas,
    Offset center,
    double radius,
    Color outline,
    Color blush,
  ) {
    final eyePaint = Paint()..color = outline;
    final stroke = Paint()
      ..color = outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = (radius * 0.16).clamp(0.8, 1.5)
      ..strokeCap = StrokeCap.round;

    final ex = radius * 0.36;
    final ey = -radius * 0.08;

    // Blush dots
    final blushPaint = Paint()..color = blush.withValues(alpha: 0.42);
    canvas.drawCircle(Offset(center.dx - radius * 0.52, center.dy + radius * 0.14), radius * 0.16, blushPaint);
    canvas.drawCircle(Offset(center.dx + radius * 0.52, center.dy + radius * 0.14), radius * 0.16, blushPaint);

    if (expression == WidgetMascotExpression.happy ||
        expression == WidgetMascotExpression.playful) {
      final l = Path()
        ..moveTo(center.dx - ex - radius * 0.15, center.dy + ey + radius * 0.06)
        ..quadraticBezierTo(center.dx - ex, center.dy + ey - radius * 0.16, center.dx - ex + radius * 0.15, center.dy + ey + radius * 0.06);
      final r = Path()
        ..moveTo(center.dx + ex - radius * 0.15, center.dy + ey + radius * 0.06)
        ..quadraticBezierTo(center.dx + ex, center.dy + ey - radius * 0.16, center.dx + ex + radius * 0.15, center.dy + ey + radius * 0.06);
      canvas.drawPath(l, stroke);
      canvas.drawPath(r, stroke);
    } else if (expression == WidgetMascotExpression.sleepy) {
      final l = Path()
        ..moveTo(center.dx - ex - radius * 0.14, center.dy + ey)
        ..quadraticBezierTo(center.dx - ex, center.dy + ey + radius * 0.14, center.dx - ex + radius * 0.14, center.dy + ey);
      final r = Path()
        ..moveTo(center.dx + ex - radius * 0.14, center.dy + ey)
        ..quadraticBezierTo(center.dx + ex, center.dy + ey + radius * 0.14, center.dx + ex + radius * 0.14, center.dy + ey);
      canvas.drawPath(l, stroke);
      canvas.drawPath(r, stroke);
    } else if (expression == WidgetMascotExpression.proud) {
      canvas.drawCircle(Offset(center.dx - ex, center.dy + ey), radius * 0.13, eyePaint);
      final r = Path()
        ..moveTo(center.dx + ex - radius * 0.14, center.dy + ey + radius * 0.05)
        ..quadraticBezierTo(center.dx + ex, center.dy + ey - radius * 0.15, center.dx + ex + radius * 0.14, center.dy + ey + radius * 0.05);
      canvas.drawPath(r, stroke);
    } else {
      canvas.drawCircle(Offset(center.dx - ex, center.dy + ey), radius * 0.13, eyePaint);
      canvas.drawCircle(Offset(center.dx + ex, center.dy + ey), radius * 0.13, eyePaint);
    }

    // Gentle smile
    final smile = Path()
      ..moveTo(center.dx - radius * 0.16, center.dy + radius * 0.22)
      ..quadraticBezierTo(center.dx, center.dy + radius * 0.36, center.dx + radius * 0.16, center.dy + radius * 0.22);
    canvas.drawPath(smile, stroke);
  }

  void _paintExpressionFlair(
    Canvas canvas,
    Size size,
    Color accent,
    Color outline,
  ) {
    final w = size.width;
    final h = size.height;

    if (expression == WidgetMascotExpression.proud) {
      // Tiny 4-point sparkle star
      _drawSparkle(canvas, Offset(w * 0.87, h * 0.18), w * 0.085, accent);
    } else if (expression == WidgetMascotExpression.dreamy) {
      // Tiny floating heart
      _drawMiniHeart(canvas, Offset(w * 0.86, h * 0.18), w * 0.075, const Color(0xFFFF6B9D));
    } else if (expression == WidgetMascotExpression.sleepy) {
      // Tiny soft Zzz strokes
      final zPaint = Paint()
        ..color = outline.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (w * 0.024).clamp(0.7, 1.3)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final z = Path()
        ..moveTo(w * 0.80, h * 0.12)
        ..lineTo(w * 0.90, h * 0.12)
        ..lineTo(w * 0.80, h * 0.22)
        ..lineTo(w * 0.90, h * 0.22);
      canvas.drawPath(z, zPaint);
    }
  }

  void _drawSparkle(Canvas canvas, Offset center, double r, Color color) {
    final path = Path()
      ..moveTo(center.dx, center.dy - r)
      ..quadraticBezierTo(center.dx + r * 0.15, center.dy - r * 0.15, center.dx + r, center.dy)
      ..quadraticBezierTo(center.dx + r * 0.15, center.dy + r * 0.15, center.dx, center.dy + r)
      ..quadraticBezierTo(center.dx - r * 0.15, center.dy + r * 0.15, center.dx - r, center.dy)
      ..quadraticBezierTo(center.dx - r * 0.15, center.dy - r * 0.15, center.dx, center.dy - r)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _drawMiniHeart(Canvas canvas, Offset center, double r, Color color) {
    final path = Path()
      ..moveTo(center.dx, center.dy + r * 0.7)
      ..cubicTo(
        center.dx - r * 1.1,
        center.dy + r * 0.1,
        center.dx - r * 1.1,
        center.dy - r * 0.9,
        center.dx,
        center.dy - r * 0.25,
      )
      ..cubicTo(
        center.dx + r * 1.1,
        center.dy - r * 0.9,
        center.dx + r * 1.1,
        center.dy + r * 0.1,
        center.dx,
        center.dy + r * 0.7,
      )
      ..close();
    canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.85));
  }

  @override
  bool shouldRepaint(covariant _WidgetThemeMascotPainter oldDelegate) {
    return oldDelegate.preset != preset ||
        oldDelegate.expression != expression ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.isDark != isDark;
  }
}
