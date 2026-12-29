import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'dart:math' as math;
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/focus_session_model.dart';
import '../providers/focus_controller.dart';
import '../services/break_game_score_service.dart';
import '../theme/app_theme.dart';
import '../widgets/break_games/break_game_shared.dart';
import '../widgets/dino_character_art.dart';

enum _DinoJumpPhase { ready, playing, gameOver }

enum _ObstacleKind { cactus, twinCactus, rock }

class _Obstacle {
  _Obstacle({
    required this.x,
    required this.width,
    required this.height,
    required this.kind,
  });

  /// Normalized horizontal position in world units [0..1+].
  double x;
  final double width;
  final double height;
  final _ObstacleKind kind;
}

class _Cloud {
  _Cloud({
    required this.x,
    required this.y,
    required this.scale,
    required this.speedFactor,
  });

  double x;
  final double y;
  final double scale;
  final double speedFactor;
}

class DinoJumpGameScreen extends StatefulWidget {
  const DinoJumpGameScreen({super.key});

  static Future<void> open(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'break_game_dino_jump'),
        builder: (_) => const DinoJumpGameScreen(),
      ),
    );
  }

  @override
  State<DinoJumpGameScreen> createState() => _DinoJumpGameScreenState();
}

class _DinoJumpGameScreenState extends State<DinoJumpGameScreen>
    with SingleTickerProviderStateMixin {
  static const double _dinoXRatio = 0.16;
  static const double _groundHeightRatio = 0.22;
  static const double _gravity = 1950.0; // px / s^2
  static const double _jumpVelocity = -720.0; // px / s
  static const double _baseSpeed = 300.0; // px / s
  static const double _maxSpeed = 620.0;
  static const double _dinoSize = 62.0;

  late final Ticker _ticker;
  final math.Random _rng = math.Random();

  Duration _lastElapsed = Duration.zero;
  _DinoJumpPhase _phase = _DinoJumpPhase.ready;

  double _dinoY = 0; // height above ground (>= 0)
  double _dinoVy = 0; // negative = going up
  double _runBobPhase = 0;
  double _groundOffset = 0;
  double _spawnCooldown = 1.0;
  double _distanceScore = 0;
  int _score = 0;
  int _bestScore = 0;
  bool _newBest = false;
  bool _breakBannerDismissed = false;
  FocusTimerMode? _lastObservedMode;

  final List<_Obstacle> _obstacles = <_Obstacle>[];
  final List<_Cloud> _clouds = <_Cloud>[];

  // Cached playfield dimensions updated in LayoutBuilder.
  double _fieldWidth = 360;
  double _fieldHeight = 420;

  @override
  void initState() {
    super.initState();
    _initClouds();
    _loadBestScore();
    _ticker = createTicker(_onTick)..start();
  }

  void _initClouds() {
    _clouds
      ..clear()
      ..addAll([
        _Cloud(x: 0.15, y: 0.16, scale: 0.9, speedFactor: 0.12),
        _Cloud(x: 0.55, y: 0.24, scale: 1.15, speedFactor: 0.08),
        _Cloud(x: 0.88, y: 0.12, scale: 0.75, speedFactor: 0.16),
      ]);
  }

  Future<void> _loadBestScore() async {
    final best = await BreakGameScoreService.getDinoJumpBest();
    if (!mounted) return;
    setState(() => _bestScore = best);
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _startGame() {
    HapticFeedback.lightImpact();
    setState(() {
      _phase = _DinoJumpPhase.playing;
      _dinoY = 0;
      _dinoVy = 0;
      _runBobPhase = 0;
      _distanceScore = 0;
      _score = 0;
      _newBest = false;
      _obstacles.clear();
      _spawnCooldown = 0.85;
    });
  }

  void _jump() {
    if (_phase == _DinoJumpPhase.ready) {
      _startGame();
      _dinoVy = _jumpVelocity;
      return;
    }
    if (_phase == _DinoJumpPhase.gameOver) {
      _startGame();
      return;
    }
    // Only allow jump when on or very close to the ground (coyote forgiveness).
    if (_dinoY <= 6) {
      HapticFeedback.selectionClick();
      _dinoVy = _jumpVelocity;
      _dinoY = math.max(_dinoY, 1);
    }
  }

  Future<void> _handleGameOver() async {
    HapticFeedback.mediumImpact();
    final finalScore = _score;
    final previousBest = _bestScore;
    final savedBest = await BreakGameScoreService.saveDinoJumpScore(finalScore);
    if (!mounted) return;
    setState(() {
      _phase = _DinoJumpPhase.gameOver;
      _bestScore = savedBest;
      _newBest = finalScore > previousBest && finalScore > 0;
    });
  }

  double get _currentSpeed {
    return math.min(_maxSpeed, _baseSpeed + _distanceScore * 0.42);
  }

  void _spawnObstacle() {
    final roll = _rng.nextDouble();
    final _ObstacleKind kind;
    final double width;
    final double height;

    if (roll < 0.48) {
      kind = _ObstacleKind.cactus;
      width = 24;
      height = 42 + _rng.nextDouble() * 14;
    } else if (roll < 0.78) {
      kind = _ObstacleKind.twinCactus;
      width = 40;
      height = 38 + _rng.nextDouble() * 12;
    } else {
      kind = _ObstacleKind.rock;
      width = 34;
      height = 28 + _rng.nextDouble() * 10;
    }

    _obstacles.add(
      _Obstacle(
        x: _fieldWidth + width + 16,
        width: width,
        height: height,
        kind: kind,
      ),
    );
  }

  void _onTick(Duration elapsed) {
    final dtRaw = _lastElapsed == Duration.zero
        ? 0.016
        : (elapsed - _lastElapsed).inMicroseconds / 1e6;
    _lastElapsed = elapsed;
    final dt = dtRaw.clamp(0.0, 0.05);

    if (!mounted) return;

    final speed = _phase == _DinoJumpPhase.playing ? _currentSpeed : 65.0;

    // Drift clouds gently even in ready state.
    for (final c in _clouds) {
      c.x -= (speed * c.speedFactor * dt) / math.max(1, _fieldWidth);
      if (c.x < -0.25) {
        c.x = 1.15 + _rng.nextDouble() * 0.2;
      }
    }

    if (_phase != _DinoJumpPhase.playing) {
      if (_phase == _DinoJumpPhase.ready) {
        _runBobPhase += dt * 4.2;
        setState(() {});
      }
      return;
    }

    // Update jump physics.
    _dinoVy += _gravity * dt;
    _dinoY -= _dinoVy * dt;
    if (_dinoY <= 0) {
      _dinoY = 0;
      _dinoVy = 0;
      _runBobPhase += dt * 15.0;
    }

    // Update ground & score.
    _groundOffset = (_groundOffset + speed * dt) % 48;
    _distanceScore += speed * dt * 0.045;
    _score = _distanceScore.floor();

    // Spawn obstacles with fair minimum spacing.
    _spawnCooldown -= dt;
    if (_spawnCooldown <= 0) {
      _spawnObstacle();
      final speedRatio =
          (_currentSpeed - _baseSpeed) / (_maxSpeed - _baseSpeed);
      final minGap = 1.15 - speedRatio * 0.42;
      final maxGap = 1.95 - speedRatio * 0.58;
      _spawnCooldown = minGap + _rng.nextDouble() * (maxGap - minGap);
    }

    // Move obstacles & check collision.
    final dinoLeft = _fieldWidth * _dinoXRatio + 14;
    final dinoRight = _fieldWidth * _dinoXRatio + _dinoSize - 14;
    final dinoBottom = _dinoY; // 0 = ground

    bool collided = false;
    for (final ob in _obstacles) {
      ob.x -= speed * dt;
      final obLeft = ob.x + 5;
      final obRight = ob.x + ob.width - 5;
      final obTop = ob.height - 6;

      final horizontalHit = dinoRight > obLeft && dinoLeft < obRight;
      final verticalHit = dinoBottom < obTop;
      if (horizontalHit && verticalHit) {
        collided = true;
        break;
      }
    }

    _obstacles.removeWhere((ob) => ob.x + ob.width < -20);

    if (collided) {
      _handleGameOver();
    } else {
      setState(() {});
    }
  }

  DinoExpression get _dinoExpression {
    switch (_phase) {
      case _DinoJumpPhase.ready:
        return DinoExpression.happy;
      case _DinoJumpPhase.playing:
        return _dinoY > 12 ? DinoExpression.playful : DinoExpression.focused;
      case _DinoJumpPhase.gameOver:
        return DinoExpression.curious;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Consumer<FocusController>(
      builder: (context, focus, _) {
        final switchedToFocus =
            _lastObservedMode != null &&
            _lastObservedMode != FocusTimerMode.focus &&
            focus.mode == FocusTimerMode.focus;
        if (switchedToFocus && _phase == _DinoJumpPhase.playing) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            _handleGameOver();
          });
        }
        final showBreakOver =
            !_breakBannerDismissed &&
            _lastObservedMode != null &&
            _lastObservedMode != FocusTimerMode.focus &&
            focus.mode == FocusTimerMode.focus;
        _lastObservedMode = focus.mode;

        return Scaffold(
          backgroundColor: palette.canvas,
          appBar: AppBar(
            title: Text(l10n.breakGameDinoJumpTitle),
            actions: const [
              Padding(
                padding: EdgeInsets.only(right: 12),
                child: Center(child: BreakTimerBadge()),
              ),
            ],
          ),
          body: Stack(
            children: [
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Column(
                    children: [
                      // Score strip
                      Row(
                        children: [
                          Expanded(
                            child: GameStatPill(
                              label: l10n.breakGameScore,
                              value: _score.toString(),
                              icon: LucideIcons.zap,
                              accentColor: palette.accent,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: GameStatPill(
                              label: l10n.breakGameBest,
                              value: _bestScore.toString(),
                              icon: LucideIcons.trophy,
                              accentColor: const Color(0xFFEAB308),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Interactive playfield
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTapDown: (_) => _jump(),
                          child: Container(
                            width: double.infinity,
                            decoration: shape.cardDecoration(palette),
                            clipBehavior: Clip.antiAlias,
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                _fieldWidth = constraints.maxWidth;
                                _fieldHeight = constraints.maxHeight;
                                final groundY =
                                    _fieldHeight * (1 - _groundHeightRatio);
                                final bobOffset =
                                    _dinoY == 0 &&
                                        _phase != _DinoJumpPhase.gameOver
                                    ? math.sin(_runBobPhase).abs() * 5
                                    : 0.0;

                                final skyTop = isDark
                                    ? const Color(0xFF132033)
                                    : const Color(0xFFE0F2FE);
                                final skyBottom = isDark
                                    ? const Color(0xFF1E293B)
                                    : const Color(0xFFF0FDF4);

                                return Stack(
                                  children: [
                                    // Sky gradient
                                    Positioned.fill(
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [skyTop, skyBottom],
                                          ),
                                        ),
                                      ),
                                    ),

                                    // Sun / Moon
                                    Positioned(
                                      top: 26,
                                      right: 28,
                                      child: Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: isDark
                                              ? const Color(0xFFFDE68A)
                                              : const Color(0xFFFBBF24),
                                          boxShadow: [
                                            BoxShadow(
                                              color:
                                                  (isDark
                                                          ? const Color(
                                                              0xFFFDE68A,
                                                            )
                                                          : const Color(
                                                              0xFFFBBF24,
                                                            ))
                                                      .withValues(alpha: 0.35),
                                              blurRadius: 18,
                                              spreadRadius: 4,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),

                                    // Clouds
                                    ..._clouds.map(
                                      (c) => Positioned(
                                        left: c.x * _fieldWidth,
                                        top: c.y * _fieldHeight,
                                        child: _CloudWidget(
                                          scale: c.scale,
                                          isDark: isDark,
                                        ),
                                      ),
                                    ),

                                    // Ground & scrolling pebbles
                                    Positioned(
                                      left: 0,
                                      right: 0,
                                      top: groundY,
                                      bottom: 0,
                                      child: CustomPaint(
                                        painter: _GroundPainter(
                                          offset: _groundOffset,
                                          isDark: isDark,
                                        ),
                                      ),
                                    ),

                                    // Obstacles
                                    ..._obstacles.map(
                                      (ob) => Positioned(
                                        left: ob.x,
                                        top: groundY - ob.height,
                                        width: ob.width,
                                        height: ob.height,
                                        child: CustomPaint(
                                          painter: _ObstaclePainter(
                                            kind: ob.kind,
                                            isDark: isDark,
                                          ),
                                        ),
                                      ),
                                    ),

                                    // Dino shadow
                                    Positioned(
                                      left: _fieldWidth * _dinoXRatio + 12,
                                      top: groundY - 4,
                                      child: Container(
                                        width: (_dinoSize - 24) *
                                            (1 - (_dinoY / 260).clamp(0.0, 0.55)),
                                        height: 7,
                                        decoration: BoxDecoration(
                                          color: Colors.black.withValues(
                                            alpha: isDark ? 0.32 : 0.14,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                      ),
                                    ),

                                    // Dino mascot
                                    Positioned(
                                      left: _fieldWidth * _dinoXRatio,
                                      top:
                                          groundY -
                                          _dinoSize -
                                          _dinoY -
                                          bobOffset +
                                          6,
                                      child: Transform.rotate(
                                        angle: _dinoY > 10 ? -0.1 : 0,
                                        child: DinoCharacterArt(
                                          size: _dinoSize,
                                          expression: _dinoExpression,
                                          showFlair:
                                              _phase == _DinoJumpPhase.ready ||
                                              _newBest,
                                        ),
                                      ),
                                    ),

                                    // Ready prompt
                                    if (_phase == _DinoJumpPhase.ready)
                                      Center(
                                        child: Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 70,
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 18,
                                              vertical: 10,
                                            ),
                                            decoration: BoxDecoration(
                                              color: palette.surface.withValues(
                                                alpha: 0.9,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                              border: Border.all(
                                                color: palette.hairline,
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  LucideIcons.hand,
                                                  size: 18,
                                                  color: palette.accent,
                                                ),
                                                const SizedBox(width: 6),
                                                Text(
                                                  l10n.breakGameTapToJump,
                                                  style: TextStyle(
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.w700,
                                                    color: palette.textPrimary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),

                                    // Game over overlay
                                    if (_phase == _DinoJumpPhase.gameOver)
                                      Center(
                                        child: Container(
                                          margin: const EdgeInsets.symmetric(
                                            horizontal: 28,
                                          ),
                                          padding: const EdgeInsets.all(20),
                                          decoration: shape.cardDecoration(
                                            palette,
                                          ),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                _newBest
                                                    ? l10n.breakGameNewBest
                                                    : l10n.breakGameGameOver,
                                                style: TextStyle(
                                                  fontSize: 20,
                                                  fontWeight: FontWeight.w800,
                                                  color: _newBest
                                                      ? const Color(0xFFEAB308)
                                                      : palette.textPrimary,
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                              Text(
                                                l10n.breakGameScoreSummary(
                                                  _score,
                                                  _bestScore,
                                                ),
                                                style: TextStyle(
                                                  fontSize: 13.5,
                                                  color: palette.textSecondary,
                                                  fontFeatures: const [
                                                    FontFeature.tabularFigures(),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(height: 16),
                                              FilledButton.icon(
                                                onPressed: _startGame,
                                                style: FilledButton.styleFrom(
                                                  backgroundColor:
                                                      palette.accent,
                                                  foregroundColor:
                                                      palette.onAccent,
                                                ),
                                                icon: const Icon(
                                                  LucideIcons.rotateCcw,
                                                ),
                                                label: Text(
                                                  l10n.breakGamePlayAgain,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        l10n.breakGameDinoJumpHint,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: palette.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (showBreakOver)
                BreakFinishedOverlay(
                  onBackToFocus: () => Navigator.of(context).pop(),
                  onKeepPlaying: () =>
                      setState(() => _breakBannerDismissed = true),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _CloudWidget extends StatelessWidget {
  const _CloudWidget({required this.scale, required this.isDark});

  final double scale;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final color = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : Colors.white.withValues(alpha: 0.85);
    return Transform.scale(
      scale: scale,
      child: SizedBox(
        width: 72,
        height: 28,
        child: Stack(
          children: [
            Positioned(
              left: 0,
              bottom: 0,
              child: Container(
                width: 72,
                height: 18,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Positioned(
              left: 12,
              top: 2,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
            ),
            Positioned(
              left: 30,
              top: 0,
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroundPainter extends CustomPainter {
  _GroundPainter({required this.offset, required this.isDark});

  final double offset;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final groundColor = isDark
        ? const Color(0xFF1F3A3D)
        : const Color(0xFFBBF7D0);
    final grassLineColor = isDark
        ? const Color(0xFF10B981)
        : const Color(0xFF22C55E);
    final pebbleColor = isDark
        ? Colors.white.withValues(alpha: 0.16)
        : const Color(0xFF15803D).withValues(alpha: 0.25);

    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = groundColor,
    );

    canvas.drawLine(
      Offset.zero,
      Offset(size.width, 0),
      Paint()
        ..color = grassLineColor
        ..strokeWidth = 3,
    );

    final pebblePaint = Paint()..color = pebbleColor;
    for (double x = -offset; x < size.width + 48; x += 48) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x + 8, 12, 12, 3.5),
          const Radius.circular(2),
        ),
        pebblePaint,
      );
      canvas.drawCircle(Offset(x + 32, 22), 2.2, pebblePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _GroundPainter oldDelegate) =>
      oldDelegate.offset != offset || oldDelegate.isDark != isDark;
}

class _ObstaclePainter extends CustomPainter {
  _ObstaclePainter({required this.kind, required this.isDark});

  final _ObstacleKind kind;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    if (kind == _ObstacleKind.rock) {
      final rockPaint = Paint()
        ..color = isDark ? const Color(0xFF64748B) : const Color(0xFF475569);
      final highlight = Paint()
        ..color = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
      final path = Path()
        ..moveTo(0, size.height)
        ..lineTo(size.width * 0.18, size.height * 0.35)
        ..lineTo(size.width * 0.55, 0)
        ..lineTo(size.width * 0.88, size.height * 0.28)
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(path, rockPaint);

      final chip = Path()
        ..moveTo(size.width * 0.22, size.height * 0.42)
        ..lineTo(size.width * 0.54, size.height * 0.1)
        ..lineTo(size.width * 0.52, size.height * 0.55)
        ..close();
      canvas.drawPath(chip, highlight);
      return;
    }

    final bodyColor = isDark
        ? const Color(0xFF059669)
        : const Color(0xFF15803D);
    final stripeColor = isDark
        ? const Color(0xFF34D399)
        : const Color(0xFF22C55E);
    final bodyPaint = Paint()..color = bodyColor;
    final stripePaint = Paint()..color = stripeColor;

    void drawSingleCactus(double left, double width, double height) {
      final top = size.height - height;
      final trunk = RRect.fromRectAndRadius(
        Rect.fromLTWH(left + width * 0.28, top, width * 0.44, height),
        const Radius.circular(6),
      );
      canvas.drawRRect(trunk, bodyPaint);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left + width * 0.38, top + 6, width * 0.12, height - 10),
          const Radius.circular(4),
        ),
        stripePaint,
      );
      // Left arm
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, top + height * 0.34, width * 0.32, width * 0.26),
          const Radius.circular(4),
        ),
        bodyPaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, top + height * 0.16, width * 0.24, height * 0.26),
          const Radius.circular(4),
        ),
        bodyPaint,
      );
      // Right arm
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            left + width * 0.68,
            top + height * 0.44,
            width * 0.32,
            width * 0.26,
          ),
          const Radius.circular(4),
        ),
        bodyPaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            left + width * 0.76,
            top + height * 0.26,
            width * 0.24,
            height * 0.26,
          ),
          const Radius.circular(4),
        ),
        bodyPaint,
      );
    }

    if (kind == _ObstacleKind.cactus) {
      drawSingleCactus(0, size.width, size.height);
    } else {
      drawSingleCactus(0, size.width * 0.52, size.height * 0.85);
      drawSingleCactus(size.width * 0.46, size.width * 0.54, size.height);
    }
  }

  @override
  bool shouldRepaint(covariant _ObstaclePainter oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.isDark != isDark;
}
