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

enum _MeteorPhase { ready, playing, finished }

class _FallingItem {
  _FallingItem({
    required this.id,
    required this.x,
    required this.y,
    required this.radius,
    required this.speedY,
    required this.driftX,
    required this.isStar,
    required this.angle,
  });

  final int id;
  double x;
  double y;
  final double radius;
  final double speedY;
  final double driftX;
  final bool isStar;
  double angle;
}

class _BurstPopup {
  _BurstPopup({
    required this.x,
    required this.y,
    required this.text,
    required this.color,
  });

  final double x;
  final double y;
  final String text;
  final Color color;
  double age = 0;
}

class WhackMeteorGameScreen extends StatefulWidget {
  const WhackMeteorGameScreen({super.key});

  static Future<void> open(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'break_game_whack_meteor'),
        builder: (_) => const WhackMeteorGameScreen(),
      ),
    );
  }

  @override
  State<WhackMeteorGameScreen> createState() => _WhackMeteorGameScreenState();
}

class _WhackMeteorGameScreenState extends State<WhackMeteorGameScreen>
    with SingleTickerProviderStateMixin {
  static const double _roundDurationSeconds = 45.0;
  static const int _maxLives = 3;

  late final Ticker _ticker;
  final math.Random _rng = math.Random();
  Duration _lastElapsed = Duration.zero;

  _MeteorPhase _phase = _MeteorPhase.ready;
  double _timeLeft = _roundDurationSeconds;
  double _spawnCooldown = 0.7;
  int _nextId = 1;
  int _score = 0;
  int _bestScore = 0;
  int _combo = 0;
  int _lives = _maxLives;
  bool _newBest = false;
  double _hurtFlashTimer = 0;
  double _happyTimer = 0;
  bool _breakBannerDismissed = false;
  FocusTimerMode? _lastObservedMode;

  final List<_FallingItem> _items = <_FallingItem>[];
  final List<_BurstPopup> _popups = <_BurstPopup>[];
  final List<Offset> _bgStars = <Offset>[];

  double _fieldWidth = 360;
  double _fieldHeight = 460;

  @override
  void initState() {
    super.initState();
    for (int i = 0; i < 24; i++) {
      _bgStars.add(Offset(_rng.nextDouble(), _rng.nextDouble() * 0.78));
    }
    _loadBestScore();
    _ticker = createTicker(_onTick)..start();
  }

  Future<void> _loadBestScore() async {
    final best = await BreakGameScoreService.getWhackMeteorBest();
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
      _phase = _MeteorPhase.playing;
      _timeLeft = _roundDurationSeconds;
      _spawnCooldown = 0.5;
      _score = 0;
      _combo = 0;
      _lives = _maxLives;
      _newBest = false;
      _hurtFlashTimer = 0;
      _happyTimer = 0;
      _items.clear();
      _popups.clear();
    });
  }

  Future<void> _finishGame() async {
    final finalScore = _score;
    final previousBest = _bestScore;
    final savedBest = await BreakGameScoreService.saveWhackMeteorScore(
      finalScore,
    );
    if (!mounted) return;
    setState(() {
      _phase = _MeteorPhase.finished;
      _bestScore = savedBest;
      _newBest = finalScore > previousBest && finalScore > 0;
    });
  }

  void _spawnItem() {
    final elapsedRatio =
        (1.0 - (_timeLeft / _roundDurationSeconds)).clamp(0.0, 1.0);
    final isStar = _rng.nextDouble() < 0.2;
    final radius = isStar ? 22.0 : (21.0 + _rng.nextDouble() * 10.0);
    final x = radius + 12 + _rng.nextDouble() * math.max(1, _fieldWidth - 2 * (radius + 12));
    final speedY = (isStar ? 125.0 : 95.0) +
        elapsedRatio * 95.0 +
        _rng.nextDouble() * 45.0;
    final driftX = (_rng.nextDouble() - 0.5) * 28.0;

    _items.add(
      _FallingItem(
        id: _nextId++,
        x: x,
        y: -radius - 8,
        radius: radius,
        speedY: speedY,
        driftX: driftX,
        isStar: isStar,
        angle: _rng.nextDouble() * math.pi * 2,
      ),
    );
  }

  void _handleTapDown(TapDownDetails details) {
    if (_phase != _MeteorPhase.playing) return;
    final pos = details.localPosition;

    // Hit-test from frontmost item with generous touch padding for mobile.
    for (int i = _items.length - 1; i >= 0; i--) {
      final item = _items[i];
      final dx = pos.dx - item.x;
      final dy = pos.dy - item.y;
      final hitRadius = item.radius + 18;
      if (dx * dx + dy * dy <= hitRadius * hitRadius) {
        HapticFeedback.lightImpact();
        _items.removeAt(i);
        _combo += 1;
        final base = item.isStar ? 3 : 1;
        final bonus = _combo >= 5 ? 1 : 0;
        final gained = base + bonus;
        _score += gained;
        _happyTimer = 0.45;
        _popups.add(
          _BurstPopup(
            x: item.x,
            y: item.y,
            text: item.isStar ? '+$gained ★' : '+$gained',
            color: item.isStar
                ? const Color(0xFFFACC15)
                : const Color(0xFF38BDF8),
          ),
        );
        setState(() {});
        return;
      }
    }
  }

  void _onTick(Duration elapsed) {
    final dtRaw = _lastElapsed == Duration.zero
        ? 0.016
        : (elapsed - _lastElapsed).inMicroseconds / 1e6;
    _lastElapsed = elapsed;
    final dt = dtRaw.clamp(0.0, 0.05);

    if (!mounted) return;
    if (_phase != _MeteorPhase.playing) return;

    _timeLeft = math.max(0, _timeLeft - dt);
    if (_hurtFlashTimer > 0) _hurtFlashTimer = math.max(0, _hurtFlashTimer - dt);
    if (_happyTimer > 0) _happyTimer = math.max(0, _happyTimer - dt);

    // Spawn meteors & bonus stars faster as the round progresses.
    _spawnCooldown -= dt;
    if (_spawnCooldown <= 0) {
      _spawnItem();
      final elapsedRatio =
          (1.0 - (_timeLeft / _roundDurationSeconds)).clamp(0.0, 1.0);
      final minGap = 0.42 - elapsedRatio * 0.14;
      final maxGap = 1.05 - elapsedRatio * 0.35;
      _spawnCooldown = minGap + _rng.nextDouble() * (maxGap - minGap);
    }

    final groundY = _fieldHeight - 78;
    bool lostLife = false;

    for (int i = _items.length - 1; i >= 0; i--) {
      final item = _items[i];
      item.y += item.speedY * dt;
      item.x += item.driftX * dt;
      item.angle += (item.isStar ? 2.4 : 1.4) * dt;

      if (item.x < item.radius) {
        item.x = item.radius;
      } else if (item.x > _fieldWidth - item.radius) {
        item.x = _fieldWidth - item.radius;
      }

      if (item.y - item.radius > groundY) {
        _items.removeAt(i);
        if (!item.isStar) {
          _combo = 0;
          _lives -= 1;
          _hurtFlashTimer = 0.38;
          lostLife = true;
        }
      }
    }

    for (int i = _popups.length - 1; i >= 0; i--) {
      _popups[i].age += dt;
      if (_popups[i].age >= 0.7) {
        _popups.removeAt(i);
      }
    }

    if (lostLife) {
      HapticFeedback.heavyImpact();
    }

    if (_lives <= 0 || _timeLeft <= 0) {
      _finishGame();
    } else {
      setState(() {});
    }
  }

  DinoExpression get _dinoExpression {
    if (_phase == _MeteorPhase.finished) {
      return _newBest ? DinoExpression.cheerful : DinoExpression.happy;
    }
    if (_hurtFlashTimer > 0) return DinoExpression.curious;
    if (_happyTimer > 0) return DinoExpression.playful;
    if (_phase == _MeteorPhase.playing) return DinoExpression.focused;
    return DinoExpression.happy;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;

    return Consumer<FocusController>(
      builder: (context, focus, _) {
        final switchedToFocus =
            _lastObservedMode != null &&
            _lastObservedMode != FocusTimerMode.focus &&
            focus.mode == FocusTimerMode.focus;
        if (switchedToFocus && _phase == _MeteorPhase.playing) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            _finishGame();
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
            title: Text(l10n.breakGameWhackMeteorTitle),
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
                      // Score & Best row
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
                      const SizedBox(height: 10),

                      // Round timer & lives bar
                      Row(
                        children: [
                          // Lives
                          Row(
                            children: List.generate(_maxLives, (i) {
                              final alive = i < _lives;
                              return Padding(
                                padding: const EdgeInsets.only(right: 3),
                                child: Icon(
                                  alive
                                      ? LucideIcons.heart
                                      : LucideIcons.heart,
                                  size: 20,
                                  color: alive
                                      ? const Color(0xFFEF4444)
                                      : palette.textMuted.withValues(
                                          alpha: 0.45,
                                        ),
                                ),
                              );
                            }),
                          ),
                          const SizedBox(width: 10),
                          // Round progress bar
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: _timeLeft / _roundDurationSeconds,
                                minHeight: 8,
                                backgroundColor: palette.surfaceSubtle,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  _timeLeft <= 8
                                      ? const Color(0xFFEF4444)
                                      : const Color(0xFF10B981),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 34,
                            child: Text(
                              '${_timeLeft.ceil()}s',
                              textAlign: TextAlign.end,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: palette.textPrimary,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Space arena
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTapDown: _handleTapDown,
                          child: Container(
                            width: double.infinity,
                            decoration: shape.cardDecoration(palette),
                            clipBehavior: Clip.antiAlias,
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                _fieldWidth = constraints.maxWidth;
                                _fieldHeight = constraints.maxHeight;

                                return Stack(
                                  children: [
                                    // Deep night sky background
                                    Positioned.fill(
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: _hurtFlashTimer > 0
                                                ? const [
                                                    Color(0xFF3F1D2E),
                                                    Color(0xFF4C1D24),
                                                  ]
                                                : const [
                                                    Color(0xFF0F172A),
                                                    Color(0xFF1E293B),
                                                    Color(0xFF1E3A5F),
                                                  ],
                                          ),
                                        ),
                                      ),
                                    ),

                                    // Distant stars
                                    ..._bgStars.map(
                                      (pt) => Positioned(
                                        left: pt.dx * _fieldWidth,
                                        top: pt.dy * _fieldHeight,
                                        child: Container(
                                          width: 3,
                                          height: 3,
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(
                                              alpha: 0.45,
                                            ),
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ),
                                    ),

                                    // Combo pill
                                    if (_phase == _MeteorPhase.playing &&
                                        _combo >= 3)
                                      Positioned(
                                        top: 12,
                                        right: 12,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF59E0B)
                                                .withValues(alpha: 0.22),
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                            border: Border.all(
                                              color: const Color(0xFFFBBF24),
                                            ),
                                          ),
                                          child: Text(
                                            'x$_combo',
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w800,
                                              color: Color(0xFFFDE047),
                                            ),
                                          ),
                                        ),
                                      ),

                                    // Falling meteors & stars
                                    ..._items.map(
                                      (item) => Positioned(
                                        left: item.x - item.radius - 8,
                                        top: item.y - item.radius - 16,
                                        width: (item.radius + 8) * 2,
                                        height: (item.radius + 16) * 2,
                                        child: CustomPaint(
                                          painter: _FallingItemPainter(
                                            isStar: item.isStar,
                                            angle: item.angle,
                                          ),
                                        ),
                                      ),
                                    ),

                                    // Floating popups
                                    ..._popups.map((p) {
                                      final t = (p.age / 0.7).clamp(0.0, 1.0);
                                      return Positioned(
                                        left: p.x - 24,
                                        top: p.y - 20 - t * 38,
                                        child: Opacity(
                                          opacity: 1.0 - t,
                                          child: Text(
                                            p.text,
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w900,
                                              color: p.color,
                                            ),
                                          ),
                                        ),
                                      );
                                    }),

                                    // Planet ground curve
                                    Positioned(
                                      left: -40,
                                      right: -40,
                                      bottom: -60,
                                      height: 145,
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                              Color(0xFF10B981),
                                              Color(0xFF065F46),
                                            ],
                                          ),
                                          borderRadius: BorderRadius.vertical(
                                            top: Radius.elliptical(
                                              _fieldWidth,
                                              120,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),

                                    // Dino defender
                                    Positioned(
                                      bottom: 18,
                                      left: (_fieldWidth - 74) / 2,
                                      child: DinoCharacterArt(
                                        size: 74,
                                        expression: _dinoExpression,
                                        showFlair: _combo >= 5 || _newBest,
                                      ),
                                    ),

                                    // Ready overlay
                                    if (_phase == _MeteorPhase.ready)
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
                                                l10n.breakGameWhackMeteorTitle,
                                                style: TextStyle(
                                                  fontSize: 19,
                                                  fontWeight: FontWeight.w800,
                                                  color: palette.textPrimary,
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              Text(
                                                l10n.breakGameWhackMeteorHint,
                                                textAlign: TextAlign.center,
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  color: palette.textSecondary,
                                                  height: 1.4,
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
                                                  LucideIcons.play,
                                                ),
                                                label: Text(
                                                  l10n.breakGameStart,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),

                                    // Finished overlay
                                    if (_phase == _MeteorPhase.finished)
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
                                                    : l10n.breakGameRoundDone,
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

class _FallingItemPainter extends CustomPainter {
  _FallingItemPainter({required this.isStar, required this.angle});

  final bool isStar;
  final double angle;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.62);

    if (isStar) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(angle);
      final path = Path();
      const outer = 19.0;
      const inner = 9.0;
      for (int i = 0; i < 10; i++) {
        final r = i.isEven ? outer : inner;
        final a = (i * math.pi / 5) - math.pi / 2;
        final pt = Offset(math.cos(a) * r, math.sin(a) * r);
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();

      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFFFACC15).withValues(alpha: 0.3)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
      canvas.drawPath(path, Paint()..color = const Color(0xFFFDE047));
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFFF59E0B)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      canvas.restore();
      return;
    }

    // Meteor tail
    final tailPath = Path()
      ..moveTo(center.dx - 13, center.dy - 4)
      ..lineTo(center.dx, 0)
      ..lineTo(center.dx + 13, center.dy - 4)
      ..close();
    canvas.drawPath(
      tailPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0x00F97316),
            Color(0xCCF97316),
            Color(0xFFFDE047),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, center.dy)),
    );

    // Meteor rock body
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    final rockR = math.min(size.width, size.height) * 0.31;
    canvas.drawCircle(
      Offset.zero,
      rockR + 3,
      Paint()..color = const Color(0xFFFB923C).withValues(alpha: 0.35),
    );
    canvas.drawCircle(Offset.zero, rockR, Paint()..color = const Color(0xFF7C2D12));
    canvas.drawCircle(
      Offset(-rockR * 0.28, -rockR * 0.24),
      rockR * 0.24,
      Paint()..color = const Color(0xFF431407),
    );
    canvas.drawCircle(
      Offset(rockR * 0.3, rockR * 0.16),
      rockR * 0.18,
      Paint()..color = const Color(0xFF431407),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FallingItemPainter oldDelegate) =>
      oldDelegate.isStar != isStar || oldDelegate.angle != angle;
}
