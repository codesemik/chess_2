import 'dart:math';
import '../models/piece_library.dart';
import 'board_controller.dart';

enum AiDifficulty { easy, medium, hard }

class AiMove {
  final int fromRow;
  final int fromCol;
  final int toRow;
  final int toCol;

  const AiMove(this.fromRow, this.fromCol, this.toRow, this.toCol);
}

/// 8x8 gerçek satranç + özel yetenekler için Alpha-Beta budamalı Minimax AI.
class ChessAi {
  static final Random _rng = Random();

  static AiMove? chooseMove(BoardController board, AiDifficulty difficulty) {
    final team = board.currentTurn;
    final moves = _generateAllMoves(board, team);
    if (moves.isEmpty) return null;

    if (difficulty == AiDifficulty.easy && _rng.nextDouble() < 0.35) {
      return moves[_rng.nextInt(moves.length)];
    }

    final depth = switch (difficulty) {
      AiDifficulty.easy => 1,
      AiDifficulty.medium => 2,
      AiDifficulty.hard => 3,
    };

    AiMove bestMove = moves.first;
    int bestScore = -100000000;
    int alpha = -100000000;
    const int beta = 100000000;

    for (final move in moves) {
      final sim = board.cloneBoard();
      sim.movePiece(move.fromRow, move.fromCol, move.toRow, move.toCol);
      final score = -_negamax(sim, depth - 1, -beta, -alpha);
      // Eşit skorlarda küçük rastgelelik ekleyerek her maçın farklı akmasını sağla
      final jitter = difficulty == AiDifficulty.easy ? _rng.nextInt(40) : _rng.nextInt(6);
      if (score + jitter > bestScore) {
        bestScore = score + jitter;
        bestMove = move;
      }
      if (score > alpha) alpha = score;
    }
    return bestMove;
  }

  static int _negamax(BoardController board, int depth, int alpha, int beta) {
    if (board.isGameOver) {
      if (board.isDraw) return 0;
      return board.winner == board.currentTurn ? 100000 + depth : -100000 - depth;
    }
    if (depth <= 0) {
      return _evaluate(board, board.currentTurn);
    }

    final moves = _generateAllMoves(board, board.currentTurn);
    if (moves.isEmpty) {
      return board.isTeamInCheck(board.currentTurn) ? -100000 - depth : 0;
    }

    int best = -100000000;
    for (final m in moves) {
      final sim = board.cloneBoard();
      sim.movePiece(m.fromRow, m.fromCol, m.toRow, m.toCol);
      final score = -_negamax(sim, depth - 1, -beta, -alpha);
      if (score > best) best = score;
      if (score > alpha) alpha = score;
      if (alpha >= beta) break;
    }
    return best;
  }

  static List<AiMove> _generateAllMoves(BoardController board, Team team) {
    final moves = <AiMove>[];
    for (int r = 0; r < BoardController.rows; r++) {
      for (int c = 0; c < BoardController.cols; c++) {
        final p = board.grid[r][c];
        if (p == null || p.team != team) continue;
        for (final target in board.legalMovesFor(r, c)) {
          moves.add(AiMove(r, c, target.row, target.col));
        }
      }
    }
    // Yeme hamlelerini öne alarak alpha-beta budamasını hızlandır.
    moves.sort((a, b) {
      final capA = board.grid[a.toRow][a.toCol]?.materialValue ?? 0;
      final capB = board.grid[b.toRow][b.toCol]?.materialValue ?? 0;
      return capB.compareTo(capA);
    });
    return moves;
  }

  static int _evaluate(BoardController board, Team perspective) {
    int score = 0;
    for (int r = 0; r < BoardController.rows; r++) {
      for (int c = 0; c < BoardController.cols; c++) {
        final p = board.grid[r][c];
        if (p == null) continue;
        int val = p.materialValue;
        if (p.hasSpecialAbility && !p.isAbilityDepleted) val += 35;

        // Merkez kontrolü bonusu (d4, d5, e4, e5)
        final centerDist = ((r - 3.5).abs() + (c - 3.5).abs());
        val += ((7 - centerDist) * 6).round();

        // Piyon ilerleme bonusu
        if (p.isPawnPiece) {
          final advancement = p.team == Team.white ? (6 - r) : (r - 1);
          val += advancement * 18;
        }

        if (p.team == perspective) {
          score += val;
        } else {
          score -= val;
        }
      }
    }
    return score;
  }
}
