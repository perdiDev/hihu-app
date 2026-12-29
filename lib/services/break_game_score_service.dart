import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Persisted snapshot of an in-progress 2048 game so users can resume later.
class Game2048State {
  const Game2048State({
    required this.board,
    required this.score,
    required this.bestScore,
    required this.hasWon,
  });

  final List<int> board; // Length 16 (row-major 4x4)
  final int score;
  final int bestScore;
  final bool hasWon;
}

/// Persists best scores and resumable state locally for Pomodoro break games.
class BreakGameScoreService {
  BreakGameScoreService._();

  static const String _dinoJumpBestKey = 'break_game_dino_jump_best_v1';
  static const String _whackMeteorBestKey = 'break_game_whack_meteor_best_v1';
  static const String _game2048BestKey = 'break_game_2048_best_v1';
  static const String _game2048StateKey = 'break_game_2048_state_v1';

  static Future<int> getDinoJumpBest() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_dinoJumpBestKey) ?? 0;
  }

  static Future<int> saveDinoJumpScore(int score) async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getInt(_dinoJumpBestKey) ?? 0;
    if (score > current) {
      await prefs.setInt(_dinoJumpBestKey, score);
      return score;
    }
    return current;
  }

  static Future<int> getWhackMeteorBest() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_whackMeteorBestKey) ?? 0;
  }

  static Future<int> saveWhackMeteorScore(int score) async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getInt(_whackMeteorBestKey) ?? 0;
    if (score > current) {
      await prefs.setInt(_whackMeteorBestKey, score);
      return score;
    }
    return current;
  }

  static Future<int> get2048Best() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_game2048BestKey) ?? 0;
  }

  static Future<int> save2048Best(int score) async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getInt(_game2048BestKey) ?? 0;
    if (score > current) {
      await prefs.setInt(_game2048BestKey, score);
      return score;
    }
    return current;
  }

  static Future<Game2048State?> load2048State() async {
    final prefs = await SharedPreferences.getInstance();
    final best = prefs.getInt(_game2048BestKey) ?? 0;
    final raw = prefs.getString(_game2048StateKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final rawBoard = map['board'];
      if (rawBoard is! List || rawBoard.length != 16) return null;
      final board = rawBoard.map((e) => (e as num).toInt()).toList();
      final score = (map['score'] as num?)?.toInt() ?? 0;
      final hasWon = map['hasWon'] as bool? ?? false;
      return Game2048State(
        board: board,
        score: score,
        bestScore: best,
        hasWon: hasWon,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> save2048State({
    required List<int> board,
    required int score,
    required bool hasWon,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _game2048StateKey,
      jsonEncode({
        'board': board,
        'score': score,
        'hasWon': hasWon,
      }),
    );
    final currentBest = prefs.getInt(_game2048BestKey) ?? 0;
    if (score > currentBest) {
      await prefs.setInt(_game2048BestKey, score);
    }
  }
}
