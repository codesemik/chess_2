import 'dart:math';

/// Standart satranç ELO derecelendirme hesaplamaları.
class EloService {
  static const int initialElo = 1000;
  static const int minElo = 100;

  /// Oyuncunun mevcut ELO'suna göre K-faktörü (düşük ELO daha hızlı hareket eder).
  static int kFactorFor(int elo) {
    if (elo < 1400) return 32;
    if (elo < 1800) return 24;
    return 16;
  }

  /// Rakip ELO'suna karşı kazanma olasılığı (0.0 .. 1.0).
  static double expectedScore(int playerElo, int opponentElo) {
    return 1.0 / (1.0 + pow(10.0, (opponentElo - playerElo) / 400.0));
  }

  /// Maç sonucuna göre ELO değişimi (`score`: 1.0 galibiyet, 0.5 beraberlik, 0.0 mağlubiyet).
  static int calculateDelta({
    required int playerElo,
    required int opponentElo,
    required double score,
  }) {
    final expected = expectedScore(playerElo, opponentElo);
    final k = kFactorFor(playerElo);
    return (k * (score - expected)).round();
  }

  /// ELO derecesine göre unvan lokalizasyon anahtarı.
  static String rankTitleKey(int elo) {
    if (elo >= 1800) return 'elo_rank_legend';
    if (elo >= 1500) return 'elo_rank_grandmaster';
    if (elo >= 1300) return 'elo_rank_master';
    if (elo >= 1100) return 'elo_rank_strategist';
    return 'elo_rank_novice';
  }

  /// Maç sonu altın ödülü (galibiyet / beraberlik / mağlubiyet).
  static int goldRewardFor({required bool won, required bool isDraw}) {
    if (won) return 60;
    if (isDraw) return 25;
    return 15;
  }
}
