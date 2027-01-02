import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/focus_controller.dart';
import '../../providers/tasks_controller.dart';
import '../../services/haptic_service.dart';
import '../../theme/app_theme.dart';
import '../misa_mascot.dart';

enum _MisaRoamState {
  idle,
  preWalk,
  walk,
  settle,
  think,
  react,
  tapJump,
}

/// A calm horizontal ledge above the Dashboard's FocusQuickCard where Misa
/// occasionally strolls, pauses to think, reacts to taps, and responds subtly
/// to the selected date, focus timer, and daily task mood.
class MisaRoamBar extends StatefulWidget {
  const MisaRoamBar({
    super.key,
    required this.selectedDate,
    this.mascotSize = 48,
    this.barHeight = 48,
    this.random,
  });

  final DateTime selectedDate;
  final double mascotSize;
  final double barHeight;

  /// Optional seeded [math.Random] for deterministic widget testing.
  final math.Random? random;

  @override
  State<MisaRoamBar> createState() => _MisaRoamBarState();
}

class _MisaRoamBarState extends State<MisaRoamBar>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final math.Random _random = widget.random ?? math.Random();
  late final AnimationController _moveController;
  late final AnimationController _posePopController;
  late final AnimationController _turnController;

  double _startX = -0.35;
  double _targetX = -0.35;
  double _currentX = -0.35;
  double _pendingWalkTargetX = -0.35;
  bool _facingLeft = false;
  double _turnStart = 1.0;
  double _turnTarget = 1.0;
  bool _disableAnimations = false;
  bool _isAppResumed = true;
  bool _isFocusRunning = false;
  bool _isNightMode = false;
  _MisaRoamState _state = _MisaRoamState.idle;
  MisaPose _restPose = MisaPose.standing;
  MisaPose? _lastPose;
  Timer? _nextActionTimer;

  bool get _canRoam =>
      mounted &&
      !_disableAnimations &&
      _isAppResumed &&
      !_isFocusRunning &&
      !_isNightMode &&
      context.shape.showsMisa;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _moveController = AnimationController(vsync: this)
      ..addListener(_handleMoveTick)
      ..addStatusListener(_handleMoveStatus);
    _posePopController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
      value: 1.0,
    );
    _turnController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 170),
      value: 1.0,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_disableAnimations) {
      _syncLoop();
    } else if (_nextActionTimer == null && !_moveController.isAnimating) {
      _syncLoop();
    }
  }

  @override
  void didUpdateWidget(covariant MisaRoamBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_sameDay(oldWidget.selectedDate, widget.selectedDate) && _canRoam) {
      // Gently walk toward a slot corresponding to the selected weekday.
      final weekdayNormalized =
          ((widget.selectedDate.weekday - 1) / 6.0) * 1.88 - 0.94;
      _walkTo(weekdayNormalized.clamp(-0.98, 0.98));
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    if (resumed == _isAppResumed) return;
    _isAppResumed = resumed;
    _syncLoop();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _nextActionTimer?.cancel();
    _turnController.dispose();
    _posePopController.dispose();
    _moveController.dispose();
    super.dispose();
  }

  void _triggerPosePop() {
    if (_disableAnimations) return;
    _posePopController.forward(from: 0.0);
  }

  void _setFacing({required bool left}) {
    if (_facingLeft == left) return;
    _facingLeft = left;
    final nextTarget = left ? -1.0 : 1.0;
    if (_disableAnimations) {
      _turnStart = nextTarget;
      _turnTarget = nextTarget;
      _turnController.value = 1.0;
      return;
    }
    _turnStart = _currentTurnScale;
    _turnTarget = nextTarget;
    _turnController.forward(from: 0.0);
  }

  double get _currentTurnScale {
    final t = Curves.easeInOutCubic.transform(_turnController.value);
    final raw = _turnStart + (_turnTarget - _turnStart) * t;
    // Avoid zero-width matrix during midpoint of turn.
    if (raw.abs() < 0.08) return raw.isNegative ? -0.08 : 0.08;
    return raw;
  }

  (double, double, double) _currentSquashStretch() {
    if (_disableAnimations) return (1.0, 1.0, 0.0);
    if (_state == _MisaRoamState.preWalk) {
      final lean = _facingLeft ? -0.07 : 0.07;
      return (1.07, 0.91, lean);
    }
    final v = _posePopController.value;
    if (v >= 1.0) return (1.0, 1.0, 0.0);
    // Quick squash on change (0 -> 0.32), then soft elastic settle (0.32 -> 1.0).
    if (v < 0.32) {
      final p = Curves.easeOut.transform(v / 0.32);
      return (1.0 + 0.09 * p, 1.0 - 0.10 * p, 0.0);
    }
    final p = Curves.easeOutBack.transform((v - 0.32) / 0.68);
    return (1.09 - 0.09 * p, 0.90 + 0.10 * p, 0.0);
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  void _syncLoop() {
    _nextActionTimer?.cancel();
    _nextActionTimer = null;

    if (!_canRoam) {
      _moveController.stop();
      if (_state != _MisaRoamState.idle) {
        setState(() => _state = _MisaRoamState.idle);
      }
      return;
    }

    _scheduleNext(const Duration(milliseconds: 2200));
  }

  void _scheduleNext(Duration delay) {
    _nextActionTimer?.cancel();
    if (!_canRoam) return;
    _nextActionTimer = Timer(delay, _pickNextBehavior);
  }

  void _handleMoveTick() {
    final t = Curves.easeInOutSine.transform(_moveController.value);
    setState(() {
      _currentX = _startX + (_targetX - _startX) * t;
    });
  }

  void _handleMoveStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) return;
    setState(() {
      _currentX = _targetX;
      _restPose = MisaPose.standing;
      _state = _MisaRoamState.settle;
    });
    _triggerPosePop();
    _setFacing(left: false);
    // Smooth settle into calm idle while keeping the SAME personalized mood.
    _scheduleNextWith(const Duration(milliseconds: 220), () {
      if (!_canRoam) return;
      setState(() {
        _state = _MisaRoamState.idle;
      });
      _scheduleNext(_randomDuration(minMs: 7500, maxMs: 13500));
    });
  }

  void _scheduleNextWith(Duration delay, VoidCallback action) {
    _nextActionTimer?.cancel();
    if (!_canRoam) return;
    _nextActionTimer = Timer(delay, action);
  }

  void _pickNextBehavior() {
    if (!_canRoam) return;
    final roll = _random.nextDouble();

    // Calm, non-dizzying rhythm: mostly rest in the personalized mood,
    // occasionally stroll or pause to think.
    if (roll < 0.55) {
      // Gently alternate between standing and sitting without sudden mood flips.
      final nextPose = _restPose == MisaPose.standing &&
              DateTime.now().hour >= 17 &&
              _random.nextDouble() < 0.45
          ? MisaPose.sitting
          : MisaPose.standing;
      final poseChanged = nextPose != _restPose;
      setState(() {
        _restPose = nextPose;
        _state = _MisaRoamState.idle;
      });
      if (poseChanged) _triggerPosePop();
      _scheduleNext(_randomDuration(minMs: 8500, maxMs: 14500));
    } else if (roll < 0.85) {
      _walkTo(_pickRandomTarget());
    } else {
      _enterThink();
    }
  }

  double _pickRandomTarget() {
    for (var i = 0; i < 6; i++) {
      final candidate = -0.96 + _random.nextDouble() * 1.92;
      if ((candidate - _currentX).abs() >= 0.30) {
        return candidate;
      }
    }
    return _currentX >= 0 ? -0.78 : 0.78;
  }

  void _walkTo(double targetX) {
    final clamped = targetX.clamp(-0.98, 0.98);
    final distance = (clamped - _currentX).abs();
    if (distance < 0.08) {
      _enterThink();
      return;
    }

    _nextActionTimer?.cancel();
    _moveController.stop();
    _pendingWalkTargetX = clamped;
    final walkLeft = clamped < _currentX;

    // Level 2 anticipation: brief crouch & lean before stepping into walk.
    setState(() {
      _state = _MisaRoamState.preWalk;
    });
    _setFacing(left: walkLeft);
    _triggerPosePop();

    _scheduleNextWith(const Duration(milliseconds: 150), () {
      if (!_canRoam) return;
      final durationMs = (1600 + distance * 2100).round().clamp(1600, 3800);
      setState(() {
        _startX = _currentX;
        _targetX = _pendingWalkTargetX;
        _state = _MisaRoamState.walk;
      });
      _moveController
        ..duration = Duration(milliseconds: durationMs)
        ..forward(from: 0.0);
    });
  }

  void _enterThink() {
    if (!_canRoam) return;
    _moveController.stop();
    setState(() {
      _state = _MisaRoamState.think;
    });
    _setFacing(left: false);
    _scheduleNext(_randomDuration(minMs: 4200, maxMs: 5600));
  }

  void _handleTap() {
    HapticService.action();
    if (_disableAnimations || _isFocusRunning) return;
    _moveController.stop();
    setState(() => _state = _MisaRoamState.tapJump);
    _setFacing(left: false);
    _triggerPosePop();
    _scheduleNext(const Duration(milliseconds: 1400));
  }

  Duration _randomDuration({required int minMs, required int maxMs}) =>
      Duration(milliseconds: minMs + _random.nextInt(maxMs - minMs));

  static (MisaPose, MisaExpression, bool) _moodFor(TasksController tasks) {
    final now = DateTime.now();
    final hour = now.hour;
    if (hour >= 22 || hour < 5) {
      return (MisaPose.lyingBelly, MisaExpression.sleepy, true);
    }
    final today = DateTime(now.year, now.month, now.day);
    var overdueCount = 0;
    var todayTotal = 0;
    var allTodayDone = true;
    for (final t in tasks.allTasks) {
      if (!t.isCompleted && t.due != null) {
        final dueDate = DateTime(t.due!.year, t.due!.month, t.due!.day);
        if (dueDate.isBefore(today)) {
          overdueCount += 1;
          if (overdueCount >= 3) {
            return (MisaPose.standing, MisaExpression.thinking, false);
          }
        }
      }
      if (t.isVisibleOnDate(today)) {
        todayTotal += 1;
        if (!t.isCompleted) {
          allTodayDone = false;
        }
      }
    }
    if (todayTotal > 0 && allTodayDone) {
      return (MisaPose.standing, MisaExpression.proud, false);
    }
    if (hour >= 18) {
      return (MisaPose.sitting, MisaExpression.daydreaming, false);
    }
    return (MisaPose.standing, MisaExpression.happy, false);
  }

  (MisaPose, MisaExpression, MisaAnimation) _resolveVisual(
    MisaPose moodPose,
    MisaExpression moodExpression,
  ) {
    if (_isFocusRunning) {
      return (
        MisaPose.meditating,
        MisaExpression.daydreaming,
        MisaAnimation.float,
      );
    }
    if (_isNightMode) {
      return (
        MisaPose.lyingBelly,
        MisaExpression.sleepy,
        MisaAnimation.breathe,
      );
    }
    return switch (_state) {
      _MisaRoamState.idle => (
          _restPose,
          moodExpression,
          MisaAnimation.auto,
        ),
      // Keep the user's current mood expression during preWalk/walk/settle so
      // Misa never flickers into hardcoded `happy` and back again.
      _MisaRoamState.preWalk => (
          MisaPose.standing,
          moodExpression,
          MisaAnimation.idle,
        ),
      _MisaRoamState.walk => (
          MisaPose.standing,
          moodExpression,
          MisaAnimation.walk,
        ),
      _MisaRoamState.settle => (
          MisaPose.standing,
          moodExpression,
          MisaAnimation.idle,
        ),
      _MisaRoamState.think => (
          _restPose,
          MisaExpression.thinking,
          MisaAnimation.sway,
        ),
      _MisaRoamState.react => (
          MisaPose.standing,
          moodExpression,
          MisaAnimation.wave,
        ),
      _MisaRoamState.tapJump => (
          MisaPose.cheering,
          MisaExpression.playful,
          MisaAnimation.jump,
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    if (!context.shape.showsMisa) return const SizedBox.shrink();

    final focusRunning = context.select<FocusController?, bool>(
      (focus) => focus?.isRunning ?? false,
    );
    if (focusRunning != _isFocusRunning) {
      _isFocusRunning = focusRunning;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncLoop();
      });
    }

    final (moodPose, moodExpression, isNight) =
        context.select<TasksController, (MisaPose, MisaExpression, bool)>(
      _moodFor,
    );
    if (isNight != _isNightMode) {
      _isNightMode = isNight;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncLoop();
      });
    }
    final (pose, expression, animation) =
        _resolveVisual(moodPose, moodExpression);

    if (_lastPose != null && _lastPose != pose && !_disableAnimations) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _triggerPosePop();
      });
    }
    _lastPose = pose;

    return RepaintBoundary(
      child: SizedBox(
        height: widget.barHeight,
        width: double.infinity,
        child: Align(
          alignment: Alignment(_currentX, 1.0),
          child: AnimatedBuilder(
            animation: Listenable.merge([_posePopController, _turnController]),
            builder: (context, child) {
              final (scaleX, scaleY, leanAngle) = _currentSquashStretch();
              final turnScaleX =
                  _state == _MisaRoamState.walk ? _currentTurnScale : 1.0;
              return Transform(
                alignment: Alignment.bottomCenter,
                transform: Matrix4.identity()
                  ..rotateZ(leanAngle)
                  ..scaleByDouble(scaleX * turnScaleX, scaleY, 1.0, 1.0),
                child: child,
              );
            },
            child: MisaMascot(
              size: widget.mascotSize,
              pose: pose,
              expression: expression,
              animation: _disableAnimations ? MisaAnimation.none : animation,
              onTap: _handleTap,
            ),
          ),
        ),
      ),
    );
  }
}
