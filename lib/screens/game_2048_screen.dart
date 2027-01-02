import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'dart:math' as math;
import '../services/haptic_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/focus_session_model.dart';
import '../providers/focus_controller.dart';
import '../services/break_game_score_service.dart';
import '../theme/app_theme.dart';
import '../widgets/break_games/break_game_shared.dart';
import '../widgets/hihuu_loading_dots.dart';

enum _SwipeDir { left, right, up, down }

class Game2048Screen extends StatefulWidget {
  const Game2048Screen({super.key});

  static Future<void> open(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'break_game_2048'),
        builder: (_) => const Game2048Screen(),
      ),
    );
  }

  @override
  State<Game2048Screen> createState() => _Game2048ScreenState();
}

class _Game2048ScreenState extends State<Game2048Screen> {
  static const int _gridSize = 4;
  static const int _cellCount = _gridSize * _gridSize;

  final math.Random _rng = math.Random();
  List<int> _board = List<int>.filled(_cellCount, 0);
  List<int>? _previousBoard;
  int _score = 0;
  int _previousScore = 0;
  int _bestScore = 0;
  bool _hasWon = false;
  bool _winOverlayDismissed = false;
  bool _isGameOver = false;
  bool _isLoaded = false;
  bool _breakBannerDismissed = false;
  FocusTimerMode? _lastObservedMode;

  int? _lastSpawnIndex;
  final Set<int> _mergedIndices = <int>{};
  Offset _dragDelta = Offset.zero;
  bool _swipeHandled = false;

  @override
  void initState() {
    super.initState();
    _initGame();
  }

  Future<void> _initGame() async {
    final saved = await BreakGameScoreService.load2048State();
    final best = await BreakGameScoreService.get2048Best();
    if (!mounted) return;

    if (saved != null && saved.board.any((v) => v != 0)) {
      setState(() {
        _board = List<int>.from(saved.board);
        _score = saved.score;
        _bestScore = math.max(best, saved.score);
        _hasWon = saved.hasWon;
        _winOverlayDismissed = saved.hasWon;
        _isGameOver = !_canMove(_board);
        _isLoaded = true;
      });
    } else {
      setState(() {
        _bestScore = best;
        _isLoaded = true;
      });
      _startNewGame(saveImmediately: true);
    }
  }

  void _startNewGame({bool saveImmediately = true}) {
    HapticService.game();
    final next = List<int>.filled(_cellCount, 0);
    final first = _spawnRandomTile(next);
    _spawnRandomTile(next);
    setState(() {
      _board = next;
      _previousBoard = null;
      _score = 0;
      _previousScore = 0;
      _hasWon = false;
      _winOverlayDismissed = false;
      _isGameOver = false;
      _mergedIndices.clear();
      _lastSpawnIndex = first;
    });
    if (saveImmediately) {
      _persistState();
    }
  }

  Future<void> _persistState() async {
    await BreakGameScoreService.save2048State(
      board: _board,
      score: _score,
      hasWon: _hasWon,
    );
  }

  int? _spawnRandomTile(List<int> board) {
    final empty = <int>[];
    for (int i = 0; i < board.length; i++) {
      if (board[i] == 0) empty.add(i);
    }
    if (empty.isEmpty) return null;
    final idx = empty[_rng.nextInt(empty.length)];
    board[idx] = _rng.nextDouble() < 0.9 ? 2 : 4;
    return idx;
  }

  bool _canMove(List<int> board) {
    for (int r = 0; r < _gridSize; r++) {
      for (int c = 0; c < _gridSize; c++) {
        final v = board[r * _gridSize + c];
        if (v == 0) return true;
        if (c + 1 < _gridSize && v == board[r * _gridSize + c + 1]) {
          return true;
        }
        if (r + 1 < _gridSize && v == board[(r + 1) * _gridSize + c]) {
          return true;
        }
      }
    }
    return false;
  }

  ({List<int> line, int gained, List<int> mergedOffsets}) _slideLineLeft(
    List<int> input,
  ) {
    final nonZero = input.where((v) => v != 0).toList();
    final result = <int>[];
    final mergedOffsets = <int>[];
    int gained = 0;

    int i = 0;
    while (i < nonZero.length) {
      if (i + 1 < nonZero.length && nonZero[i] == nonZero[i + 1]) {
        final merged = nonZero[i] * 2;
        result.add(merged);
        mergedOffsets.add(result.length - 1);
        gained += merged;
        i += 2;
      } else {
        result.add(nonZero[i]);
        i += 1;
      }
    }
    while (result.length < _gridSize) {
      result.add(0);
    }
    return (line: result, gained: gained, mergedOffsets: mergedOffsets);
  }

  void _move(_SwipeDir dir) {
    if (_isGameOver) return;
    final showWin = _hasWon && !_winOverlayDismissed;
    if (showWin) return;

    final nextBoard = List<int>.from(_board);
    final merged = <int>{};
    int gained = 0;

    for (int lineIdx = 0; lineIdx < _gridSize; lineIdx++) {
      final indices = List<int>.generate(_gridSize, (k) {
        switch (dir) {
          case _SwipeDir.left:
            return lineIdx * _gridSize + k;
          case _SwipeDir.right:
            return lineIdx * _gridSize + (_gridSize - 1 - k);
          case _SwipeDir.up:
            return k * _gridSize + lineIdx;
          case _SwipeDir.down:
            return (_gridSize - 1 - k) * _gridSize + lineIdx;
        }
      });

      final currentValues = indices.map((idx) => _board[idx]).toList();
      final slid = _slideLineLeft(currentValues);
      gained += slid.gained;
      for (int k = 0; k < _gridSize; k++) {
        nextBoard[indices[k]] = slid.line[k];
      }
      for (final offset in slid.mergedOffsets) {
        merged.add(indices[offset]);
      }
    }

    bool changed = false;
    for (int i = 0; i < _cellCount; i++) {
      if (nextBoard[i] != _board[i]) {
        changed = true;
        break;
      }
    }
    if (!changed) return;

    HapticService.game();
    final prevBoard = List<int>.from(_board);
    final prevScore = _score;
    final spawned = _spawnRandomTile(nextBoard);
    final nextScore = _score + gained;
    final nextBest = math.max(_bestScore, nextScore);
    final reached2048 = !_hasWon && nextBoard.any((v) => v >= 2048);
    final gameOver = !_canMove(nextBoard);

    if (reached2048 || gameOver) {
      HapticService.game();
    }

    setState(() {
      _previousBoard = prevBoard;
      _previousScore = prevScore;
      _board = nextBoard;
      _score = nextScore;
      _bestScore = nextBest;
      _lastSpawnIndex = spawned;
      _mergedIndices
        ..clear()
        ..addAll(merged);
      if (reached2048) _hasWon = true;
      _isGameOver = gameOver;
    });

    _persistState();
  }

  void _undo() {
    final prev = _previousBoard;
    if (prev == null) return;
    HapticService.game();
    setState(() {
      _board = prev;
      _score = _previousScore;
      _previousBoard = null;
      _isGameOver = false;
      _mergedIndices.clear();
      _lastSpawnIndex = null;
    });
    _persistState();
  }

  Color _tileBackground(int value, bool isDark) {
    if (value == 0) {
      return isDark
          ? Colors.white.withValues(alpha: 0.06)
          : const Color(0xFFD6D3D1).withValues(alpha: 0.45);
    }
    return switch (value) {
      2 => isDark ? const Color(0xFF334155) : const Color(0xFFFEF3C7),
      4 => isDark ? const Color(0xFF3F4E63) : const Color(0xFFFDE68A),
      8 => const Color(0xFFFDBA74),
      16 => const Color(0xFFFB923C),
      32 => const Color(0xFFF97316),
      64 => const Color(0xFFEF4444),
      128 => const Color(0xFFEAB308),
      256 => const Color(0xFFCA8A04),
      512 => const Color(0xFF10B981),
      1024 => const Color(0xFF059669),
      2048 => const Color(0xFF6366F1),
      _ => const Color(0xFF7C3AED),
    };
  }

  Color _tileTextColor(int value, bool isDark) {
    if (value <= 4) {
      return isDark ? const Color(0xFFF8FAFC) : const Color(0xFF1C1917);
    }
    return Colors.white;
  }

  double _tileFontSize(int value, double tileWidth) {
    if (value >= 1024) return tileWidth * 0.28;
    if (value >= 128) return tileWidth * 0.33;
    return tileWidth * 0.4;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final showWinOverlay = _hasWon && !_winOverlayDismissed;

    return Consumer<FocusController>(
      builder: (context, focus, _) {
        final showBreakOver =
            !_breakBannerDismissed &&
            _lastObservedMode != null &&
            _lastObservedMode != FocusTimerMode.focus &&
            focus.mode == FocusTimerMode.focus;
        _lastObservedMode = focus.mode;

        return Scaffold(
          backgroundColor: palette.canvas,
          appBar: AppBar(
            title: Text(l10n.breakGame2048Title),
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
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
                  child: Column(
                    children: [
                      // Score & Best strip
                      Row(
                        children: [
                          Expanded(
                            child: GameStatPill(
                              label: l10n.breakGameScore,
                              value: _score.toString(),
                              icon: LucideIcons.layoutGrid,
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
                      const SizedBox(height: 12),

                      // Controls row (Undo & New Game)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: _previousBoard != null ? _undo : null,
                            icon: const Icon(LucideIcons.undo2, size: 18),
                            label: Text(l10n.breakGameUndo),
                          ),
                          const SizedBox(width: 8),
                          FilledButton.tonalIcon(
                            onPressed: () => _startNewGame(),
                            icon: const Icon(LucideIcons.rotateCcw, size: 18),
                            label: Text(l10n.breakGameNewGame),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // 4x4 swipeable board
                      Expanded(
                        child: Center(
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: GestureDetector(
                              onPanStart: (_) {
                                _dragDelta = Offset.zero;
                                _swipeHandled = false;
                              },
                              onPanUpdate: (details) {
                                if (_swipeHandled) return;
                                _dragDelta += details.delta;
                                if (_dragDelta.distance >= 26) {
                                  _swipeHandled = true;
                                  if (_dragDelta.dx.abs() >
                                      _dragDelta.dy.abs()) {
                                    _move(
                                      _dragDelta.dx > 0
                                          ? _SwipeDir.right
                                          : _SwipeDir.left,
                                    );
                                  } else {
                                    _move(
                                      _dragDelta.dy > 0
                                          ? _SwipeDir.down
                                          : _SwipeDir.up,
                                    );
                                  }
                                }
                              },
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: shape.cardDecoration(palette),
                                child: !_isLoaded
                                    ? const Center(
                                        child: HihuuLoadingDots(),
                                      )
                                    : Stack(
                                        children: [
                                          LayoutBuilder(
                                            builder: (context, constraints) {
                                              const spacing = 8.0;
                                              final tileWidth =
                                                  (constraints.maxWidth -
                                                      spacing *
                                                          (_gridSize - 1)) /
                                                  _gridSize;
                                              return GridView.builder(
                                                physics:
                                                    const NeverScrollableScrollPhysics(),
                                                itemCount: _cellCount,
                                                gridDelegate:
                                                    const SliverGridDelegateWithFixedCrossAxisCount(
                                                      crossAxisCount: _gridSize,
                                                      mainAxisSpacing: spacing,
                                                      crossAxisSpacing: spacing,
                                                    ),
                                                itemBuilder: (context, index) {
                                                  final value = _board[index];
                                                  final highlight =
                                                      index == _lastSpawnIndex ||
                                                      _mergedIndices.contains(
                                                        index,
                                                      );
                                                  return AnimatedContainer(
                                                    duration: const Duration(
                                                      milliseconds: 140,
                                                    ),
                                                    curve: Curves.easeOutCubic,
                                                    decoration: BoxDecoration(
                                                      color: _tileBackground(
                                                        value,
                                                        isDark,
                                                      ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            12,
                                                          ),
                                                      border: highlight &&
                                                              value != 0
                                                          ? Border.all(
                                                              color: Colors
                                                                  .white
                                                                  .withValues(
                                                                    alpha: 0.45,
                                                                  ),
                                                              width: 1.5,
                                                            )
                                                          : null,
                                                    ),
                                                    alignment: Alignment.center,
                                                    child: value == 0
                                                        ? null
                                                        : Text(
                                                            value.toString(),
                                                            style: TextStyle(
                                                              fontSize:
                                                                  _tileFontSize(
                                                                    value,
                                                                    tileWidth,
                                                                  ),
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w800,
                                                              color:
                                                                  _tileTextColor(
                                                                    value,
                                                                    isDark,
                                                                  ),
                                                              fontFeatures: const [
                                                                FontFeature.tabularFigures(),
                                                              ],
                                                            ),
                                                          ),
                                                  );
                                                },
                                              );
                                            },
                                          ),
                                          if (showWinOverlay)
                                            _BoardStatusOverlay(
                                              title: l10n.breakGame2048WonTitle,
                                              subtitle:
                                                  l10n.breakGameScoreSummary(
                                                    _score,
                                                    _bestScore,
                                                  ),
                                              primaryLabel:
                                                  l10n.breakGameKeepPlaying,
                                              onPrimary: () => setState(
                                                () =>
                                                    _winOverlayDismissed = true,
                                              ),
                                              secondaryLabel:
                                                  l10n.breakGameNewGame,
                                              onSecondary: () =>
                                                  _startNewGame(),
                                            ),
                                          if (_isGameOver && !showWinOverlay)
                                            _BoardStatusOverlay(
                                              title: l10n.breakGameGameOver,
                                              subtitle:
                                                  l10n.breakGameScoreSummary(
                                                    _score,
                                                    _bestScore,
                                                  ),
                                              primaryLabel:
                                                  l10n.breakGamePlayAgain,
                                              onPrimary: () => _startNewGame(),
                                              secondaryLabel:
                                                  _previousBoard != null
                                                  ? l10n.breakGameUndo
                                                  : null,
                                              onSecondary:
                                                  _previousBoard != null
                                                  ? _undo
                                                  : null,
                                            ),
                                        ],
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        l10n.breakGame2048Hint,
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

class _BoardStatusOverlay extends StatelessWidget {
  const _BoardStatusOverlay({
    required this.title,
    required this.subtitle,
    required this.primaryLabel,
    required this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
  });

  final String title;
  final String subtitle;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;

    return Positioned.fill(
      child: Container(
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(shape.cardRadius),
        ),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(20),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: shape.cardDecoration(palette),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: palette.textSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: onPrimary,
                style: FilledButton.styleFrom(
                  backgroundColor: palette.accent,
                  foregroundColor: palette.onAccent,
                ),
                child: Text(primaryLabel),
              ),
              if (secondaryLabel != null && onSecondary != null) ...[
                const SizedBox(height: 6),
                TextButton(
                  onPressed: onSecondary,
                  child: Text(secondaryLabel!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
