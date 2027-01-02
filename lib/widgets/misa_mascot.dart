import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

/// Emotional expressions supported by [MisaMascot].
enum MisaExpression {
  /// Default cheerful greeting with starry dark eyes and wide smile.
  happy,

  /// Joyful celebration with happy closed eyes, raised arms, and confetti.
  celebrating,

  /// Starstruck amazement with golden starry eyes and open awe mouth.
  amazed,

  /// Shocked / surprised with wide sclera eyes, gasping mouth, and shock lines.
  surprised,

  /// Furrowed brows, intense eyes, puffed cheeks, and pulsing anger mark.
  angry,

  /// Pouting / sulking (ngambek) with puffed cheeks, side glance, and arms tucked.
  sulking,

  /// Dreamy half-lidded upward gaze with floating dream bubbles.
  daydreaming,

  /// Curious / thinking with hand on chin, asymmetric brows, and upward gaze.
  thinking,

  /// Drooping worried brows, watery eyes, and quivering frown.
  sad,

  /// Streaming animated tears, squeezed/brimming eyes, and trembling sob.
  crying,

  /// Playful wink with one curved eye and one glossy dark eye.
  winking,

  /// Confident sunglasses, smirk, and thumbs-up gesture.
  cool,

  /// Cheeky smile with cute tongue sticking out.
  playful,

  /// Peaceful closed eyes, expanding sleep bubble, and floating Zzz.
  sleepy,

  /// Glowing blush, heart eyes, and floating hearts.
  loved,

  /// Confident proud grin with warm golden sparkles.
  proud,
}

/// Body poses supported by [MisaMascot], freely combinable with any
/// [MisaExpression] and [MisaAnimation].
enum MisaPose {
  /// Default classic upright stance matching `assets/app_icons/`.
  standing,

  /// Plump seated pose with stubby feet kicked forward showing soft soles.
  sitting,

  /// Floating cross-legged lotus meditation pose with serene zen aura.
  meditating,

  /// Airborne superhero flying pose with outstretched arms and wind streams.
  flying,

  /// Lying flat on back (telentang) with belly up and feet kicking playfully.
  lyingBack,

  /// Lying cozily on belly (tengkurap/rebahan) with chin propped on paws.
  lyingBelly,

  /// Cute head and paws peeking up over a bottom ledge/card edge.
  peeking,

  /// Wide energetic cheering stance with both arms raised high.
  cheering,
}

/// Motion presets for [MisaMascot].
enum MisaAnimation {
  /// Automatically picks the signature animation for the current [MisaExpression].
  auto,

  /// Gentle breathing, soft bounce, tail wag, subtle arm sway, and eye blink.
  idle,

  /// Friendly greeting wave with lively arm motion and head tilt.
  wave,

  /// Energetic joyful hop with squash-and-stretch physics.
  jump,

  /// Rapid happy wiggle and lively tail wag.
  excited,

  /// Frustrated or startled horizontal shake.
  shake,

  /// Soft vulnerable tremble (suited for crying/sad).
  tremble,

  /// Slow contemplative side-to-side head tilt (suited for thinking).
  sway,

  /// Gentle dreamy floating bob (suited for daydreaming).
  float,

  /// Slow deep peaceful breathing (suited for sleepy).
  breathe,

  /// Heavy slow sighing slump (suited for sad/sulking).
  droop,

  /// Gentle waddling stroll bob with subtle arm and tail swing.
  walk,

  /// Static pose with no motion.
  none,
}

/// Animated 3D-shaded vector mascot widget for **Misa (Misaurus)**, hihuu's
/// friendly dinosaur companion.
///
/// Built purely with [CustomPainter] (no raster assets required) to match the
/// soft-vinyl 3D lighting, gradients, glossy dorsal spines, and striped party
/// hat from `assets/app_icons/`, while rendering crisply at any size at
/// 60/120fps.
class MisaMascot extends StatefulWidget {
  const MisaMascot({
    super.key,
    this.size = 168,
    this.expression = MisaExpression.happy,
    this.pose = MisaPose.standing,
    this.animation = MisaAnimation.auto,
    this.animate = true,
    this.showHat = true,
    this.showEffects = true,
    this.showSparkles,
    this.onTap,
  });

  /// Square bounding size of the mascot canvas.
  final double size;

  /// Facial expression and expression-specific micro-effects.
  final MisaExpression expression;

  /// Body posture (standing, sitting, meditating, flying, lyingBack,
  /// lyingBelly, peeking, cheering). Freely combinable with any [expression].
  final MisaPose pose;

  /// Body motion preset. Defaults to [MisaAnimation.auto], which maps each
  /// [MisaPose] and [MisaExpression] to its signature motion.
  final MisaAnimation animation;

  /// Whether the animation controller is actively ticking.
  final bool animate;

  /// Whether to render Misa's signature red-and-white striped party hat.
  final bool showHat;

  /// Whether to render floating expression effects (sparkles, confetti,
  /// tears, hearts, Zzz, anger mark, dream bubbles, etc.).
  final bool showEffects;

  /// Deprecated alias for [showEffects] kept for backwards compatibility.
  final bool? showSparkles;

  /// Optional tap callback (e.g., to cycle expressions interactively).
  final VoidCallback? onTap;

  /// Resolves [MisaAnimation.auto] to a concrete [MisaAnimation] for
  /// [expression] and [pose].
  static MisaAnimation resolveAnimation(
    MisaExpression expression,
    MisaAnimation animation, {
    MisaPose pose = MisaPose.standing,
  }) {
    if (animation != MisaAnimation.auto) return animation;

    // Strong emotional animations take priority over neutral pose defaults.
    switch (expression) {
      case MisaExpression.surprised:
      case MisaExpression.angry:
        return MisaAnimation.shake;
      case MisaExpression.crying:
        return MisaAnimation.tremble;
      case MisaExpression.sleepy:
        return MisaAnimation.breathe;
      default:
        break;
    }

    // Pose-driven default motion for flying/meditating/cheering/lying.
    switch (pose) {
      case MisaPose.meditating:
      case MisaPose.flying:
        return MisaAnimation.float;
      case MisaPose.cheering:
        return MisaAnimation.jump;
      case MisaPose.lyingBack:
      case MisaPose.lyingBelly:
        return MisaAnimation.breathe;
      case MisaPose.sitting:
      case MisaPose.peeking:
      case MisaPose.standing:
        break;
    }

    switch (expression) {
      case MisaExpression.happy:
        return MisaAnimation.idle;
      case MisaExpression.celebrating:
        return MisaAnimation.jump;
      case MisaExpression.amazed:
        return MisaAnimation.excited;
      case MisaExpression.surprised:
      case MisaExpression.angry:
        return MisaAnimation.shake;
      case MisaExpression.sulking:
        return MisaAnimation.droop;
      case MisaExpression.daydreaming:
        return MisaAnimation.float;
      case MisaExpression.thinking:
        return MisaAnimation.sway;
      case MisaExpression.sad:
        return MisaAnimation.droop;
      case MisaExpression.crying:
        return MisaAnimation.tremble;
      case MisaExpression.winking:
        return MisaAnimation.wave;
      case MisaExpression.cool:
        return MisaAnimation.idle;
      case MisaExpression.playful:
        return MisaAnimation.excited;
      case MisaExpression.sleepy:
        return MisaAnimation.breathe;
      case MisaExpression.loved:
        return MisaAnimation.float;
      case MisaExpression.proud:
        return MisaAnimation.idle;
    }
  }

  @override
  State<MisaMascot> createState() => _MisaMascotState();
}

class _MisaMascotState extends State<MisaMascot>
    with TickerProviderStateMixin {
  late final AnimationController _controller;
  late final AnimationController _blinkSwitchController;
  late MisaExpression _displayedExpression;
  bool _disableAnimations = false;

  bool get _shouldAnimate {
    final resolved = MisaMascot.resolveAnimation(
      widget.expression,
      widget.animation,
      pose: widget.pose,
    );
    return widget.animate &&
        !_disableAnimations &&
        resolved != MisaAnimation.none;
  }

  void _syncAnimationState() {
    if (_shouldAnimate && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!_shouldAnimate && _controller.isAnimating) {
      _controller.stop();
    }
  }

  double? get _blinkSwitchOpen {
    if (!_blinkSwitchController.isAnimating) return null;
    final v = _blinkSwitchController.value;
    // Close quickly (0.0 -> 0.5), swap expression at midpoint, reopen (0.5 -> 1.0).
    if (v < 0.5) {
      return (1.0 - v * 2.0).clamp(0.06, 1.0);
    }
    return ((v - 0.5) * 2.0).clamp(0.06, 1.0);
  }

  void _handleBlinkSwitchTick() {
    if (_blinkSwitchController.value >= 0.5 &&
        _displayedExpression != widget.expression) {
      _displayedExpression = widget.expression;
    }
  }

  void _handleBlinkSwitchStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed &&
        _displayedExpression != widget.expression) {
      _displayedExpression = widget.expression;
    }
  }

  @override
  void initState() {
    super.initState();
    _displayedExpression = widget.expression;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    );
    _blinkSwitchController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 190),
    )
      ..addListener(_handleBlinkSwitchTick)
      ..addStatusListener(_handleBlinkSwitchStatus);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_disableAnimations) {
      _displayedExpression = widget.expression;
      _blinkSwitchController.stop();
    }
    _syncAnimationState();
  }

  @override
  void didUpdateWidget(covariant MisaMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.expression != oldWidget.expression) {
      if (_shouldAnimate && !_disableAnimations) {
        _blinkSwitchController.forward(from: 0.0);
      } else {
        _displayedExpression = widget.expression;
      }
    }
    _syncAnimationState();
  }

  @override
  void dispose() {
    _blinkSwitchController.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final resolvedAnimation = MisaMascot.resolveAnimation(
      _displayedExpression,
      widget.animation,
      pose: widget.pose,
    );
    final effectsVisible = widget.showSparkles ?? widget.showEffects;

    Widget painted = RepaintBoundary(
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: Listenable.merge([_controller, _blinkSwitchController]),
          builder: (context, _) {
            return CustomPaint(
              painter: _MisaPainter(
                progress: _shouldAnimate ? _controller.value : 0.0,
                expression: _displayedExpression,
                pose: widget.pose,
                animation: resolvedAnimation,
                showHat: widget.showHat,
                showEffects: effectsVisible,
                blinkOverride: _blinkSwitchOpen,
              ),
            );
          },
        ),
      ),
    );

    if (widget.onTap != null) {
      painted = GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: painted,
      );
    }

    return painted;
  }
}

class _MisaMotion {
  const _MisaMotion({
    required this.offsetX,
    required this.offsetY,
    required this.scaleX,
    required this.scaleY,
    required this.bodyTilt,
    required this.headTilt,
    required this.tailWag,
    required this.leftArmAngle,
    required this.rightArmAngle,
    required this.hatWiggle,
    required this.eyeOpen,
  });

  final double offsetX;
  final double offsetY;
  final double scaleX;
  final double scaleY;
  final double bodyTilt;
  final double headTilt;
  final double tailWag;
  final double leftArmAngle;
  final double rightArmAngle;
  final double hatWiggle;
  final double eyeOpen;
}

class _MisaPainter extends CustomPainter {
  const _MisaPainter({
    required this.progress,
    required this.expression,
    required this.pose,
    required this.animation,
    required this.showHat,
    required this.showEffects,
    this.blinkOverride,
  });

  final double progress;
  final MisaExpression expression;
  final MisaPose pose;
  final MisaAnimation animation;
  final bool showHat;
  final bool showEffects;
  final double? blinkOverride;

  _MisaMotion _computeMotion() {
    final t = progress * 2 * math.pi;

    // Periodic natural blink for open-eye expressions, overridden during a
    // blink-switch expression transition.
    final blinkPhase = progress % 1.0;
    final periodicBlink = (blinkPhase > 0.44 && blinkPhase < 0.48)
        ? 0.10
        : (blinkPhase > 0.42 && blinkPhase < 0.50 ? 0.52 : 1.0);
    final naturalBlink = blinkOverride != null
        ? math.min(periodicBlink, blinkOverride!)
        : periodicBlink;

    switch (animation) {
      case MisaAnimation.none:
        return const _MisaMotion(
          offsetX: 0,
          offsetY: 0,
          scaleX: 1,
          scaleY: 1,
          bodyTilt: 0,
          headTilt: 0,
          tailWag: 0,
          leftArmAngle: 0,
          rightArmAngle: 0,
          hatWiggle: 0,
          eyeOpen: 1,
        );
      case MisaAnimation.idle:
      case MisaAnimation.auto:
        final b = math.sin(t * 2);
        return _MisaMotion(
          offsetX: 0,
          offsetY: b * 3.0,
          scaleX: 1.0 - b * 0.014,
          scaleY: 1.0 + b * 0.016,
          bodyTilt: math.sin(t) * 0.018,
          headTilt: math.sin(t + 0.4) * 0.025,
          tailWag: math.sin(t * 3) * 0.14,
          leftArmAngle: math.sin(t * 2) * 0.08,
          rightArmAngle: math.sin(t * 2 + 0.6) * 0.12,
          hatWiggle: math.sin(t * 2) * 0.04,
          eyeOpen: naturalBlink,
        );
      case MisaAnimation.wave:
        final b = math.sin(t * 2);
        return _MisaMotion(
          offsetX: 0,
          offsetY: b * 3.2,
          scaleX: 1.0 - b * 0.015,
          scaleY: 1.0 + b * 0.018,
          bodyTilt: math.sin(t * 2) * 0.03,
          headTilt: 0.04 + math.sin(t * 2) * 0.04,
          tailWag: math.sin(t * 4) * 0.20,
          leftArmAngle: math.sin(t * 2) * 0.10,
          rightArmAngle: -0.55 + math.sin(t * 6) * 0.30,
          hatWiggle: math.sin(t * 2) * 0.06,
          eyeOpen: naturalBlink,
        );
      case MisaAnimation.jump:
        // Two energetic hops per 3.6s cycle with squash & stretch.
        final phase = (progress * 2) % 1.0;
        double offsetY = 0;
        double sx = 1.0;
        double sy = 1.0;
        if (phase < 0.16) {
          // Anticipation squash.
          final p = math.sin((phase / 0.16) * math.pi);
          offsetY = p * 2.5;
          sx = 1.0 + p * 0.07;
          sy = 1.0 - p * 0.07;
        } else if (phase < 0.68) {
          // Airborne parabola.
          final p = (phase - 0.16) / 0.52;
          final arc = math.sin(p * math.pi);
          offsetY = -arc * 16.0;
          sx = 1.0 - arc * 0.045;
          sy = 1.0 + arc * 0.055;
        } else if (phase < 0.84) {
          // Landing squash.
          final p = math.sin(((phase - 0.68) / 0.16) * math.pi);
          offsetY = p * 3.0;
          sx = 1.0 + p * 0.08;
          sy = 1.0 - p * 0.08;
        }
        return _MisaMotion(
          offsetX: 0,
          offsetY: offsetY,
          scaleX: sx,
          scaleY: sy,
          bodyTilt: math.sin(t * 2) * 0.035,
          headTilt: math.sin(t * 2) * 0.04,
          tailWag: math.sin(t * 6) * 0.24,
          leftArmAngle: math.sin(t * 4) * 0.18,
          rightArmAngle: -math.sin(t * 4) * 0.18,
          hatWiggle: math.sin(t * 4) * 0.09,
          eyeOpen: naturalBlink,
        );
      case MisaAnimation.excited:
        final b = math.sin(t * 4);
        return _MisaMotion(
          offsetX: math.sin(t * 2) * 2.0,
          offsetY: -b.abs() * 6.5,
          scaleX: 1.0 - b.abs() * 0.025,
          scaleY: 1.0 + b.abs() * 0.03,
          bodyTilt: math.sin(t * 4) * 0.045,
          headTilt: math.sin(t * 4 + 0.5) * 0.05,
          tailWag: math.sin(t * 6) * 0.26,
          leftArmAngle: math.sin(t * 4) * 0.22,
          rightArmAngle: -math.sin(t * 4) * 0.22,
          hatWiggle: math.sin(t * 4) * 0.08,
          eyeOpen: naturalBlink,
        );
      case MisaAnimation.shake:
        final vib = math.sin(t * 10);
        return _MisaMotion(
          offsetX: vib * 2.8,
          offsetY: math.sin(t * 4).abs() * -2.0,
          scaleX: 1.0 + math.sin(t * 4) * 0.02,
          scaleY: 1.0 - math.sin(t * 4) * 0.015,
          bodyTilt: vib * 0.025,
          headTilt: -vib * 0.03,
          tailWag: vib * 0.18,
          leftArmAngle: vib * 0.14,
          rightArmAngle: -vib * 0.14,
          hatWiggle: vib * 0.10,
          eyeOpen: 1.0,
        );
      case MisaAnimation.tremble:
        final shiv = math.sin(t * 12);
        final sob = math.sin(t * 2);
        return _MisaMotion(
          offsetX: shiv * 1.4,
          offsetY: 2.5 + sob * 1.8,
          scaleX: 1.0 + sob * 0.015,
          scaleY: 0.98 - sob * 0.018,
          bodyTilt: shiv * 0.012,
          headTilt: -0.04 + sob * 0.025,
          tailWag: shiv * 0.06,
          leftArmAngle: 0.12 + shiv * 0.04,
          rightArmAngle: -0.12 - shiv * 0.04,
          hatWiggle: shiv * 0.05,
          eyeOpen: 1.0,
        );
      case MisaAnimation.sway:
        final s = math.sin(t);
        return _MisaMotion(
          offsetX: s * 1.6,
          offsetY: math.sin(t * 2) * 1.8,
          scaleX: 1.0,
          scaleY: 1.0 + math.sin(t * 2) * 0.012,
          bodyTilt: s * 0.022,
          headTilt: -0.06 + s * 0.055,
          tailWag: math.sin(t * 2) * 0.08,
          leftArmAngle: s * 0.05,
          rightArmAngle: s * 0.04,
          hatWiggle: s * 0.05,
          eyeOpen: naturalBlink,
        );
      case MisaAnimation.float:
        final f = math.sin(t);
        return _MisaMotion(
          offsetX: math.sin(t * 0.5) * 1.5,
          offsetY: -5.0 + f * 5.0,
          scaleX: 1.0 - f * 0.012,
          scaleY: 1.0 + f * 0.014,
          bodyTilt: math.cos(t) * 0.028,
          headTilt: 0.05 + math.sin(t) * 0.04,
          tailWag: math.sin(t * 2) * 0.10,
          leftArmAngle: math.sin(t) * 0.10,
          rightArmAngle: -math.sin(t) * 0.10,
          hatWiggle: math.cos(t) * 0.05,
          eyeOpen: naturalBlink,
        );
      case MisaAnimation.breathe:
        final br = math.sin(t);
        return _MisaMotion(
          offsetX: 0,
          offsetY: 1.8 + br * 1.4,
          scaleX: 1.0 + br * 0.026,
          scaleY: 1.0 - br * 0.020,
          bodyTilt: br * 0.015,
          headTilt: 0.06 + br * 0.025,
          tailWag: br * 0.05,
          leftArmAngle: br * 0.05,
          rightArmAngle: -br * 0.05,
          hatWiggle: br * 0.03,
          eyeOpen: 1.0,
        );
      case MisaAnimation.droop:
        final sigh = math.sin(t);
        return _MisaMotion(
          offsetX: 0,
          offsetY: 3.5 + sigh * 1.8,
          scaleX: 1.02 + sigh * 0.014,
          scaleY: 0.97 - sigh * 0.016,
          bodyTilt: -0.02 + sigh * 0.015,
          headTilt: -0.05 + sigh * 0.02,
          tailWag: sigh * 0.04,
          leftArmAngle: 0.15 + sigh * 0.04,
          rightArmAngle: -0.15 - sigh * 0.04,
          hatWiggle: -0.04 + sigh * 0.02,
          eyeOpen: naturalBlink,
        );
      case MisaAnimation.walk:
        final step = math.sin(t * 2);
        final bob = math.sin(t * 4).abs();
        return _MisaMotion(
          offsetX: 0,
          offsetY: -bob * 4.5,
          scaleX: 1.0 + (1.0 - bob) * 0.022,
          scaleY: 1.0 - (1.0 - bob) * 0.022,
          bodyTilt: step * 0.065,
          headTilt: -step * 0.035,
          tailWag: step * 0.16,
          leftArmAngle: step * 0.22,
          rightArmAngle: -step * 0.22,
          hatWiggle: -step * 0.08,
          eyeOpen: naturalBlink,
        );
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide / 200.0;
    final motion = _computeMotion();
    final t = progress * 2 * math.pi;

    canvas.save();
    canvas.scale(s, s);

    if (animation == MisaAnimation.walk) {
      _paintWalkingProfilePose(canvas, motion, t);
      if (showEffects) {
        _drawEffects(canvas, t);
      }
      canvas.restore();
      return;
    }

    switch (pose) {
      case MisaPose.standing:
      case MisaPose.cheering:
        _paintStandingPose(canvas, motion, t, cheering: pose == MisaPose.cheering);
        break;
      case MisaPose.sitting:
        _paintSittingPose(canvas, motion, t);
        break;
      case MisaPose.meditating:
        _paintMeditatingPose(canvas, motion, t);
        break;
      case MisaPose.flying:
        _paintFlyingPose(canvas, motion, t);
        break;
      case MisaPose.lyingBack:
        _paintLyingBackPose(canvas, motion, t);
        break;
      case MisaPose.lyingBelly:
        _paintLyingBellyPose(canvas, motion, t);
        break;
      case MisaPose.peeking:
        _paintPeekingPose(canvas, motion, t);
        break;
    }

    // Expression-specific floating ambient effects.
    if (showEffects) {
      _drawEffects(canvas, t);
    }

    canvas.restore();
  }

  void _paintHeadAssembly(Canvas canvas, _MisaMotion motion, double t) {
    canvas.save();
    canvas.translate(101, 108);
    canvas.rotate(motion.headTilt);
    canvas.translate(-101, -108);

    _drawHead(canvas);
    if (showHat) {
      _drawPartyHat(canvas, motion.hatWiggle, t);
    }
    _drawFace(canvas, motion.eyeOpen, t);

    canvas.restore();
  }

  void _paintWalkingProfilePose(
    Canvas canvas,
    _MisaMotion motion,
    double t,
  ) {
    final stride = t * 2.0;
    final swing = math.sin(stride);
    final liftBack = math.max(0.0, math.cos(stride));
    final liftFront = math.max(0.0, math.cos(stride + math.pi));
    final bob = math.sin(stride * 2.0).abs();
    final stepY = -bob * 6.0;

    // Ground contact shadow responds to step height.
    final shadowScale = 1.0 - bob * 0.14;
    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(99, 181),
        width: 88 * shadowScale,
        height: 15 * shadowScale,
      ),
      Paint()
        ..color = const Color(0xFF0E2908).withValues(alpha: 0.18 - bob * 0.04)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5.0),
    );

    canvas.save();
    // Forward lean with gentle stride bounce.
    canvas.translate(100, 178 + stepY);
    canvas.rotate(0.075 + math.sin(stride * 2.0) * 0.025);
    canvas.scale(1.0 + (1.0 - bob) * 0.02, 1.0 - (1.0 - bob) * 0.02);
    canvas.translate(-100, -178);

    // Helper to draw a rounded stubby profile leg with foot.
    void drawProfileLeg({
      required Offset hip,
      required double angle,
      required double lift,
      required bool isBack,
    }) {
      canvas.save();
      canvas.translate(hip.dx, hip.dy - lift * 4.5);
      canvas.rotate(angle);

      final legRect = const Rect.fromLTWH(-12, -2, 24, 30);
      final legPath = Path()
        ..addRRect(RRect.fromRectAndRadius(legRect, const Radius.circular(12)));
      canvas.drawPath(
        legPath,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.25, -0.35),
            radius: 1.0,
            colors: isBack
                ? const [
                    Color(0xFF5FB018),
                    Color(0xFF398C0E),
                    Color(0xFF1F5D07),
                  ]
                : const [
                    Color(0xFFC0F032),
                    Color(0xFF6ECC1B),
                    Color(0xFF3C980F),
                  ],
            stops: const [0.0, 0.52, 1.0],
          ).createShader(legRect),
      );

      // Cute rounded toe bulge pointing right (direction of travel).
      final footRect = Rect.fromCenter(
        center: const Offset(7, 25),
        width: 24,
        height: 15,
      );
      canvas.drawOval(
        footRect,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.2, -0.35),
            radius: 1.0,
            colors: isBack
                ? const [
                    Color(0xFF5FB018),
                    Color(0xFF35830C),
                    Color(0xFF1C5606),
                  ]
                : const [
                    Color(0xFFC7F539),
                    Color(0xFF6BC91A),
                    Color(0xFF378F0D),
                  ],
            stops: const [0.0, 0.55, 1.0],
          ).createShader(footRect),
      );
      if (!isBack) {
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(8, 21), width: 10, height: 5),
          Paint()
            ..color = const Color(0xFFF3FFAC).withValues(alpha: 0.42)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2),
        );
      }

      canvas.restore();
    }

    // Helper for chubby teardrop profile arms.
    void drawProfileArm({
      required Offset shoulder,
      required double angle,
      required bool isBack,
    }) {
      canvas.save();
      canvas.translate(shoulder.dx, shoulder.dy);
      canvas.rotate(angle);
      final armRect = const Rect.fromLTWH(-7, -2, 15, 28);
      canvas.drawRRect(
        RRect.fromRectAndRadius(armRect, const Radius.circular(8)),
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.2, -0.3),
            radius: 1.0,
            colors: isBack
                ? const [
                    Color(0xFF5EB018),
                    Color(0xFF37870D),
                    Color(0xFF1D5806),
                  ]
                : const [
                    Color(0xFFC4F336),
                    Color(0xFF6CCA1A),
                    Color(0xFF3B960F),
                  ],
            stops: const [0.0, 0.52, 1.0],
          ).createShader(armRect),
      );
      canvas.restore();
    }

    // 1. Back leg & back arm (opposite phase for realistic gait).
    drawProfileLeg(
      hip: const Offset(96, 150),
      angle: -swing * 0.42,
      lift: liftBack,
      isBack: true,
    );
    drawProfileArm(
      shoulder: const Offset(115, 118),
      angle: swing * 0.44 - 0.15,
      isBack: true,
    );

    // 2. Curved tail trailing to the left, wagging with stride.
    canvas.save();
    canvas.translate(76, 148);
    canvas.rotate(swing * 0.14 - 0.08);
    final tailPath = Path()
      ..moveTo(4, -10)
      ..cubicTo(-16, -8, -32, -16, -42, -28)
      ..cubicTo(-36, -6, -24, 14, -4, 18)
      ..close();
    canvas.drawPath(
      tailPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFC2F134),
            Color(0xFF66C319),
            Color(0xFF2D820B),
          ],
          stops: [0.0, 0.55, 1.0],
        ).createShader(const Rect.fromLTWH(-44, -28, 50, 48)),
    );
    canvas.drawOval(
      const Rect.fromLTWH(-28, -14, 16, 6),
      Paint()
        ..color = const Color(0xFFF3FFAC).withValues(alpha: 0.40)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.8),
    );
    canvas.restore();

    // 3. 4 glossy dorsal spines hugging the back of the head & neck.
    _drawGlossySpine(
      canvas,
      center: const Offset(63, 74),
      rx: 10.5,
      ry: 7.5,
      rotation: -0.42,
      highlightColor: const Color(0xFFFF7A6E),
      midColor: const Color(0xFFFF332B),
      shadowColor: const Color(0xFFAD110C),
    );
    _drawGlossySpine(
      canvas,
      center: const Offset(56, 92),
      rx: 10.0,
      ry: 7.2,
      rotation: -0.25,
      highlightColor: const Color(0xFFFFF08A),
      midColor: const Color(0xFFFFD422),
      shadowColor: const Color(0xFFB88700),
    );
    _drawGlossySpine(
      canvas,
      center: const Offset(58, 111),
      rx: 9.2,
      ry: 6.8,
      rotation: -0.10,
      highlightColor: const Color(0xFFFFC1DA),
      midColor: const Color(0xFFFF86B6),
      shadowColor: const Color(0xFFB83E72),
    );
    _drawGlossySpine(
      canvas,
      center: const Offset(64, 128),
      rx: 8.6,
      ry: 6.2,
      rotation: 0.06,
      highlightColor: const Color(0xFFFF8FC0),
      midColor: const Color(0xFFFF4B8E),
      shadowColor: const Color(0xFFA81A53),
    );

    // 4. Side-profile pear torso facing right.
    final bodyPath = Path()
      ..moveTo(74, 102)
      ..cubicTo(58, 122, 60, 156, 82, 166)
      ..cubicTo(100, 174, 124, 168, 132, 152)
      ..cubicTo(140, 134, 134, 110, 118, 98)
      ..close();
    canvas.drawPath(
      bodyPath,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.35),
          radius: 1.15,
          colors: [
            Color(0xFFCCF53E),
            Color(0xFF7FD721),
            Color(0xFF4BB414),
            Color(0xFF287A0B),
          ],
          stops: [0.0, 0.34, 0.72, 1.0],
        ).createShader(const Rect.fromLTWH(58, 96, 82, 78)),
    );

    // Soft cream belly curve along the right/front side.
    final bellyPath = Path()
      ..moveTo(116, 108)
      ..cubicTo(132, 120, 135, 146, 122, 160)
      ..cubicTo(110, 168, 98, 164, 96, 150)
      ..cubicTo(94, 132, 102, 114, 116, 108)
      ..close();
    canvas.drawPath(
      bellyPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFFFFF), Color(0xFFE5F0DC), Color(0xFFC9D8BF)],
          stops: [0.0, 0.62, 1.0],
        ).createShader(const Rect.fromLTWH(94, 108, 42, 56)),
    );

    // Soft ambient occlusion shadow under the chin.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(110, 111), width: 34, height: 11),
      Paint()
        ..color = const Color(0xFF1D5907).withValues(alpha: 0.20)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.8),
    );

    // 5. Front leg (swings opposite the back leg).
    drawProfileLeg(
      hip: const Offset(102, 151),
      angle: swing * 0.44,
      lift: liftFront,
      isBack: false,
    );

    // 6. Side-profile head & cute snout facing right.
    canvas.save();
    canvas.translate(100, 102);
    canvas.rotate(-swing * 0.03 + 0.02);
    canvas.translate(-100, -102);

    final headPath = Path()
      ..moveTo(64, 84)
      ..cubicTo(62, 54, 86, 40, 112, 44)
      ..cubicTo(132, 48, 146, 62, 150, 76)
      ..cubicTo(156, 84, 154, 98, 142, 104)
      ..cubicTo(126, 112, 94, 114, 76, 106)
      ..cubicTo(66, 102, 64, 94, 64, 84)
      ..close();
    canvas.drawPath(
      headPath,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.28, -0.45),
          radius: 1.15,
          colors: [
            Color(0xFFCCF53E),
            Color(0xFF7FD721),
            Color(0xFF4BB414),
            Color(0xFF287A0B),
          ],
          stops: [0.0, 0.34, 0.72, 1.0],
        ).createShader(const Rect.fromLTWH(62, 40, 94, 74)),
    );

    // Forehead specular highlight.
    canvas.save();
    canvas.translate(96, 56);
    canvas.rotate(-0.32);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 32, height: 14),
      Paint()
        ..color = const Color(0xFFF3FFAC).withValues(alpha: 0.44)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.2),
    );
    canvas.restore();

    // Party hat on top of the head with gentle stride sway.
    if (showHat) {
      canvas.save();
      canvas.translate(98, 48);
      canvas.rotate(-0.18);
      canvas.translate(-98, -48);
      _drawPartyHat(canvas, -swing * 0.09, t);
      canvas.restore();
    }

    // Profile face: starry eye, rosy cheek, cute nostril & happy smile.
    final eyeCenter = const Offset(121, 78);
    if (motion.eyeOpen < 0.25) {
      canvas.drawArc(
        Rect.fromCenter(center: eyeCenter, width: 15, height: 10),
        0.15,
        math.pi - 0.30,
        false,
        Paint()
          ..color = const Color(0xFF1F2B1E)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.8
          ..strokeCap = StrokeCap.round,
      );
    } else {
      _drawStarryDarkEye(
        canvas,
        eyeCenter,
        motion.eyeOpen,
        isLeft: false,
        withStar: expression == MisaExpression.amazed,
        radius: 9.8,
      );
    }

    // Rosy cheek below eye.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(112, 91), width: 16, height: 9.5),
      Paint()
        ..color = const Color(0xFFFF7AA2).withValues(alpha: 0.48)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2),
    );

    // Cute tiny nostril near snout tip.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(145, 81), width: 3.6, height: 2.6),
      Paint()..color = const Color(0xFF286E0A).withValues(alpha: 0.65),
    );

    // Cheerful profile smile.
    final smilePath = Path()
      ..moveTo(126, 94)
      ..quadraticBezierTo(136, 99, 146, 92);
    canvas.drawPath(
      smilePath,
      Paint()
        ..color = const Color(0xFF1F2B1E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );

    canvas.restore();

    // 7. Front arm swings opposite the front leg.
    drawProfileArm(
      shoulder: const Offset(99, 121),
      angle: -swing * 0.46 + 0.08,
      isBack: false,
    );

    canvas.restore();
  }

  void _paintStandingPose(
    Canvas canvas,
    _MisaMotion motion,
    double t, {
    required bool cheering,
  }) {
    _drawGroundShadow(canvas, motion);

    canvas.save();
    canvas.translate(100 + motion.offsetX, 178 + motion.offsetY);
    canvas.rotate(motion.bodyTilt);
    canvas.scale(motion.scaleX, motion.scaleY);
    canvas.translate(-100, -178);

    _drawTail(canvas, motion.tailWag + (cheering ? 0.14 : 0.0));
    _drawBackSpines(canvas, motion.headTilt);
    _drawLowerBodyAndFeet(canvas);
    _drawBelly(canvas);

    if (cheering) {
      _drawPoseArm(
        canvas,
        pivot: const Offset(61, 121),
        angle: 0.96 + motion.leftArmAngle,
        length: 28,
        isLeft: true,
      );
      _drawPoseArm(
        canvas,
        pivot: const Offset(141, 121),
        angle: -0.96 + motion.rightArmAngle,
        length: 28,
        isLeft: false,
      );
    } else {
      _drawLeftArm(canvas, motion.leftArmAngle);
    }

    final rightArmInFront =
        !cheering &&
        (expression == MisaExpression.thinking ||
            expression == MisaExpression.cool);
    if (!cheering && !rightArmInFront) {
      _drawRightArm(canvas, motion.rightArmAngle);
    }

    _paintHeadAssembly(canvas, motion, t);

    if (rightArmInFront) {
      _drawRightArm(canvas, motion.rightArmAngle);
    }

    canvas.restore();
  }

  void _paintSittingPose(Canvas canvas, _MisaMotion motion, double t) {
    // Wider, grounded seated shadow.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(101 + motion.offsetX * 0.5, 180),
        width: 112,
        height: 18,
      ),
      Paint()
        ..color = const Color(0xFF0E2908).withValues(alpha: 0.18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5.5),
    );

    canvas.save();
    canvas.translate(100 + motion.offsetX, 178 + motion.offsetY * 0.5 + 4);
    canvas.rotate(motion.bodyTilt * 0.7);
    canvas.scale(motion.scaleX, motion.scaleY);
    canvas.translate(-100, -178);

    // Tail resting out to the left.
    _drawTail(canvas, motion.tailWag * 0.7 - 0.15);
    _drawBackSpines(canvas, motion.headTilt);

    // Plump seated torso (rounder bottom, slightly wider hips).
    final sitBody = Path()
      ..moveTo(64, 108)
      ..cubicTo(50, 126, 48, 158, 66, 172)
      ..cubicTo(82, 180, 120, 180, 136, 172)
      ..cubicTo(154, 158, 152, 126, 138, 108)
      ..close();
    canvas.drawPath(
      sitBody,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.4, -0.35),
          radius: 1.15,
          colors: [
            Color(0xFFC0F032),
            Color(0xFF70CE1C),
            Color(0xFF42A412),
            Color(0xFF246F09),
          ],
          stops: [0.0, 0.36, 0.74, 1.0],
        ).createShader(const Rect.fromLTWH(48, 106, 106, 76)),
    );

    _drawBelly(canvas);

    // Arms (expression-aware).
    _drawLeftArm(canvas, motion.leftArmAngle);
    final rightArmInFront =
        expression == MisaExpression.thinking ||
        expression == MisaExpression.cool;
    if (!rightArmInFront) {
      _drawRightArm(canvas, motion.rightArmAngle);
    }

    // Two cute stubby seated feet kicked forward with soft paw pads!
    _drawSeatedFoot(canvas, const Offset(72, 169), angle: -0.26);
    _drawSeatedFoot(canvas, const Offset(130, 169), angle: 0.26);

    _paintHeadAssembly(canvas, motion, t);

    if (rightArmInFront) {
      _drawRightArm(canvas, motion.rightArmAngle);
    }

    canvas.restore();
  }

  void _drawSeatedFoot(Canvas canvas, Offset center, {required double angle}) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);

    // Contact shadow behind foot.
    canvas.drawOval(
      const Rect.fromLTWH(-15, 2, 30, 12),
      Paint()
        ..color = const Color(0xFF154705).withValues(alpha: 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );

    // Chubby rounded foot.
    final footRect = const Rect.fromLTWH(-14.5, -11, 29, 22);
    canvas.drawOval(
      footRect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.35),
          colors: [
            Color(0xFFBDF038),
            Color(0xFF69C91B),
            Color(0xFF399410),
          ],
        ).createShader(footRect),
    );

    // Soft cream-sage oval footpad facing forward.
    canvas.drawOval(
      const Rect.fromLTWH(-9.5, -6.5, 19, 14),
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.2, -0.2),
          colors: [Color(0xFFF6FBE8), Color(0xFFD5E6C3)],
        ).createShader(const Rect.fromLTWH(-9.5, -6.5, 19, 14)),
    );

    canvas.restore();
  }

  void _paintMeditatingPose(Canvas canvas, _MisaMotion motion, double t) {
    final floatY = -8.0 + motion.offsetY;

    // Soft distant ground shadow + serene glowing zen aura ring.
    final shadowScale = (0.78 - (-floatY) / 80.0).clamp(0.55, 0.92);
    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(101, 184),
        width: 84 * shadowScale,
        height: 13 * shadowScale,
      ),
      Paint()
        ..color = const Color(0xFF0E2908).withValues(alpha: 0.12)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6.0),
    );

    // Pulsing zen meditation aura rings around Misa.
    final auraPulse = 1.0 + math.sin(t * 2) * 0.05;
    canvas.drawCircle(
      Offset(101, 118 + floatY * 0.6),
      64 * auraPulse,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF34D399).withValues(alpha: 0.14),
            const Color(0xFFFBBF24).withValues(alpha: 0.08),
            const Color(0xFF34D399).withValues(alpha: 0.0),
          ],
        ).createShader(
          Rect.fromCircle(center: Offset(101, 118 + floatY * 0.6), radius: 68),
        ),
    );

    canvas.save();
    canvas.translate(100 + motion.offsetX * 0.4, 174 + floatY);
    canvas.rotate(motion.bodyTilt * 0.5);
    canvas.scale(motion.scaleX, motion.scaleY);
    canvas.translate(-100, -174);

    _drawTail(canvas, motion.tailWag * 0.5 - 0.1);
    _drawBackSpines(canvas, motion.headTilt * 0.6);

    // Seated lotus torso.
    final lotusBody = Path()
      ..moveTo(65, 108)
      ..cubicTo(52, 125, 51, 155, 68, 169)
      ..cubicTo(84, 177, 118, 177, 134, 169)
      ..cubicTo(151, 155, 150, 125, 137, 108)
      ..close();
    canvas.drawPath(
      lotusBody,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.38, -0.35),
          radius: 1.12,
          colors: [
            Color(0xFFC0F032),
            Color(0xFF70CE1C),
            Color(0xFF42A412),
            Color(0xFF246F09),
          ],
          stops: [0.0, 0.36, 0.74, 1.0],
        ).createShader(const Rect.fromLTWH(50, 106, 102, 74)),
    );

    _drawBelly(canvas);

    // Cross-legged lotus feet folded neatly in front.
    for (final isLeft in [true, false]) {
      canvas.save();
      canvas.translate(isLeft ? 80 : 122, 166);
      canvas.rotate(isLeft ? 0.30 : -0.30);
      final legRect = const Rect.fromLTWH(-18, -9, 36, 18);
      canvas.drawRRect(
        RRect.fromRectAndRadius(legRect, const Radius.circular(9)),
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.25, -0.35),
            colors: [
              Color(0xFFBDF038),
              Color(0xFF66C71B),
              Color(0xFF348D0F),
            ],
          ).createShader(legRect),
      );
      canvas.restore();
    }

    // Meditating arms curved gently down onto knees with zen energy orbs.
    for (final isLeft in [true, false]) {
      canvas.save();
      canvas.translate(isLeft ? 63 : 139, 126);
      canvas.rotate(isLeft ? -0.92 : 0.92);
      final armRect = Rect.fromLTWH(isLeft ? -22 : -4, -8.5, 26, 17);
      canvas.drawRRect(
        RRect.fromRectAndRadius(armRect, const Radius.circular(8.5)),
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.25, -0.4),
            colors: [
              Color(0xFFC5F340),
              Color(0xFF6CC91B),
              Color(0xFF36910F),
            ],
          ).createShader(armRect),
      );
      canvas.restore();

      // Subtle glowing zen sparkle above each resting hand.
      final orbPos = Offset(isLeft ? 54 : 148, 146 + math.sin(t * 2) * 1.5);
      canvas.drawCircle(
        orbPos,
        4.2,
        Paint()
          ..color = const Color(0xFFFDE68A).withValues(alpha: 0.72)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
      );
    }

    _paintHeadAssembly(canvas, motion, t);

    canvas.restore();
  }

  void _paintFlyingPose(Canvas canvas, _MisaMotion motion, double t) {
    final floatY = -12.0 + motion.offsetY;

    // Small distant ground shadow far below.
    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(102, 187),
        width: 64,
        height: 10,
      ),
      Paint()
        ..color = const Color(0xFF0E2908).withValues(alpha: 0.10)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6.0),
    );

    // Animated air-stream wind lines trailing behind Misa.
    final windPaint = Paint()
      ..color = const Color(0xFF7DD3FC).withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    final windShift = math.sin(t * 4) * 4.0;
    canvas.drawLine(
      Offset(22 + windShift, 150),
      Offset(46 + windShift, 138),
      windPaint,
    );
    canvas.drawLine(
      Offset(18 - windShift * 0.7, 166),
      Offset(44 - windShift * 0.7, 154),
      windPaint..strokeWidth = 2.0,
    );
    canvas.drawLine(
      Offset(152 + windShift * 0.5, 164),
      Offset(172 + windShift * 0.5, 154),
      windPaint..strokeWidth = 2.0,
    );

    canvas.save();
    canvas.translate(102 + motion.offsetX, 118 + floatY);
    canvas.rotate(0.16 + motion.bodyTilt);
    canvas.scale(motion.scaleX, motion.scaleY);
    canvas.translate(-102, -118);

    // Flowing superhero mini red cape fluttering behind shoulders!
    final capeSway = math.sin(t * 5) * 4.5;
    final capePath = Path()
      ..moveTo(64, 112)
      ..cubicTo(42, 122, 26, 140 + capeSway, 22, 158 + capeSway)
      ..quadraticBezierTo(44, 164 + capeSway * 0.5, 68, 152)
      ..close();
    canvas.drawPath(
      capePath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFFFF4B4B), Color(0xFFDC2626), Color(0xFF991B1B)],
        ).createShader(const Rect.fromLTWH(20, 110, 52, 56)),
    );

    // Tail streaming straight back.
    _drawTail(canvas, -0.22 + motion.tailWag * 1.1);
    _drawBackSpines(canvas, motion.headTilt);

    // Airborne body + trailing stubby feet kicking behind.
    final flyBody = Path()
      ..moveTo(65, 108)
      ..cubicTo(53, 126, 52, 150, 62, 164)
      ..cubicTo(58, 173, 64, 181, 74, 178)
      ..cubicTo(84, 175, 88, 169, 92, 166)
      ..cubicTo(98, 168, 106, 168, 112, 166)
      ..cubicTo(116, 172, 122, 179, 132, 176)
      ..cubicTo(142, 173, 142, 164, 138, 158)
      ..cubicTo(149, 144, 148, 124, 137, 108)
      ..close();
    canvas.drawPath(
      flyBody,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.4, -0.35),
          radius: 1.15,
          colors: [
            Color(0xFFC0F032),
            Color(0xFF70CE1C),
            Color(0xFF42A412),
            Color(0xFF246F09),
          ],
          stops: [0.0, 0.36, 0.74, 1.0],
        ).createShader(const Rect.fromLTWH(50, 106, 100, 76)),
    );

    _drawBelly(canvas);

    // Outstretched flying arms!
    _drawPoseArm(
      canvas,
      pivot: const Offset(62, 122),
      angle: 0.62 + motion.leftArmAngle,
      length: 28,
      isLeft: true,
    );
    _drawPoseArm(
      canvas,
      pivot: const Offset(140, 120),
      angle: -0.78 + motion.rightArmAngle,
      length: 29,
      isLeft: false,
    );

    _paintHeadAssembly(canvas, motion, t);

    canvas.restore();
  }

  /// Lying flat on back (telentang) with belly facing upward, legs kicking
  /// playfully on the right, and head propped up on the left so all 16
  /// expressions stay clearly visible!
  void _paintLyingBackPose(Canvas canvas, _MisaMotion motion, double t) {
    // Wide horizontal ground shadow underneath.
    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(102, 162),
        width: 138,
        height: 16,
      ),
      Paint()
        ..color = const Color(0xFF0E2908).withValues(alpha: 0.17)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5.5),
    );

    final kick = math.sin(t * 3) * 0.16;

    canvas.save();
    canvas.translate(0, motion.offsetY * 0.45);

    // Tail poking out at far right-bottom.
    canvas.save();
    canvas.translate(154, 144);
    canvas.rotate(0.45 + motion.tailWag * 0.5);
    final tailPath = Path()
      ..moveTo(-4, -8)
      ..cubicTo(8, -10, 18, -14, 24, -20)
      ..cubicTo(28, -22, 31, -16, 27, -9)
      ..cubicTo(20, 4, 8, 10, -6, 10)
      ..close();
    canvas.drawPath(
      tailPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFCFF43C), Color(0xFF56B917), Color(0xFF28740A)],
        ).createShader(const Rect.fromLTWH(-6, -24, 38, 36)),
    );
    canvas.restore();

    // Glossy dorsal spines resting along the back underside!
    _drawGlossySpine(
      canvas,
      center: const Offset(92, 154),
      rx: 9.5,
      ry: 8.5,
      rotation: 0.1,
      highlightColor: const Color(0xFFFF7A70),
      midColor: const Color(0xFFFF332B),
      shadowColor: const Color(0xFFB51614),
    );
    _drawGlossySpine(
      canvas,
      center: const Offset(110, 156),
      rx: 9.0,
      ry: 8.0,
      rotation: 0.05,
      highlightColor: const Color(0xFFFFF394),
      midColor: const Color(0xFFFFD422),
      shadowColor: const Color(0xFFD68908),
    );
    _drawGlossySpine(
      canvas,
      center: const Offset(127, 155),
      rx: 8.5,
      ry: 7.8,
      rotation: -0.05,
      highlightColor: const Color(0xFFFFC8DF),
      midColor: const Color(0xFFFF86B6),
      shadowColor: const Color(0xFFD63B7E),
    );

    // Back leg kicking up playfully behind the front leg.
    canvas.save();
    canvas.translate(148, 128);
    canvas.rotate(-0.62 - kick);
    final backLeg = const Rect.fromLTWH(-9, -22, 18, 28);
    canvas.drawRRect(
      RRect.fromRectAndRadius(backLeg, const Radius.circular(9)),
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.3),
          colors: [Color(0xFFA7EA33), Color(0xFF53B616), Color(0xFF28720A)],
        ).createShader(backLeg),
    );
    canvas.restore();

    // Horizontal plump body lying on its back.
    final bodyRect = const Rect.fromLTWH(80, 104, 80, 52);
    canvas.drawOval(
      bodyRect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.2, -0.45),
          radius: 1.05,
          colors: [
            Color(0xFFC2F134),
            Color(0xFF70CE1C),
            Color(0xFF40A111),
            Color(0xFF246E09),
          ],
          stops: [0.0, 0.35, 0.72, 1.0],
        ).createShader(bodyRect),
    );

    // Cream belly curving upward toward the sky!
    final skyBelly = const Rect.fromLTWH(92, 102, 58, 34);
    canvas.drawOval(
      skyBelly,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.15, -0.35),
          colors: [
            Color(0xFFFFFFFF),
            Color(0xFFF6FBF2),
            Color(0xFFD4E2CA),
          ],
        ).createShader(skyBelly),
    );

    // Front leg kicking happily up on the right.
    canvas.save();
    canvas.translate(154, 134);
    canvas.rotate(-0.32 + kick);
    final frontLeg = const Rect.fromLTWH(-9.5, -24, 19, 30);
    canvas.drawRRect(
      RRect.fromRectAndRadius(frontLeg, const Radius.circular(9.5)),
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.35),
          colors: [Color(0xFFC6F33E), Color(0xFF69C81B), Color(0xFF338C0E)],
        ).createShader(frontLeg),
    );
    canvas.restore();

    // Relaxed arm resting up on belly.
    canvas.save();
    canvas.translate(112, 128);
    canvas.rotate(-0.75 + motion.rightArmAngle * 0.6);
    final bellyArm = const Rect.fromLTWH(-7, -18, 15, 24);
    canvas.drawRRect(
      RRect.fromRectAndRadius(bellyArm, const Radius.circular(7.5)),
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.25, -0.35),
          colors: [Color(0xFFC9F440), Color(0xFF6BCB1B), Color(0xFF36910F)],
        ).createShader(bellyArm),
    );
    canvas.restore();

    // Head propped up on the left side facing viewer so all 16 expressions shine!
    canvas.save();
    canvas.translate(72, 114);
    canvas.rotate(-0.22 + motion.headTilt * 0.6);
    canvas.scale(0.92, 0.92);
    canvas.translate(-101, -92);
    _drawBackSpines(canvas, 0);
    _drawHead(canvas);
    if (showHat) {
      _drawPartyHat(canvas, motion.hatWiggle, t);
    }
    _drawFace(canvas, motion.eyeOpen, t);
    canvas.restore();

    canvas.restore();
  }

  /// Lying cozily on belly (tengkurap / rebahan), inspired by `tidur_malam.png`.
  void _paintLyingBellyPose(Canvas canvas, _MisaMotion motion, double t) {
    // Wide cozy ground shadow.
    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(102, 165),
        width: 142,
        height: 16,
      ),
      Paint()
        ..color = const Color(0xFF0E2908).withValues(alpha: 0.18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5.5),
    );

    canvas.save();
    canvas.translate(0, motion.offsetY * 0.45);

    // Cute tail flicking up on the far right.
    canvas.save();
    canvas.translate(154, 146);
    canvas.rotate(-0.18 + motion.tailWag * 0.7);
    final tailPath = Path()
      ..moveTo(-6, -8)
      ..cubicTo(10, -8, 22, -14, 28, -24)
      ..cubicTo(32, -26, 35, -20, 31, -11)
      ..cubicTo(24, 4, 10, 12, -8, 12)
      ..close();
    canvas.drawPath(
      tailPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFCFF43C), Color(0xFF66C71A), Color(0xFF28740A)],
        ).createShader(const Rect.fromLTWH(-8, -26, 44, 40)),
    );
    canvas.restore();

    // Extra cute dorsal spines along the lying back ridge (just like tidur_malam.png!).
    _drawGlossySpine(
      canvas,
      center: const Offset(115, 114),
      rx: 9.0,
      ry: 10.0,
      rotation: 0.15,
      highlightColor: const Color(0xFFFF7A70),
      midColor: const Color(0xFFFF332B),
      shadowColor: const Color(0xFFB51614),
    );
    _drawGlossySpine(
      canvas,
      center: const Offset(132, 117),
      rx: 8.8,
      ry: 9.5,
      rotation: 0.30,
      highlightColor: const Color(0xFFFFF394),
      midColor: const Color(0xFFFFD422),
      shadowColor: const Color(0xFFD68908),
    );
    _drawGlossySpine(
      canvas,
      center: const Offset(147, 125),
      rx: 8.2,
      ry: 8.8,
      rotation: 0.45,
      highlightColor: const Color(0xFFFFC8DF),
      midColor: const Color(0xFFFF86B6),
      shadowColor: const Color(0xFFD63B7E),
    );

    // Horizontal plump tummy-down torso.
    final bodyRect = const Rect.fromLTWH(84, 114, 78, 48);
    canvas.drawOval(
      bodyRect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.25, -0.45),
          radius: 1.05,
          colors: [
            Color(0xFFC2F134),
            Color(0xFF70CE1C),
            Color(0xFF40A111),
            Color(0xFF246E09),
          ],
          stops: [0.0, 0.35, 0.72, 1.0],
        ).createShader(bodyRect),
    );

    // Subtle cream underside belly strip along the bottom edge.
    canvas.drawOval(
      const Rect.fromLTWH(98, 151, 52, 11),
      Paint()..color = const Color(0xFFEFF6E8),
    );

    // Tucked chubby hind leg resting on the right.
    final hindLeg = const Rect.fromLTWH(132, 140, 28, 22);
    canvas.drawOval(
      hindLeg,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.35),
          colors: [Color(0xFFBDF038), Color(0xFF66C71B), Color(0xFF31880E)],
        ).createShader(hindLeg),
    );

    // Head resting comfortably on the left-front facing viewer.
    canvas.save();
    canvas.translate(76, 116);
    canvas.rotate(0.06 + motion.headTilt * 0.5);
    canvas.scale(0.94, 0.94);
    canvas.translate(-101, -92);
    _drawBackSpines(canvas, 0);
    _drawHead(canvas);
    if (showHat) {
      _drawPartyHat(canvas, motion.hatWiggle, t);
    }
    _drawFace(canvas, motion.eyeOpen, t);
    canvas.restore();

    // Two cozy front paws tucked right under the chin!
    for (final pawX in [56.0, 96.0]) {
      final pawRect = Rect.fromCenter(
        center: Offset(pawX, 155),
        width: 24,
        height: 15,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(pawRect, const Radius.circular(7.5)),
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.3, -0.35),
            colors: [
              Color(0xFFCCF53E),
              Color(0xFF6DCA1B),
              Color(0xFF358E0F),
            ],
          ).createShader(pawRect),
      );
    }

    canvas.restore();
  }

  /// Cute peeking pose (mengintip) over a bottom ledge/card edge!
  void _paintPeekingPose(Canvas canvas, _MisaMotion motion, double t) {
    const ledgeY = 156.0;

    // Clip Misa's head neatly at the bottom ledge line.
    canvas.save();
    canvas.clipRect(const Rect.fromLTWH(0, 0, 200, ledgeY));

    canvas.save();
    canvas.translate(motion.offsetX * 0.6, 36 + motion.offsetY * 0.7);
    _drawBackSpines(canvas, motion.headTilt);
    _paintHeadAssembly(canvas, motion, t);
    canvas.restore();

    canvas.restore();

    // Subtle soft ledge horizon shadow.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(34, ledgeY - 2, 134, 5),
        const Radius.circular(2.5),
      ),
      Paint()
        ..color = const Color(0xFF0E2908).withValues(alpha: 0.14)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );

    // Two adorable chubby paws gripping over the ledge edge!
    for (final isLeft in [true, false]) {
      final pawCenter = Offset(
        (isLeft ? 64.0 : 138.0) + motion.offsetX * 0.3,
        ledgeY + 1 + motion.offsetY * 0.25,
      );
      final pawRect = Rect.fromCenter(center: pawCenter, width: 25, height: 17);
      canvas.drawRRect(
        RRect.fromRectAndRadius(pawRect, const Radius.circular(8.5)),
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.3, -0.4),
            colors: [
              Color(0xFFCCF53E),
              Color(0xFF6ECA1B),
              Color(0xFF338C0E),
            ],
          ).createShader(pawRect),
      );
      // Soft specular highlight on top of each paw.
      canvas.drawOval(
        Rect.fromCenter(
          center: pawCenter + const Offset(-2, -3.5),
          width: 11,
          height: 4.2,
        ),
        Paint()
          ..color = const Color(0xFFF3FFAC).withValues(alpha: 0.45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2),
      );
    }
  }

  void _drawPoseArm(
    Canvas canvas, {
    required Offset pivot,
    required double angle,
    required double length,
    required bool isLeft,
  }) {
    canvas.save();
    canvas.translate(pivot.dx, pivot.dy);
    canvas.rotate(angle);

    final armRect = isLeft
        ? Rect.fromLTWH(-length + 6, -9.5, length, 19)
        : Rect.fromLTWH(-6, -9.5, length, 19);
    canvas.drawRRect(
      RRect.fromRectAndRadius(armRect, const Radius.circular(9.5)),
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.45),
          radius: 1.05,
          colors: [
            Color(0xFFC8F43D),
            Color(0xFF6ECA1C),
            Color(0xFF3D9B11),
            Color(0xFF256D09),
          ],
          stops: [0.0, 0.38, 0.78, 1.0],
        ).createShader(armRect),
    );
    canvas.restore();
  }

  void _drawGroundShadow(Canvas canvas, _MisaMotion motion) {
    final lift = (-motion.offsetY).clamp(-6.0, 24.0);
    final scale = (1.0 - lift / 52.0).clamp(0.55, 1.12);
    final alpha = (0.18 - lift * 0.0045).clamp(0.06, 0.22);

    // Soft wide ambient ground shadow.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(101 + motion.offsetX * 0.5, 181),
        width: 96 * scale,
        height: 16 * scale,
      ),
      Paint()
        ..color = const Color(0xFF0E2908).withValues(alpha: alpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5.5),
    );

    // Tighter contact shadows right under each foot.
    final contactPaint = Paint()
      ..color = const Color(0xFF0E2908).withValues(alpha: alpha * 1.15)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(78 + motion.offsetX * 0.7, 180),
        width: 28 * scale,
        height: 7 * scale,
      ),
      contactPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(124 + motion.offsetX * 0.7, 180),
        width: 28 * scale,
        height: 7 * scale,
      ),
      contactPaint,
    );
  }

  void _drawTail(Canvas canvas, double tailWag) {
    canvas.save();
    canvas.translate(64, 152);
    canvas.rotate(tailWag);

    final tailPath = Path()
      ..moveTo(4, -10)
      ..cubicTo(-8, -8, -18, -12, -26, -20)
      ..cubicTo(-30, -23, -34, -18, -31, -11)
      ..cubicTo(-26, 2, -12, 12, 6, 12)
      ..close();

    // Base 3D tail gradient (warm sunlit chartreuse top -> deep green underside).
    canvas.drawPath(
      tailPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFCFF43C),
            Color(0xFF72CF1D),
            Color(0xFF3E9E11),
            Color(0xFF28740A),
          ],
          stops: [0.0, 0.35, 0.75, 1.0],
        ).createShader(const Rect.fromLTWH(-34, -24, 42, 38)),
    );

    // Subtle top rim sheen on tail.
    canvas.save();
    canvas.clipPath(tailPath);
    canvas.drawOval(
      const Rect.fromLTWH(-29, -20, 22, 8),
      Paint()
        ..color = const Color(0xFFF1FFA6).withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );
    canvas.restore();

    canvas.restore();
  }

  void _drawBackSpines(Canvas canvas, double headTilt) {
    canvas.save();
    canvas.translate(101, 108);
    canvas.rotate(headTilt);
    canvas.translate(-101, -108);

    // Matches the exact 4 glossy jelly spines from senang_biru / berpikir_krem.
    _drawGlossySpine(
      canvas,
      center: const Offset(76, 56),
      rx: 11.5,
      ry: 13.0,
      rotation: -0.35,
      highlightColor: const Color(0xFFFF7A70),
      midColor: const Color(0xFFFF332B),
      shadowColor: const Color(0xFFB51614),
    );
    _drawGlossySpine(
      canvas,
      center: const Offset(64, 71),
      rx: 10.5,
      ry: 12.2,
      rotation: -0.58,
      highlightColor: const Color(0xFFFFF394),
      midColor: const Color(0xFFFFD422),
      shadowColor: const Color(0xFFD68908),
    );
    _drawGlossySpine(
      canvas,
      center: const Offset(56, 89),
      rx: 10.5,
      ry: 12.0,
      rotation: -0.78,
      highlightColor: const Color(0xFFFFC8DF),
      midColor: const Color(0xFFFF86B6),
      shadowColor: const Color(0xFFD63B7E),
    );
    _drawGlossySpine(
      canvas,
      center: const Offset(55, 108),
      rx: 10.0,
      ry: 11.5,
      rotation: -0.92,
      highlightColor: const Color(0xFFFF9CC0),
      midColor: const Color(0xFFFF4B8E),
      shadowColor: const Color(0xFFB81B5A),
    );

    canvas.restore();
  }

  void _drawGlossySpine(
    Canvas canvas, {
    required Offset center,
    required double rx,
    required double ry,
    required double rotation,
    required Color highlightColor,
    required Color midColor,
    required Color shadowColor,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);

    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: rx * 2,
      height: ry * 2,
    );

    // 3D jelly radial gradient.
    canvas.drawOval(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.35),
          radius: 0.95,
          colors: [highlightColor, midColor, shadowColor],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(rect),
    );

    // Crisp glossy specular pill on upper-left of each spine.
    canvas.save();
    canvas.translate(-rx * 0.32, -ry * 0.25);
    canvas.rotate(-0.25);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: rx * 0.42, height: ry * 0.72),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.62)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.1),
    );
    canvas.restore();

    canvas.restore();
  }

  void _drawLowerBodyAndFeet(Canvas canvas) {
    // Seamless plump pear torso + two stubby chubby feet at bottom.
    final bodyPath = Path()
      ..moveTo(64, 108)
      // Left hip curve down to left foot.
      ..cubicTo(52, 126, 51, 152, 62, 168)
      ..cubicTo(61, 174, 64, 180, 76, 180)
      ..cubicTo(86, 180, 90, 175, 91, 171)
      // Inner crotch arch between feet.
      ..cubicTo(96, 172, 106, 172, 111, 171)
      // Right foot.
      ..cubicTo(112, 175, 116, 180, 126, 180)
      ..cubicTo(138, 180, 141, 174, 140, 168)
      // Right hip curve back up to neck.
      ..cubicTo(151, 152, 150, 126, 138, 108)
      ..close();

    final bodyBounds = const Rect.fromLTWH(50, 106, 102, 76);

    // Base 3D body gradient (warm sunlit yellow-lime left -> deep emerald bottom-right).
    canvas.drawPath(
      bodyPath,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.42, -0.35),
          radius: 1.15,
          colors: [
            Color(0xFFC0F032),
            Color(0xFF70CE1C),
            Color(0xFF42A412),
            Color(0xFF246F09),
          ],
          stops: [0.0, 0.36, 0.74, 1.0],
        ).createShader(bodyBounds),
    );

    canvas.save();
    canvas.clipPath(bodyPath);

    // Cool mint rim-light along right contour for 3D depth.
    canvas.drawOval(
      const Rect.fromLTWH(136, 116, 18, 52),
      Paint()
        ..color = const Color(0xFF9AF5A8).withValues(alpha: 0.34)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0),
    );

    // Warm yellow-lime rim glow along left hip.
    canvas.drawOval(
      const Rect.fromLTWH(49, 122, 16, 42),
      Paint()
        ..color = const Color(0xFFECFF7A).withValues(alpha: 0.36)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0),
    );

    // Soft specular highlights on top of the chubby feet.
    final footSheen = Paint()
      ..color = const Color(0xFFC6F456).withValues(alpha: 0.48)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2);
    canvas.drawOval(const Rect.fromLTWH(66, 168, 17, 6.5), footSheen);
    canvas.drawOval(const Rect.fromLTWH(119, 168, 17, 6.5), footSheen);

    // Underside shadow along the bottom of feet and groin.
    canvas.drawRect(
      const Rect.fromLTWH(56, 175, 92, 9),
      Paint()
        ..color = const Color(0xFF174E05).withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0),
    );

    canvas.restore();
  }

  void _drawBelly(Canvas canvas) {
    final bellyPath = Path()
      ..moveTo(101, 115)
      ..cubicTo(123, 115, 136, 128, 135, 147)
      ..cubicTo(134, 161, 120, 167, 101, 167)
      ..cubicTo(82, 167, 68, 161, 67, 147)
      ..cubicTo(66, 128, 79, 115, 101, 115)
      ..close();

    final bellyRect = const Rect.fromLTWH(66, 115, 70, 53);

    // Soft creamy white 3D gradient.
    canvas.drawPath(
      bellyPath,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.22, -0.25),
          radius: 1.05,
          colors: [
            Color(0xFFFFFFFF),
            Color(0xFFF7FBF3),
            Color(0xFFE3ECDC),
            Color(0xFFC9D8BF),
          ],
          stops: [0.0, 0.45, 0.80, 1.0],
        ).createShader(bellyRect),
    );

    // Soft chin cast shadow falling onto upper belly & chest!
    canvas.save();
    canvas.clipPath(bellyPath);
    canvas.drawOval(
      const Rect.fromLTWH(64, 106, 74, 21),
      Paint()
        ..color = const Color(0xFF285F10).withValues(alpha: 0.24)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.5),
    );
    canvas.restore();
  }

  void _drawLeftArm(Canvas canvas, double motionAngle) {
    double baseAngle = -0.22;
    Offset pivot = const Offset(62, 125);
    double length = 26;

    switch (expression) {
      case MisaExpression.celebrating:
      case MisaExpression.amazed:
        baseAngle = 0.85; // raised high cheering
        pivot = const Offset(61, 121);
        length = 28;
        break;
      case MisaExpression.surprised:
        baseAngle = 0.42; // flung outward
        pivot = const Offset(61, 122);
        length = 27;
        break;
      case MisaExpression.angry:
      case MisaExpression.sulking:
        baseAngle = -0.52; // tucked down/inward
        pivot = const Offset(62, 127);
        length = 24;
        break;
      case MisaExpression.sad:
      case MisaExpression.crying:
      case MisaExpression.sleepy:
        baseAngle = -0.72; // drooped low
        pivot = const Offset(62, 128);
        length = 24;
        break;
      case MisaExpression.thinking:
      case MisaExpression.cool:
      case MisaExpression.proud:
        baseAngle = -0.58; // resting on hip
        pivot = const Offset(60, 127);
        length = 25;
        break;
      default:
        break;
    }

    canvas.save();
    canvas.translate(pivot.dx, pivot.dy);
    canvas.rotate(baseAngle + motionAngle);

    // Subtle armpit shadow on torso behind arm.
    canvas.drawOval(
      const Rect.fromLTWH(-4, -5, 10, 14),
      Paint()
        ..color = const Color(0xFF1F5D08).withValues(alpha: 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );

    final armRect = Rect.fromLTWH(-length + 6, -9.5, length, 19);
    final armRRect = RRect.fromRectAndRadius(armRect, const Radius.circular(9.5));

    canvas.drawRRect(
      armRRect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.35, -0.45),
          radius: 1.05,
          colors: [
            Color(0xFFD0F642),
            Color(0xFF76D31E),
            Color(0xFF42A312),
            Color(0xFF28720A),
          ],
          stops: [0.0, 0.38, 0.78, 1.0],
        ).createShader(armRect),
    );

    // Soft top highlight sheen.
    canvas.drawOval(
      Rect.fromLTWH(-length + 9, -7.2, length * 0.55, 5.2),
      Paint()
        ..color = const Color(0xFFF3FFAC).withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.6),
    );

    canvas.restore();
  }

  void _drawRightArm(Canvas canvas, double motionAngle) {
    // Special foreground poses matching berpikir_krem.png & keren_jempol.png.
    if (expression == MisaExpression.thinking) {
      _drawThinkingHand(canvas, motionAngle);
      return;
    }
    if (expression == MisaExpression.cool) {
      _drawThumbsUpArm(canvas, motionAngle);
      return;
    }

    double baseAngle = 0.22;
    Offset pivot = const Offset(140, 125);
    double length = 26;

    switch (expression) {
      case MisaExpression.celebrating:
      case MisaExpression.amazed:
        baseAngle = -0.85; // raised high cheering
        pivot = const Offset(141, 121);
        length = 28;
        break;
      case MisaExpression.surprised:
        baseAngle = -0.42; // flung outward
        pivot = const Offset(141, 122);
        length = 27;
        break;
      case MisaExpression.winking:
        baseAngle = -0.68; // cheerful wave
        pivot = const Offset(141, 121);
        length = 27;
        break;
      case MisaExpression.angry:
      case MisaExpression.sulking:
        baseAngle = 0.52; // tucked inward
        pivot = const Offset(140, 127);
        length = 24;
        break;
      case MisaExpression.sad:
      case MisaExpression.crying:
      case MisaExpression.sleepy:
        baseAngle = 0.72; // drooped low
        pivot = const Offset(140, 128);
        length = 24;
        break;
      case MisaExpression.proud:
        baseAngle = 0.58; // resting on hip
        pivot = const Offset(142, 127);
        length = 25;
        break;
      default:
        break;
    }

    canvas.save();
    canvas.translate(pivot.dx, pivot.dy);
    canvas.rotate(baseAngle + motionAngle);

    // Subtle armpit shadow.
    canvas.drawOval(
      const Rect.fromLTWH(-6, -5, 10, 14),
      Paint()
        ..color = const Color(0xFF1F5D08).withValues(alpha: 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );

    final armRect = Rect.fromLTWH(-6, -9.5, length, 19);
    final armRRect = RRect.fromRectAndRadius(armRect, const Radius.circular(9.5));

    canvas.drawRRect(
      armRRect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.25, -0.45),
          radius: 1.05,
          colors: [
            Color(0xFFA7EA33),
            Color(0xFF64C61B),
            Color(0xFF399610),
            Color(0xFF216708),
          ],
          stops: [0.0, 0.38, 0.78, 1.0],
        ).createShader(armRect),
    );

    // Soft mint-lime rim highlight.
    canvas.drawOval(
      Rect.fromLTWH(2, -7.2, length * 0.52, 5.2),
      Paint()
        ..color = const Color(0xFFC5F996).withValues(alpha: 0.38)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.6),
    );

    canvas.restore();
  }

  /// Cute right arm bent up to rest a little finger on Misa's chin
  /// (inspired by `berpikir_krem.png`).
  void _drawThinkingHand(Canvas canvas, double motionAngle) {
    canvas.save();
    canvas.translate(136, 127);
    canvas.rotate(motionAngle * 0.4);

    // Soft shadow cast onto belly behind arm.
    canvas.drawOval(
      const Rect.fromLTWH(-24, -12, 30, 20),
      Paint()
        ..color = const Color(0xFF1F5609).withValues(alpha: 0.20)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5),
    );

    // Forearm curved upward toward chin.
    final armPath = Path()
      ..moveTo(4, -6)
      ..cubicTo(12, 2, 8, 13, -4, 11)
      ..cubicTo(-14, 9, -22, 1, -24, -7)
      ..cubicTo(-26, -13, -18, -16, -12, -12)
      ..cubicTo(-6, -8, -1, -9, 4, -6)
      ..close();

    canvas.drawPath(
      armPath,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.4),
          radius: 1.0,
          colors: [
            Color(0xFFAEEB35),
            Color(0xFF68C91C),
            Color(0xFF399610),
            Color(0xFF216708),
          ],
        ).createShader(const Rect.fromLTWH(-26, -18, 38, 32)),
    );

    // Little curled thinking finger pointing at chin with soft depth shadow.
    final fingerRect = const Rect.fromLTWH(-29, -18, 15, 7.5);
    canvas.save();
    canvas.translate(-22, -14);
    canvas.rotate(0.28);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-8, -2.2, 15, 7.6),
        const Radius.circular(3.8),
      ),
      Paint()
        ..color = const Color(0xFF1A4F06).withValues(alpha: 0.32)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.8),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-8, -3.8, 15, 7.6),
        const Radius.circular(3.8),
      ),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFC8F446), Color(0xFF56BB17)],
        ).createShader(fingerRect),
    );
    canvas.restore();

    canvas.restore();
  }

  /// Confident thumbs-up right arm (inspired by `keren_jempol.png`).
  void _drawThumbsUpArm(Canvas canvas, double motionAngle) {
    canvas.save();
    canvas.translate(141, 123);
    canvas.rotate(-0.18 + motionAngle * 0.5);

    // Upper arm extending out-right.
    final armRect = const Rect.fromLTWH(-6, -8, 25, 17);
    canvas.drawRRect(
      RRect.fromRectAndRadius(armRect, const Radius.circular(8.5)),
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.2, -0.4),
          radius: 1.0,
          colors: [
            Color(0xFFA7EA33),
            Color(0xFF64C61B),
            Color(0xFF36910F),
          ],
        ).createShader(armRect),
    );

    // Rounded fist.
    final fistRect = const Rect.fromLTWH(10, -11, 15, 16);
    canvas.drawRRect(
      RRect.fromRectAndRadius(fistRect, const Radius.circular(7)),
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.35),
          radius: 0.95,
          colors: [
            Color(0xFFB7EE3C),
            Color(0xFF67C81B),
            Color(0xFF358E0F),
          ],
        ).createShader(fistRect),
    );

    // Thumb pointing straight up!
    final thumbRect = const Rect.fromLTWH(12, -22, 7.5, 14);
    canvas.drawRRect(
      RRect.fromRectAndRadius(thumbRect, const Radius.circular(3.8)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFC5F346), Color(0xFF5DBE18)],
        ).createShader(thumbRect),
    );

    canvas.restore();
  }

  void _drawHead(Canvas canvas) {
    // Wide, chubby rounded-dome head silhouette matching senang_biru.png.
    final headPath = Path()
      ..moveTo(101, 47)
      ..cubicTo(130, 47, 146, 67, 146, 89)
      ..cubicTo(146, 109, 132, 120, 101, 120)
      ..cubicTo(70, 120, 56, 109, 56, 89)
      ..cubicTo(56, 67, 72, 47, 101, 47)
      ..close();

    final headRect = const Rect.fromLTWH(56, 47, 90, 73);

    // Primary 3D soft-vinyl RadialGradient (warm chartreuse key light top-left).
    canvas.drawPath(
      headPath,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.38, -0.45),
          radius: 1.12,
          colors: [
            Color(0xFFCCF53E), // Warm sunlit chartreuse
            Color(0xFF7FD721), // Bright vibrant lime
            Color(0xFF4BB414), // Mid leaf green
            Color(0xFF287A0B), // Deep forest shadow
          ],
          stops: [0.0, 0.34, 0.72, 1.0],
        ).createShader(headRect),
    );

    canvas.save();
    canvas.clipPath(headPath);

    // Soft warm specular sheen on upper-left forehead dome.
    canvas.save();
    canvas.translate(82, 61);
    canvas.rotate(-0.42);
    canvas.drawOval(
      const Rect.fromLTWH(-14, -7, 28, 14),
      Paint()
        ..color = const Color(0xFFF3FFAC).withValues(alpha: 0.42)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5.5),
    );
    canvas.restore();

    // Subtle cool mint rim-light along right cheek/temple edge.
    canvas.drawOval(
      const Rect.fromLTWH(135, 62, 16, 46),
      Paint()
        ..color = const Color(0xFFA2F7B2).withValues(alpha: 0.38)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.5),
    );

    // Warm yellow-green bounce on left cheek contour.
    canvas.drawOval(
      const Rect.fromLTWH(52, 68, 14, 38),
      Paint()
        ..color = const Color(0xFFECFF75).withValues(alpha: 0.34)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0),
    );

    // Soft bottom-chin core shadow for plump 3D volume.
    canvas.drawOval(
      const Rect.fromLTWH(64, 110, 74, 16),
      Paint()
        ..color = const Color(0xFF1A5806).withValues(alpha: 0.34)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.5),
    );

    // Angry forehead subtle warm-red tint flush.
    if (expression == MisaExpression.angry) {
      canvas.drawOval(
        const Rect.fromLTWH(66, 52, 70, 26),
        Paint()
          ..color = const Color(0xFFFF4D4D).withValues(alpha: 0.16)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7.0),
      );
    }

    canvas.restore();
  }

  void _drawPartyHat(Canvas canvas, double hatWiggle, double t) {
    // Soft cast shadow under the hat base on the head crown.
    canvas.drawOval(
      const Rect.fromLTWH(84, 46, 36, 7),
      Paint()
        ..color = const Color(0xFF1D5608).withValues(alpha: 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );

    canvas.save();
    canvas.translate(102, 49);
    canvas.rotate(0.03 + hatWiggle);

    // Smooth curved 3D cone path with gently rounded tip.
    final hatPath = Path()
      ..moveTo(-16, 1)
      ..cubicTo(-12, -12, -7, -26, -2.5, -36)
      ..quadraticBezierTo(0, -40, 2.8, -36)
      ..cubicTo(8, -26, 13, -12, 16, 1)
      ..quadraticBezierTo(0, 4.5, -16, 1)
      ..close();

    // Base crisp white cone + curved 3D red stripes.
    canvas.save();
    canvas.clipPath(hatPath);

    canvas.drawRect(
      const Rect.fromLTWH(-20, -42, 40, 50),
      Paint()..color = const Color(0xFFFAFAFA),
    );

    // Curved red stripes that wrap around the 3D cone surface.
    final stripePaint = Paint()
      ..color = const Color(0xFFFF2B26)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.0;

    for (final y in [-34.0, -22.5, -11.0, 0.5]) {
      final stripePath = Path()
        ..moveTo(-22, y - 1.5)
        ..quadraticBezierTo(0, y - 5.2, 22, y - 1.5);
      canvas.drawPath(stripePath, stripePaint);
    }

    // Cylindrical 3D shading overlay (bright left -> shaded right + faint rim).
    canvas.drawRect(
      const Rect.fromLTWH(-20, -42, 40, 50),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Color(0x28FFFFFF),
            Color(0x00FFFFFF),
            Color(0x240F172A),
            Color(0x420F172A),
            Color(0x14FFFFFF),
          ],
          stops: [0.0, 0.30, 0.72, 0.90, 1.0],
        ).createShader(const Rect.fromLTWH(-20, -42, 40, 50)),
    );

    canvas.restore();

    // Flowing 3-strand orange tassel at top-left of hat (matching icons!).
    final sway = math.sin(t * 3) * 1.8;
    _drawTasselStrand(
      canvas,
      const Offset(-0.5, -37.5),
      Offset(-11 + sway * 0.4, -36),
      Offset(-18 + sway, -29 + sway * 0.3),
      3.0,
      const Color(0xFFFF7A00),
    );
    _drawTasselStrand(
      canvas,
      const Offset(-0.5, -37.5),
      Offset(-9 + sway * 0.5, -31),
      Offset(-15 + sway * 0.8, -21 + sway * 0.4),
      2.8,
      const Color(0xFFFF9518),
    );
    _drawTasselStrand(
      canvas,
      const Offset(0, -37.5),
      Offset(-5 + sway * 0.4, -29),
      Offset(-8.5 + sway * 0.6, -19.5 + sway * 0.3),
      2.6,
      const Color(0xFFFF6800),
    );

    // Small rounded tassel knot cap.
    canvas.drawCircle(
      const Offset(-0.5, -37.8),
      3.2,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.3),
          colors: [Color(0xFFFFC15E), Color(0xFFFF6A00)],
        ).createShader(const Rect.fromLTWH(-4, -41, 7, 7)),
    );

    canvas.restore();
  }

  void _drawTasselStrand(
    Canvas canvas,
    Offset start,
    Offset control,
    Offset end,
    double width,
    Color color,
  ) {
    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawFace(Canvas canvas, double eyeOpen, double t) {
    // 1. Rosy cheeks (soft feathered coral-pink glow).
    _drawCheeks(canvas);

    // 2. Tiny subtle nostrils for expressions that show them in the icons.
    if (_showsNostrils) {
      final nostrilPaint = Paint()..color = const Color(0xFF2B7A0E);
      canvas.drawOval(const Rect.fromLTWH(96.5, 84.5, 2.4, 1.8), nostrilPaint);
      canvas.drawOval(const Rect.fromLTWH(103.1, 84.5, 2.4, 1.8), nostrilPaint);
    }

    // 3. Eyes (or sunglasses for cool).
    _drawEyes(canvas, eyeOpen, t);

    // 4. Eyebrows.
    _drawEyebrows(canvas);

    // 5. Mouth (and tongue / sleep bubble / sulking puff).
    _drawMouth(canvas, t);
  }

  bool get _showsNostrils {
    switch (expression) {
      case MisaExpression.thinking:
      case MisaExpression.surprised:
      case MisaExpression.angry:
      case MisaExpression.sulking:
      case MisaExpression.cool:
      case MisaExpression.sleepy:
      case MisaExpression.daydreaming:
        return true;
      default:
        return false;
    }
  }

  void _drawCheeks(Canvas canvas) {
    final isIntense =
        expression == MisaExpression.loved ||
        expression == MisaExpression.angry ||
        expression == MisaExpression.sulking;
    final cheekAlpha = isIntense ? 0.96 : 0.88;
    final cheekW = expression == MisaExpression.sulking ? 18.5 : 16.5;
    final cheekH = expression == MisaExpression.sulking ? 11.5 : 9.6;

    for (final cx in [68.5, 133.5]) {
      final rect = Rect.fromCenter(
        center: Offset(cx, 94.5),
        width: cheekW,
        height: cheekH,
      );
      canvas.drawOval(
        rect,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFFF5595).withValues(alpha: cheekAlpha),
              const Color(0xFFFF75AD).withValues(alpha: cheekAlpha * 0.78),
              const Color(0xFFFF7CB0).withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.70, 1.0],
          ).createShader(rect),
      );
    }
  }

  void _drawEyes(Canvas canvas, double eyeOpen, double t) {
    const leftEye = Offset(79.5, 81.0);
    const rightEye = Offset(122.5, 81.0);

    switch (expression) {
      case MisaExpression.happy:
      case MisaExpression.playful:
        _drawStarryDarkEye(
          canvas,
          leftEye,
          eyeOpen,
          isLeft: true,
          withStar: false,
        );
        _drawStarryDarkEye(
          canvas,
          rightEye,
          eyeOpen,
          isLeft: false,
          withStar: false,
        );
        break;
      case MisaExpression.amazed:
        _drawStarryDarkEye(
          canvas,
          leftEye,
          1.0,
          isLeft: true,
          withStar: true,
          radius: 10.8,
          pulse: math.sin(t * 4) * 0.08,
        );
        _drawStarryDarkEye(
          canvas,
          rightEye,
          1.0,
          isLeft: false,
          withStar: true,
          radius: 10.8,
          pulse: math.cos(t * 4) * 0.08,
        );
        break;
      case MisaExpression.celebrating:
      case MisaExpression.proud:
        _drawHappyArcEye(canvas, leftEye);
        _drawHappyArcEye(canvas, rightEye);
        break;
      case MisaExpression.winking:
        _drawHappyArcEye(canvas, leftEye);
        _drawStarryDarkEye(
          canvas,
          rightEye,
          eyeOpen,
          isLeft: false,
          withStar: false,
        );
        break;
      case MisaExpression.sleepy:
        _drawSleepyArcEye(canvas, leftEye);
        _drawSleepyArcEye(canvas, rightEye);
        break;
      case MisaExpression.surprised:
        _drawScleraEye(
          canvas,
          leftEye,
          pupilOffset: const Offset(1.0, 0.5),
          pupilRadius: 5.0,
          eyeRadius: 11.2,
        );
        _drawScleraEye(
          canvas,
          rightEye,
          pupilOffset: const Offset(-1.0, 0.5),
          pupilRadius: 5.0,
          eyeRadius: 11.2,
        );
        break;
      case MisaExpression.thinking:
        _drawScleraEye(
          canvas,
          leftEye,
          pupilOffset: const Offset(2.2, -2.5),
          pupilRadius: 5.6,
          eyeRadius: 10.6,
          eyeOpen: eyeOpen,
        );
        _drawScleraEye(
          canvas,
          rightEye,
          pupilOffset: const Offset(-1.5, -2.5),
          pupilRadius: 5.6,
          eyeRadius: 10.6,
          eyeOpen: eyeOpen,
        );
        break;
      case MisaExpression.daydreaming:
        _drawDaydreamEye(canvas, leftEye, eyeOpen);
        _drawDaydreamEye(canvas, rightEye, eyeOpen);
        break;
      case MisaExpression.angry:
        _drawAngryEye(canvas, leftEye, isLeft: true);
        _drawAngryEye(canvas, rightEye, isLeft: false);
        break;
      case MisaExpression.sulking:
        _drawScleraEye(
          canvas,
          leftEye,
          pupilOffset: const Offset(3.4, 0.2),
          pupilRadius: 5.6,
          eyeRadius: 10.2,
          eyeOpen: eyeOpen,
          topLidCut: 0.28,
        );
        _drawScleraEye(
          canvas,
          rightEye,
          pupilOffset: const Offset(3.0, 0.2),
          pupilRadius: 5.6,
          eyeRadius: 10.2,
          eyeOpen: eyeOpen,
          topLidCut: 0.28,
        );
        break;
      case MisaExpression.sad:
        _drawWateryEye(canvas, leftEye, eyeOpen, isLeft: true, t: t);
        _drawWateryEye(canvas, rightEye, eyeOpen, isLeft: false, t: t);
        break;
      case MisaExpression.crying:
        _drawCryingEye(canvas, leftEye, isLeft: true, t: t);
        _drawCryingEye(canvas, rightEye, isLeft: false, t: t);
        break;
      case MisaExpression.loved:
        _drawHeartEye(canvas, leftEye, 1.0 + math.sin(t * 4) * 0.08);
        _drawHeartEye(canvas, rightEye, 1.0 + math.sin(t * 4) * 0.08);
        break;
      case MisaExpression.cool:
        _drawSunglasses(canvas);
        break;
    }
  }

  /// Soft, friendly glossy kawaii eye with a subtle white sclera peek and
  /// clean white specular catchlights (matches `senang_biru.png`,
  /// `kedip_hitam.png`, and `melet_full_kuning.png`).
  void _drawStarryDarkEye(
    Canvas canvas,
    Offset center,
    double openFactor, {
    required bool isLeft,
    required bool withStar,
    double radius = 10.2,
    double pulse = 0.0,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(1.0, openFactor);

    final eyeRect = Rect.fromCircle(center: Offset.zero, radius: radius);
    final eyePath = Path()..addOval(eyeRect);

    // Clean soft white sclera peeking subtly on the outer/upper rim.
    canvas.drawPath(
      eyePath,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.2, -0.25),
          radius: 1.0,
          colors: [Color(0xFFFFFFFF), Color(0xFFEAF1E4)],
        ).createShader(eyeRect),
    );

    canvas.save();
    canvas.clipPath(eyePath);

    // Large warm deep dark iris shifted slightly inward so a friendly white
    // crescent shows on the outer side (just like senang_biru.png).
    final irisCenter = Offset(isLeft ? 1.5 : -1.5, 0.8);
    final irisRadius = radius * 0.88;
    final irisRect = Rect.fromCircle(center: irisCenter, radius: irisRadius);
    canvas.drawCircle(
      irisCenter,
      irisRadius,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0.1, 0.55),
          radius: 1.0,
          colors: [
            Color(0xFF2D3C19), // Very gentle warm olive lower tint (no neon glow)
            Color(0xFF1A220D),
            Color(0xFF121809),
          ],
          stops: [0.0, 0.45, 1.0],
        ).createShader(irisRect),
    );

    // Cute primary round glossy white catchlight (upper-left).
    if (withStar) {
      // Soft sparkling star + round catchlight for `amazed`.
      _drawFourPointStar(
        canvas,
        irisCenter + const Offset(-2.4, -2.5),
        4.2 * (1.0 + pulse),
        const Color(0xFFFFFCEB),
      );
      canvas.drawCircle(
        irisCenter + const Offset(-2.4, -2.5),
        1.9,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        irisCenter + const Offset(3.1, 2.8),
        1.7,
        Paint()..color = const Color(0xFFFFF7CC).withValues(alpha: 0.92),
      );
    } else {
      // Innocent, warm glossy round catchlights (friendly & cute).
      canvas.drawOval(
        Rect.fromCenter(
          center: irisCenter + const Offset(-2.6, -2.6),
          width: 5.4,
          height: 4.8,
        ),
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        irisCenter + const Offset(2.8, 2.9),
        1.5,
        Paint()..color = Colors.white.withValues(alpha: 0.88),
      );
    }

    canvas.restore();

    // Soft curved dark upper lash rim.
    canvas.drawArc(
      eyeRect,
      math.pi * 1.04,
      math.pi * 0.92,
      false,
      Paint()
        ..color = const Color(0xFF172607)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );

    canvas.restore();
  }

  /// White-sclera expressive eye (matches `berpikir_krem.png` & `kaget_meteor.png`).
  void _drawScleraEye(
    Canvas canvas,
    Offset center, {
    required Offset pupilOffset,
    required double pupilRadius,
    required double eyeRadius,
    double eyeOpen = 1.0,
    double topLidCut = 0.0,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(1.0, eyeOpen);

    final eyePath = Path()
      ..addOval(Rect.fromCircle(center: Offset.zero, radius: eyeRadius));

    // Soft white sclera with subtle top shadow.
    canvas.drawPath(
      eyePath,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.2, -0.2),
          radius: 1.0,
          colors: [Color(0xFFFFFFFF), Color(0xFFEDF2E8)],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: eyeRadius)),
    );

    canvas.save();
    canvas.clipPath(eyePath);

    // Dark olive-brown pupil.
    canvas.drawCircle(
      pupilOffset,
      pupilRadius,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0.15, 0.35),
          colors: [Color(0xFF3E611B), Color(0xFF152207)],
        ).createShader(
          Rect.fromCircle(center: pupilOffset, radius: pupilRadius),
        ),
    );

    // Crisp specular highlights inside pupil.
    canvas.drawCircle(
      pupilOffset + Offset(-pupilRadius * 0.34, -pupilRadius * 0.34),
      pupilRadius * 0.36,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      pupilOffset + Offset(pupilRadius * 0.32, pupilRadius * 0.32),
      pupilRadius * 0.16,
      Paint()..color = Colors.white.withValues(alpha: 0.88),
    );

    // Optional drooping top eyelid (e.g., sulking).
    if (topLidCut > 0) {
      canvas.drawRect(
        Rect.fromLTWH(
          -eyeRadius - 2,
          -eyeRadius - 2,
          (eyeRadius + 2) * 2,
          eyeRadius * 2 * topLidCut,
        ),
        Paint()..color = const Color(0xFF63C31A),
      );
    }

    canvas.restore();

    // Thin dark upper lash rim.
    canvas.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: eyeRadius),
      math.pi * 1.05,
      math.pi * 0.90,
      false,
      Paint()
        ..color = const Color(0xFF1A2D07)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );

    canvas.restore();
  }

  void _drawHappyArcEye(Canvas canvas, Offset center) {
    final path = Path()
      ..moveTo(center.dx - 9.0, center.dy + 2.5)
      ..quadraticBezierTo(center.dx, center.dy - 9.0, center.dx + 9.0, center.dy + 2.5);
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF182A06)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.4
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawSleepyArcEye(Canvas canvas, Offset center) {
    final path = Path()
      ..moveTo(center.dx - 8.8, center.dy - 1.5)
      ..quadraticBezierTo(center.dx, center.dy + 7.5, center.dx + 8.8, center.dy - 1.5);
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF182A06)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawDaydreamEye(Canvas canvas, Offset center, double eyeOpen) {
    _drawScleraEye(
      canvas,
      center,
      pupilOffset: const Offset(2.0, -2.6),
      pupilRadius: 5.5,
      eyeRadius: 10.2,
      eyeOpen: eyeOpen,
      topLidCut: 0.34,
    );
    // Soft dreamy upper eyelid crease line.
    canvas.drawLine(
      Offset(center.dx - 9.5, center.dy - 3.0),
      Offset(center.dx + 9.5, center.dy - 3.0),
      Paint()
        ..color = const Color(0xFF234B0B)
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawAngryEye(Canvas canvas, Offset center, {required bool isLeft}) {
    canvas.save();
    canvas.translate(center.dx, center.dy);

    final eyePath = Path()
      ..addOval(const Rect.fromLTWH(-10, -8.5, 20, 17));
    canvas.drawPath(eyePath, Paint()..color = Colors.white);

    canvas.save();
    canvas.clipPath(eyePath);

    // Intense small centered pupil.
    final pupilCenter = Offset(isLeft ? 1.5 : -1.5, 0.8);
    canvas.drawCircle(
      pupilCenter,
      5.0,
      Paint()..color = const Color(0xFF162207),
    );
    canvas.drawCircle(
      pupilCenter + const Offset(-1.8, -1.8),
      1.8,
      Paint()..color = Colors.white,
    );

    // Slanted angry upper eyelid slice.
    final lidPath = Path();
    if (isLeft) {
      lidPath
        ..moveTo(-12, -12)
        ..lineTo(12, -12)
        ..lineTo(12, 0.5)
        ..lineTo(-12, -6.5)
        ..close();
    } else {
      lidPath
        ..moveTo(-12, -12)
        ..lineTo(12, -12)
        ..lineTo(12, -6.5)
        ..lineTo(-12, 0.5)
        ..close();
    }
    canvas.drawPath(lidPath, Paint()..color = const Color(0xFF60C019));

    canvas.restore();

    // Crisp angry upper lash border.
    canvas.drawLine(
      isLeft ? const Offset(-10, -5.5) : const Offset(-10, 0.0),
      isLeft ? const Offset(10, 0.0) : const Offset(10, -5.5),
      Paint()
        ..color = const Color(0xFF182A06)
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );

    canvas.restore();
  }

  void _drawWateryEye(
    Canvas canvas,
    Offset center,
    double eyeOpen, {
    required bool isLeft,
    required double t,
  }) {
    _drawStarryDarkEye(
      canvas,
      center,
      eyeOpen,
      isLeft: isLeft,
      withStar: false,
      radius: 10.0,
    );

    // Delicate glossy tear rim pooled gently along the lower eyelid.
    final shimmer = 0.65 + math.sin(t * 3) * 0.14;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: 9.2),
      math.pi * 0.18,
      math.pi * 0.64,
      false,
      Paint()
        ..color = const Color(0xFFBAE6FD).withValues(alpha: shimmer)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      Offset(center.dx - 3.0, center.dy + 6.8),
      1.5,
      Paint()..color = Colors.white.withValues(alpha: 0.92),
    );
  }

  void _drawCryingEye(
    Canvas canvas,
    Offset center, {
    required bool isLeft,
    required double t,
  }) {
    // Tightly squeezed `> <` crying eyes.
    final path = Path();
    if (isLeft) {
      path
        ..moveTo(center.dx - 8, center.dy - 5.5)
        ..lineTo(center.dx + 6, center.dy)
        ..lineTo(center.dx - 8, center.dy + 5.5);
    } else {
      path
        ..moveTo(center.dx + 8, center.dy - 5.5)
        ..lineTo(center.dx - 6, center.dy)
        ..lineTo(center.dx + 8, center.dy + 5.5);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF182A06)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.1
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Animated cascading tear streams from outer corners.
    final streamX = isLeft ? center.dx - 3.5 : center.dx + 3.5;
    final tearRect = Rect.fromLTWH(streamX - 3.5, center.dy + 3, 7.0, 26.0);
    canvas.drawRRect(
      RRect.fromRectAndRadius(tearRect, const Radius.circular(3.5)),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF38BDF8).withValues(alpha: 0.85),
            const Color(0xFF7DD3FC).withValues(alpha: 0.65),
            const Color(0xFFBAE6FD).withValues(alpha: 0.0),
          ],
        ).createShader(tearRect),
    );

    // Animated falling tear droplets along the stream.
    for (int i = 0; i < 2; i++) {
      final dropProgress = (progress * 2.2 + i * 0.5) % 1.0;
      final dropY = center.dy + 6.0 + dropProgress * 28.0;
      final dropAlpha = (1.0 - dropProgress).clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(streamX + math.sin(t * 4 + i) * 1.2, dropY),
        2.6,
        Paint()..color = const Color(0xFF38BDF8).withValues(alpha: dropAlpha),
      );
      canvas.drawCircle(
        Offset(streamX - 0.7, dropY - 0.8),
        0.9,
        Paint()..color = Colors.white.withValues(alpha: dropAlpha),
      );
    }
  }

  void _drawHeartEye(Canvas canvas, Offset center, double scale) {
    canvas.save();
    canvas.translate(center.dx, center.dy + 1);
    canvas.scale(scale, scale);

    final heart = _heartPath(9.5);
    canvas.drawPath(
      heart,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.25, -0.35),
          colors: [Color(0xFFFF80B5), Color(0xFFFF2E7A), Color(0xFFC81458)],
        ).createShader(const Rect.fromLTWH(-10, -10, 20, 20)),
    );
    // Glossy specular dot on heart.
    canvas.drawCircle(
      const Offset(-3.5, -3.2),
      2.1,
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );

    canvas.restore();
  }

  /// Sleek dark sunglasses matching `keren_jempol.png`.
  void _drawSunglasses(Canvas canvas) {
    final framePaint = Paint()..color = const Color(0xFF1E241C);

    // Bridge bar.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(60, 72.5, 82, 4.5),
        const Radius.circular(2.2),
      ),
      framePaint,
    );

    // Left & right rounded-trapezoid lenses.
    for (final isLeft in [true, false]) {
      final lx = isLeft ? 64.0 : 107.0;
      final lensRRect = RRect.fromRectAndCorners(
        Rect.fromLTWH(lx, 73, 31, 20),
        topLeft: const Radius.circular(5),
        topRight: const Radius.circular(5),
        bottomLeft: const Radius.circular(11),
        bottomRight: const Radius.circular(11),
      );

      // Outer frame.
      canvas.drawRRect(lensRRect.inflate(1.8), framePaint);

      // Dark tinted lens gradient.
      canvas.drawRRect(
        lensRRect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF424A3E),
              Color(0xFF1B2118),
              Color(0xFF10150E),
            ],
          ).createShader(lensRRect.outerRect),
      );

      // Diagonal white specular reflection stripe.
      canvas.save();
      canvas.clipRRect(lensRRect);
      final shinePath = Path()
        ..moveTo(lx + 4, 72)
        ..lineTo(lx + 11, 72)
        ..lineTo(lx + 3, 95)
        ..lineTo(lx - 4, 95)
        ..close();
      canvas.drawPath(
        shinePath,
        Paint()..color = Colors.white.withValues(alpha: 0.28),
      );
      canvas.restore();
    }
  }

  void _drawEyebrows(Canvas canvas) {
    final browPaint = Paint()
      ..color = const Color(0xFF193506)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.3
      ..strokeCap = StrokeCap.round;

    switch (expression) {
      case MisaExpression.happy:
      case MisaExpression.playful:
      case MisaExpression.winking:
      case MisaExpression.loved:
        // Relaxed cute arched brows.
        canvas.drawArc(
          const Rect.fromLTWH(73, 62.5, 13, 8),
          math.pi * 1.12,
          math.pi * 0.72,
          false,
          browPaint,
        );
        canvas.drawArc(
          const Rect.fromLTWH(116, 62.5, 13, 8),
          math.pi * 1.16,
          math.pi * 0.72,
          false,
          browPaint,
        );
        break;
      case MisaExpression.surprised:
      case MisaExpression.amazed:
        // High raised surprised brows.
        canvas.drawArc(
          const Rect.fromLTWH(72, 58, 14, 9),
          math.pi * 1.12,
          math.pi * 0.76,
          false,
          browPaint,
        );
        canvas.drawArc(
          const Rect.fromLTWH(116, 58, 14, 9),
          math.pi * 1.12,
          math.pi * 0.76,
          false,
          browPaint,
        );
        break;
      case MisaExpression.thinking:
        // Asymmetric pensive brows (left slightly flat/furrowed, right raised).
        canvas.drawLine(
          const Offset(73, 67.5),
          const Offset(86, 64.5),
          browPaint,
        );
        canvas.drawArc(
          const Rect.fromLTWH(116, 60.5, 13, 8),
          math.pi * 1.14,
          math.pi * 0.72,
          false,
          browPaint,
        );
        break;
      case MisaExpression.angry:
        // Sharp furrowed V-brows.
        final angryPaint = Paint()
          ..color = const Color(0xFF173106)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
          const Offset(71, 64.5),
          const Offset(88, 72.5),
          angryPaint,
        );
        canvas.drawLine(
          const Offset(131, 64.5),
          const Offset(114, 72.5),
          angryPaint,
        );
        break;
      case MisaExpression.sulking:
        // Mild grumpy inward brows.
        canvas.drawLine(
          const Offset(72, 66.0),
          const Offset(87, 69.5),
          browPaint,
        );
        canvas.drawLine(
          const Offset(130, 66.0),
          const Offset(115, 69.5),
          browPaint,
        );
        break;
      case MisaExpression.sad:
      case MisaExpression.crying:
        // Drooping worried outer-sloping brows.
        canvas.drawLine(
          const Offset(71, 68.5),
          const Offset(86, 63.0),
          browPaint,
        );
        canvas.drawLine(
          const Offset(131, 68.5),
          const Offset(116, 63.0),
          browPaint,
        );
        break;
      case MisaExpression.cool:
        // Confident raised right brow above sunglasses.
        canvas.drawLine(
          const Offset(73, 68.5),
          const Offset(85, 69.5),
          browPaint,
        );
        canvas.drawArc(
          const Rect.fromLTWH(115, 63.5, 13, 8),
          math.pi * 1.12,
          math.pi * 0.72,
          false,
          browPaint,
        );
        break;
      case MisaExpression.celebrating:
      case MisaExpression.proud:
      case MisaExpression.daydreaming:
      case MisaExpression.sleepy:
        // Subtle soft brows.
        canvas.drawArc(
          const Rect.fromLTWH(74, 64.5, 11, 6),
          math.pi * 1.15,
          math.pi * 0.7,
          false,
          browPaint..strokeWidth = 1.9,
        );
        canvas.drawArc(
          const Rect.fromLTWH(117, 64.5, 11, 6),
          math.pi * 1.15,
          math.pi * 0.7,
          false,
          browPaint,
        );
        break;
    }
  }

  void _drawMouth(Canvas canvas, double t) {
    final strokePaint = Paint()
      ..color = const Color(0xFF1E3A08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (expression) {
      case MisaExpression.happy:
      case MisaExpression.celebrating:
      case MisaExpression.winking:
        _drawOpenHappyMouth(
          canvas,
          width: expression == MisaExpression.celebrating ? 26.0 : 23.0,
          depth: expression == MisaExpression.celebrating ? 19.5 : 17.5,
        );
        break;
      case MisaExpression.amazed:
        // Cute amazed open oval "o" mouth with tongue.
        final mouthRect = const Rect.fromLTWH(93.5, 92, 15, 15.5);
        final mouthPath = Path()..addOval(mouthRect);
        canvas.drawPath(
          mouthPath,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF4C1116), Color(0xFF7D2129)],
            ).createShader(mouthRect),
        );
        canvas.save();
        canvas.clipPath(mouthPath);
        canvas.drawOval(
          const Rect.fromLTWH(95, 100.5, 12, 8),
          Paint()..color = const Color(0xFFFF758F),
        );
        canvas.restore();
        break;
      case MisaExpression.surprised:
        // Wide gasping shock mouth (matches `kaget_meteor.png`).
        final shockPath = Path()
          ..moveTo(91, 104)
          ..cubicTo(90, 91, 112, 91, 111, 104)
          ..quadraticBezierTo(101, 107.5, 91, 104)
          ..close();
        canvas.drawPath(
          shockPath,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF471014), Color(0xFF7A2028)],
            ).createShader(const Rect.fromLTWH(90, 91, 22, 17)),
        );
        canvas.save();
        canvas.clipPath(shockPath);
        canvas.drawOval(
          const Rect.fromLTWH(94, 100, 14, 9),
          Paint()..color = const Color(0xFFFF7088),
        );
        canvas.restore();
        break;
      case MisaExpression.playful:
        // Cheeky smile with pink tongue sticking out to the left
        // (matches `melet_full_kuning.png`).
        final smilePath = Path()
          ..moveTo(91, 94)
          ..quadraticBezierTo(101, 104, 111, 94);
        canvas.drawPath(smilePath, strokePaint..strokeWidth = 2.8);

        // Cute rounded tongue poking out left.
        canvas.save();
        canvas.translate(96.5, 101.5);
        canvas.rotate(0.32);
        final tongueRect = const Rect.fromLTWH(-4.8, -4.5, 9.6, 10.5);
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            tongueRect,
            topLeft: const Radius.circular(3),
            topRight: const Radius.circular(3),
            bottomLeft: const Radius.circular(5.5),
            bottomRight: const Radius.circular(5.5),
          ),
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFFF859D), Color(0xFFE84566)],
            ).createShader(tongueRect),
        );
        canvas.restore();
        break;
      case MisaExpression.thinking:
        // Small pensive asymmetric frown (matches `berpikir_krem.png`).
        final pensive = Path()
          ..moveTo(95.5, 98.5)
          ..quadraticBezierTo(101.5, 94.0, 106.5, 96.5);
        canvas.drawPath(pensive, strokePaint..strokeWidth = 2.2);
        break;
      case MisaExpression.daydreaming:
        // Soft dreamy tiny cat-like smile.
        final dreamy = Path()
          ..moveTo(95.5, 96.5)
          ..quadraticBezierTo(101, 100.5, 106.5, 96.5);
        canvas.drawPath(dreamy, strokePaint..strokeWidth = 2.2);
        break;
      case MisaExpression.angry:
        // Grumpy jagged/downturned angry mouth.
        final angryMouth = Path()
          ..moveTo(91.5, 102.0)
          ..quadraticBezierTo(101, 93.0, 110.5, 102.0);
        canvas.drawPath(angryMouth, strokePaint..strokeWidth = 2.8);
        break;
      case MisaExpression.sulking:
        // Cute tight pouting "3"/bumped-lip frown.
        final pout = Path()
          ..moveTo(94.5, 100.0)
          ..quadraticBezierTo(101, 95.5, 107.5, 100.0);
        canvas.drawPath(pout, strokePaint..strokeWidth = 2.5);
        // Subtle lower-lip pout highlight.
        canvas.drawArc(
          const Rect.fromLTWH(97, 101.5, 8, 3.5),
          0.1,
          math.pi - 0.2,
          false,
          Paint()
            ..color = const Color(0xFF285F10).withValues(alpha: 0.45)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6
            ..strokeCap = StrokeCap.round,
        );
        break;
      case MisaExpression.sad:
        // Soft quivering sad frown.
        final sadPath = Path()
          ..moveTo(93, 101.5)
          ..quadraticBezierTo(101, 95.0, 109, 101.5);
        canvas.drawPath(sadPath, strokePaint..strokeWidth = 2.3);
        break;
      case MisaExpression.crying:
        // Open trembling sobbing mouth.
        final wobble = math.sin(t * 10) * 0.8;
        final cryPath = Path()
          ..moveTo(92, 103 + wobble)
          ..cubicTo(93, 93, 109, 93, 110, 103 - wobble)
          ..quadraticBezierTo(101, 106, 92, 103 + wobble)
          ..close();
        canvas.drawPath(cryPath, Paint()..color = const Color(0xFF5D181E));
        canvas.save();
        canvas.clipPath(cryPath);
        canvas.drawOval(
          const Rect.fromLTWH(95, 100.5, 12, 7),
          Paint()..color = const Color(0xFFFF758F),
        );
        canvas.restore();
        break;
      case MisaExpression.cool:
      case MisaExpression.proud:
        // Confident slight smirk curving up on the right.
        final smirk = Path()
          ..moveTo(94, 97.5)
          ..quadraticBezierTo(102, 101.5, 110.5, 94.5);
        canvas.drawPath(smirk, strokePaint..strokeWidth = 2.5);
        break;
      case MisaExpression.loved:
        // Sweet ":3" happy cat smile.
        final catSmile = Path()
          ..moveTo(92.5, 96.5)
          ..quadraticBezierTo(96.8, 102.0, 101, 97.0)
          ..quadraticBezierTo(105.2, 102.0, 109.5, 96.5);
        canvas.drawPath(catSmile, strokePaint..strokeWidth = 2.4);
        break;
      case MisaExpression.sleepy:
        // Peaceful tiny curve + expanding translucent sleep bubble!
        final sleepMouth = Path()
          ..moveTo(97, 96.5)
          ..quadraticBezierTo(101, 99.5, 105, 96.5);
        canvas.drawPath(sleepMouth, strokePaint..strokeWidth = 2.0);

        final bubbleR = 5.5 + math.sin(t) * 2.2;
        final bubbleCenter = Offset(108.5 + bubbleR * 0.4, 94.5 - bubbleR * 0.2);
        canvas.drawCircle(
          bubbleCenter,
          bubbleR,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-0.35, -0.35),
              colors: [
                Colors.white.withValues(alpha: 0.78),
                const Color(0xFFBAE6FD).withValues(alpha: 0.45),
                const Color(0xFF38BDF8).withValues(alpha: 0.22),
              ],
            ).createShader(
              Rect.fromCircle(center: bubbleCenter, radius: bubbleR),
            ),
        );
        canvas.drawCircle(
          bubbleCenter + Offset(-bubbleR * 0.32, -bubbleR * 0.32),
          bubbleR * 0.26,
          Paint()..color = Colors.white.withValues(alpha: 0.9),
        );
        break;
    }
  }

  void _drawOpenHappyMouth(
    Canvas canvas, {
    required double width,
    required double depth,
  }) {
    final halfW = width / 2;
    const topY = 92.5;
    final mouthPath = Path()
      ..moveTo(101 - halfW, topY)
      ..quadraticBezierTo(101, topY + 2.5, 101 + halfW, topY)
      ..cubicTo(
        101 + halfW * 0.92,
        topY + depth,
        101 - halfW * 0.92,
        topY + depth,
        101 - halfW,
        topY,
      )
      ..close();

    // Deep burgundy interior gradient.
    canvas.drawPath(
      mouthPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF4D1116), Color(0xFF7E222B)],
        ).createShader(Rect.fromLTWH(101 - halfW, topY, width, depth)),
    );

    // Soft rounded coral-pink tongue inside.
    canvas.save();
    canvas.clipPath(mouthPath);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(101, topY + depth * 0.82),
        width: width * 0.72,
        height: depth * 0.62,
      ),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFF839B), Color(0xFFE64667)],
        ).createShader(Rect.fromLTWH(90, topY + depth * 0.45, 22, 12)),
    );
    canvas.restore();
  }

  void _drawEffects(Canvas canvas, double t) {
    switch (expression) {
      case MisaExpression.happy:
      case MisaExpression.winking:
      case MisaExpression.playful:
      case MisaExpression.proud:
        _drawFourPointStar(
          canvas,
          Offset(32, 62 + math.sin(t * 2) * 4),
          6.8 * (0.75 + 0.25 * math.sin(t * 3)),
          const Color(0xFFFBBF24),
        );
        _drawFourPointStar(
          canvas,
          Offset(168, 52 + math.cos(t * 2) * 4),
          7.6 * (0.75 + 0.25 * math.cos(t * 3 + 1)),
          const Color(0xFF38BDF8),
        );
        _drawFourPointStar(
          canvas,
          Offset(172, 124 + math.sin(t * 2 + 1) * 3),
          5.2 * (0.70 + 0.30 * math.sin(t * 4)),
          const Color(0xFFF472B6),
        );
        break;
      case MisaExpression.amazed:
        // Orbiting bright golden sparkles!
        final spots = [
          (Offset(32, 54 + math.sin(t * 3) * 4), 8.2, const Color(0xFFFFD426)),
          (Offset(168, 48 + math.cos(t * 3) * 4), 8.8, const Color(0xFFFFD426)),
          (Offset(26, 114 + math.cos(t * 4) * 3), 5.6, const Color(0xFF38BDF8)),
          (Offset(174, 112 + math.sin(t * 4) * 3), 6.2, const Color(0xFFFF7EB6)),
        ];
        for (final (pos, r, color) in spots) {
          _drawFourPointStar(canvas, pos, r, color);
        }
        break;
      case MisaExpression.celebrating:
        // Festive colorful confetti & stars (inspired by `ceria_pesta.png`).
        final confetti = [
          (34.0, 44.0, const Color(0xFFFF5E99), 0.5),
          (162.0, 42.0, const Color(0xFFFFD426), -0.6),
          (26.0, 96.0, const Color(0xFF38BDF8), 0.8),
          (174.0, 90.0, const Color(0xFF4ADE80), -0.4),
          (48.0, 26.0, const Color(0xFFFB923C), 0.3),
          (150.0, 24.0, const Color(0xFFA78BFA), -0.8),
        ];
        for (int i = 0; i < confetti.length; i++) {
          final (x, y, color, rot) = confetti[i];
          final dy = math.sin(t * 2 + i) * 5.0;
          canvas.save();
          canvas.translate(x, y + dy);
          canvas.rotate(rot + math.sin(t * 2 + i) * 0.4);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              const Rect.fromLTWH(-4.5, -2.5, 9, 5),
              const Radius.circular(1.5),
            ),
            Paint()..color = color,
          );
          canvas.restore();
        }
        _drawFourPointStar(
          canvas,
          Offset(168, 66 + math.cos(t * 3) * 3),
          6.5,
          const Color(0xFFFFD426),
        );
        _drawFourPointStar(
          canvas,
          Offset(32, 70 + math.sin(t * 3) * 3),
          6.0,
          const Color(0xFFFFD426),
        );
        break;
      case MisaExpression.surprised:
        // Animated shock lines bursting around Misa's head.
        final pulse = 1.0 + math.sin(t * 6) * 0.14;
        final shockPaint = Paint()
          ..color = const Color(0xFFF97316)
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round;
        final rays = [
          (const Offset(152, 48), const Offset(166, 38)),
          (const Offset(160, 62), const Offset(175, 58)),
          (const Offset(156, 76), const Offset(170, 78)),
          (const Offset(48, 48), const Offset(34, 38)),
          (const Offset(40, 62), const Offset(25, 58)),
        ];
        for (final (a, b) in rays) {
          final mid = Offset.lerp(a, b, 0.5)!;
          final p1 = Offset.lerp(mid, a, pulse)!;
          final p2 = Offset.lerp(mid, b, pulse)!;
          canvas.drawLine(p1, p2, shockPaint);
        }
        break;
      case MisaExpression.angry:
        // Pulsing red anime anger vein + tiny steam puff.
        final pulse = 1.0 + math.sin(t * 8) * 0.12;
        canvas.save();
        canvas.translate(152, 52);
        canvas.scale(pulse, pulse);
        final veinPaint = Paint()
          ..color = const Color(0xFFEF4444)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0
          ..strokeCap = StrokeCap.round;
        for (final angle in [0.0, math.pi / 2, math.pi, math.pi * 1.5]) {
          canvas.save();
          canvas.rotate(angle);
          final p = Path()
            ..moveTo(-5, -2.5)
            ..quadraticBezierTo(-2.5, -2.5, -2.5, -5);
          canvas.drawPath(p, veinPaint);
          canvas.restore();
        }
        canvas.restore();

        // Rising steam puff on left.
        final puffPhase = (progress * 2) % 1.0;
        canvas.drawCircle(
          Offset(42 - puffPhase * 8, 62 - puffPhase * 18),
          5.0 + puffPhase * 3.0,
          Paint()
            ..color = const Color(0xFFE2E8F0)
                .withValues(alpha: (1.0 - puffPhase) * 0.7),
        );
        break;
      case MisaExpression.sulking:
        // Grumpy little puff spiral on upper-right.
        final bob = math.sin(t * 2) * 2.5;
        final puffPaint = Paint()
          ..color = const Color(0xFF94A3B8).withValues(alpha: 0.75)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(
          Rect.fromLTWH(150, 50 + bob, 14, 14),
          0.2,
          math.pi * 1.45,
          false,
          puffPaint,
        );
        canvas.drawArc(
          Rect.fromLTWH(154, 54 + bob, 7, 7),
          0.8,
          math.pi * 1.2,
          false,
          puffPaint,
        );
        break;
      case MisaExpression.daydreaming:
        // Floating soft dreamy bubbles.
        final drift = math.sin(t) * 3.5;
        final bubblePaint = Paint()
          ..color = const Color(0xFFBAE6FD).withValues(alpha: 0.65);
        canvas.drawCircle(Offset(148, 56 + drift * 0.5), 3.6, bubblePaint);
        canvas.drawCircle(Offset(158, 44 + drift * 0.8), 5.6, bubblePaint);
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(170, 30 + drift),
            width: 22,
            height: 15,
          ),
          Paint()..color = const Color(0xFFE0F2FE).withValues(alpha: 0.78),
        );
        break;
      case MisaExpression.thinking:
        // Three pulsing thinking dots floating upper-right.
        for (int i = 0; i < 3; i++) {
          final dy = math.sin(t * 3 - i * 0.9) * 3.0;
          canvas.drawCircle(
            Offset(148.0 + i * 9.5, 52.0 - i * 6.0 + dy),
            2.6 + i * 0.9,
            Paint()..color = const Color(0xFFF59E0B).withValues(alpha: 0.82),
          );
        }
        break;
      case MisaExpression.loved:
        // Floating soft pink hearts!
        for (int i = 0; i < 3; i++) {
          final phase = (progress + i * 0.33) % 1.0;
          final x = i == 0
              ? 36.0 + math.sin(t * 2) * 4
              : (i == 1 ? 164.0 + math.cos(t * 2) * 4 : 152.0);
          final y = 96.0 - phase * 58.0;
          final alpha = math.sin(phase * math.pi).clamp(0.0, 1.0);
          canvas.save();
          canvas.translate(x, y);
          canvas.scale(0.65 + i * 0.12);
          canvas.drawPath(
            _heartPath(8.5),
            Paint()..color = const Color(0xFFFF4D8D).withValues(alpha: alpha),
          );
          canvas.restore();
        }
        break;
      case MisaExpression.sleepy:
        // Floating animated Zzz.
        for (int i = 0; i < 3; i++) {
          final phase = (progress + i * 0.33) % 1.0;
          final x = 144.0 + phase * 24.0;
          final y = 66.0 - phase * 42.0;
          final alpha = math.sin(phase * math.pi).clamp(0.0, 1.0);
          final sz = 5.5 + phase * 4.5;
          _drawZGlyph(
            canvas,
            Offset(x, y),
            sz,
            const Color(0xFF6366F1).withValues(alpha: alpha * 0.85),
          );
        }
        break;
      case MisaExpression.cool:
        // Subtle cool glint sparkle near sunglasses.
        _drawFourPointStar(
          canvas,
          Offset(146, 68 + math.sin(t * 2) * 2),
          6.2 * (0.65 + 0.35 * math.sin(t * 4)),
          const Color(0xFFFBBF24),
        );
        break;
      case MisaExpression.sad:
      case MisaExpression.crying:
        // Subtle sad raindrop accent on upper-right.
        final dropP = (progress * 1.5) % 1.0;
        final dropY = 44.0 + dropP * 24.0;
        final alpha = math.sin(dropP * math.pi).clamp(0.0, 1.0);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(158, dropY), width: 5, height: 8),
          Paint()..color = const Color(0xFF38BDF8).withValues(alpha: alpha * 0.75),
        );
        break;
    }
  }

  void _drawZGlyph(Canvas canvas, Offset center, double size, Color color) {
    final half = size / 2;
    final path = Path()
      ..moveTo(center.dx - half, center.dy - half)
      ..lineTo(center.dx + half, center.dy - half)
      ..lineTo(center.dx - half, center.dy + half)
      ..lineTo(center.dx + half, center.dy + half);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  Path _heartPath(double r) {
    return Path()
      ..moveTo(0, r * 0.78)
      ..cubicTo(-r * 1.25, r * 0.10, -r * 1.15, -r * 0.95, 0, -r * 0.32)
      ..cubicTo(r * 1.15, -r * 0.95, r * 1.25, r * 0.10, 0, r * 0.78)
      ..close();
  }

  void _drawFourPointStar(
    Canvas canvas,
    Offset center,
    double radius,
    Color color,
  ) {
    final path = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..quadraticBezierTo(center.dx, center.dy, center.dx + radius, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy + radius)
      ..quadraticBezierTo(center.dx, center.dy, center.dx - radius, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy - radius)
      ..close();
    canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.92));
  }

  @override
  bool shouldRepaint(covariant _MisaPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.expression != expression ||
        oldDelegate.pose != pose ||
        oldDelegate.animation != animation ||
        oldDelegate.showHat != showHat ||
        oldDelegate.showEffects != showEffects ||
        oldDelegate.blinkOverride != blinkOverride;
  }
}
