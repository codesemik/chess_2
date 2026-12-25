import 'dart:math';
import 'package:flutter/foundation.dart';
import '../l10n/localization_service.dart';
import 'elo_service.dart';

const List<String> kAvailableAvatars = [
  '🦁', '🐯', '🐺', '🦊', '🐲', '🥷', '🧙', '👑', '💀', '🤖', '🦅', '🐉',
];

/// Oyuncunun profil, ELO puanı, maç istatistikleri ve arkadaşlık kodunu tutar.
class ProfileService extends ChangeNotifier {
  ProfileService._internal() {
    friendCode = _generateFriendCode();
  }
  static final ProfileService instance = ProfileService._internal();

  String? _customName;
  String avatar = kAvailableAvatars.first;
  int elo = EloService.initialElo;
  int wins = 0;
  int losses = 0;
  int draws = 0;
  late String friendCode;

  String get name => _customName ?? loc('profile_default_name');
  String get eloRankTitle => loc(EloService.rankTitleKey(elo));

  static String _generateFriendCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rng = Random();
    final code = List.generate(6, (_) => chars[rng.nextInt(chars.length)]).join();
    return 'C2-$code';
  }

  void setName(String newName) {
    _customName = newName.trim().isEmpty ? null : newName.trim();
    notifyListeners();
  }

  void setAvatar(String emoji) {
    avatar = emoji;
    notifyListeners();
  }

  /// Dereceli bir maç bittiğinde ELO ve maç istatistiklerini günceller.
  /// Dönen değer: uygulanan ELO değişimi (ör. +18 veya -14).
  int applyMatchResult({
    required int opponentElo,
    required bool won,
    required bool isDraw,
  }) {
    final score = isDraw ? 0.5 : (won ? 1.0 : 0.0);
    final delta = EloService.calculateDelta(
      playerElo: elo,
      opponentElo: opponentElo,
      score: score,
    );
    elo = (elo + delta).clamp(EloService.minElo, 9999);
    if (isDraw) {
      draws++;
    } else if (won) {
      wins++;
    } else {
      losses++;
    }
    notifyListeners();
    return delta;
  }

  Map<String, dynamic> toJson() => {
        'name': _customName,
        'displayName': name,
        'avatar': avatar,
        'elo': elo,
        'wins': wins,
        'losses': losses,
        'draws': draws,
        'friendCode': friendCode,
      };

  void restoreFromJson(Map<String, dynamic> json) {
    final n = json['name'];
    _customName = (n is String && n.trim().isNotEmpty) ? n : null;
    avatar = json['avatar'] as String? ?? avatar;
    final e = json['elo'] ?? json['trophies'];
    if (e is num) elo = e.toInt().clamp(EloService.minElo, 9999);
    final w = json['wins'];
    if (w is num) wins = w.toInt();
    final l = json['losses'];
    if (l is num) losses = l.toInt();
    final d = json['draws'];
    if (d is num) draws = d.toInt();
    final fc = json['friendCode'];
    if (fc is String && fc.trim().isNotEmpty) {
      friendCode = fc.trim().toUpperCase();
    }
  }

  @visibleForTesting
  void resetForTest() {
    _customName = null;
    avatar = kAvailableAvatars.first;
    elo = EloService.initialElo;
    wins = 0;
    losses = 0;
    draws = 0;
    friendCode = 'C2-TEST01';
  }
}
