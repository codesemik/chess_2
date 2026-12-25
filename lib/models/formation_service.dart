import 'package:flutter/foundation.dart';
import 'piece_library.dart';
import 'collection_service.dart';

/// 8x8 gerçek satranç tahtasındaki 16 taşlık oyuncu dizilişini yönetir:
///   Arka sıra: [Kale-a] [At-b] [Fil-c] [Vezir-d] [Şah-e] [Fil-f] [At-g] [Kale-h]
///   Ön sıra:   [Piyon a .. h] (8 slot)
///
/// Denge kuralı: Bir orduda en fazla [maxSpecialCards] (3) özel kart bulunabilir.
class FormationService extends ChangeNotifier {
  FormationService._internal();
  static final FormationService instance = FormationService._internal();

  static const int maxSpecialCards = 3;

  String rookLeftId = PieceLibrary.rookBasic.id;
  String knightLeftId = PieceLibrary.knightBasic.id;
  String bishopLeftId = PieceLibrary.bishopBasic.id;
  String queenId = PieceLibrary.queen.id;
  String kingId = PieceLibrary.king.id;
  String bishopRightId = PieceLibrary.bishopBasic.id;
  String knightRightId = PieceLibrary.knightBasic.id;
  String rookRightId = PieceLibrary.rookBasic.id;

  List<String> pawnSlotIds = List.filled(8, PieceLibrary.pawn.id);

  Piece get rookLeft => PieceLibrary.byId(rookLeftId);
  Piece get knightLeft => PieceLibrary.byId(knightLeftId);
  Piece get bishopLeft => PieceLibrary.byId(bishopLeftId);
  Piece get queen => PieceLibrary.byId(queenId);
  Piece get king => PieceLibrary.byId(kingId);
  Piece get bishopRight => PieceLibrary.byId(bishopRightId);
  Piece get knightRight => PieceLibrary.byId(knightRightId);
  Piece get rookRight => PieceLibrary.byId(rookRightId);
  List<Piece> get pawns => pawnSlotIds.map(PieceLibrary.byId).toList();

  /// Arka sıranın a..h sırasındaki 8 taşı.
  List<Piece> get backRank => [
        rookLeft,
        knightLeft,
        bishopLeft,
        queen,
        king,
        bishopRight,
        knightRight,
        rookRight,
      ];

  /// 16 taşın tamamında şu an kaç özel yetenekli kart var?
  int get specialCardCount {
    int count = 0;
    for (final p in backRank) {
      if (p.hasSpecialAbility) count++;
    }
    for (final p in pawns) {
      if (p.hasSpecialAbility) count++;
    }
    return count;
  }

  /// [currentSlotId] yerine [newId] koymak özel kart limitini aşar mı?
  bool canAssign(String currentSlotId, String newId) {
    final currentIsSpecial = PieceLibrary.byId(currentSlotId).hasSpecialAbility;
    final newIsSpecial = PieceLibrary.byId(newId).hasSpecialAbility;
    if (!newIsSpecial || currentIsSpecial) return true;
    return specialCardCount < maxSpecialCards;
  }

  bool setRookLeft(String id) {
    if (!canAssign(rookLeftId, id)) return false;
    rookLeftId = id;
    notifyListeners();
    return true;
  }

  bool setKnightLeft(String id) {
    if (!canAssign(knightLeftId, id)) return false;
    knightLeftId = id;
    notifyListeners();
    return true;
  }

  bool setBishopLeft(String id) {
    if (!canAssign(bishopLeftId, id)) return false;
    bishopLeftId = id;
    notifyListeners();
    return true;
  }

  bool setQueen(String id) {
    if (!canAssign(queenId, id)) return false;
    queenId = id;
    notifyListeners();
    return true;
  }

  bool setKing(String id) {
    if (!canAssign(kingId, id)) return false;
    kingId = id;
    notifyListeners();
    return true;
  }

  bool setBishopRight(String id) {
    if (!canAssign(bishopRightId, id)) return false;
    bishopRightId = id;
    notifyListeners();
    return true;
  }

  bool setKnightRight(String id) {
    if (!canAssign(knightRightId, id)) return false;
    knightRightId = id;
    notifyListeners();
    return true;
  }

  bool setRookRight(String id) {
    if (!canAssign(rookRightId, id)) return false;
    rookRightId = id;
    notifyListeners();
    return true;
  }

  bool setPawnSlot(int index, String id) {
    if (index < 0 || index >= 8) return false;
    if (!canAssign(pawnSlotIds[index], id)) return false;
    final updated = List<String>.from(pawnSlotIds);
    updated[index] = id;
    pawnSlotIds = updated;
    notifyListeners();
    return true;
  }

  void setAllPawns(String id) {
    if (PieceLibrary.byId(id).hasSpecialAbility) return;
    pawnSlotIds = List.filled(8, id);
    notifyListeners();
  }

  void resetToClassic() {
    rookLeftId = PieceLibrary.rookBasic.id;
    knightLeftId = PieceLibrary.knightBasic.id;
    bishopLeftId = PieceLibrary.bishopBasic.id;
    queenId = PieceLibrary.queen.id;
    kingId = PieceLibrary.king.id;
    bishopRightId = PieceLibrary.bishopBasic.id;
    knightRightId = PieceLibrary.knightBasic.id;
    rookRightId = PieceLibrary.rookBasic.id;
    pawnSlotIds = List.filled(8, PieceLibrary.pawn.id);
    notifyListeners();
  }

  void sanitize() {
    final c = CollectionService.instance;
    if (!c.isOwnedId(rookLeftId)) rookLeftId = PieceLibrary.rookBasic.id;
    if (!c.isOwnedId(knightLeftId)) knightLeftId = PieceLibrary.knightBasic.id;
    if (!c.isOwnedId(bishopLeftId)) bishopLeftId = PieceLibrary.bishopBasic.id;
    if (!c.isOwnedId(queenId)) queenId = PieceLibrary.queen.id;
    if (!c.isOwnedId(kingId)) kingId = PieceLibrary.king.id;
    if (!c.isOwnedId(bishopRightId)) bishopRightId = PieceLibrary.bishopBasic.id;
    if (!c.isOwnedId(knightRightId)) knightRightId = PieceLibrary.knightBasic.id;
    if (!c.isOwnedId(rookRightId)) rookRightId = PieceLibrary.rookBasic.id;
    final updated = List<String>.from(pawnSlotIds);
    for (int i = 0; i < 8; i++) {
      if (!c.isOwnedId(updated[i])) updated[i] = PieceLibrary.pawn.id;
    }
    pawnSlotIds = updated;

    // Eski kayıtlardan 3'ten fazla özel kart gelirse fazlaları klasiğe döndür.
    int seen = 0;
    bool keepOrReset(String id) {
      if (!PieceLibrary.byId(id).hasSpecialAbility) return true;
      seen++;
      return seen <= maxSpecialCards;
    }

    if (!keepOrReset(queenId)) queenId = PieceLibrary.queen.id;
    if (!keepOrReset(kingId)) kingId = PieceLibrary.king.id;
    if (!keepOrReset(rookLeftId)) rookLeftId = PieceLibrary.rookBasic.id;
    if (!keepOrReset(knightLeftId)) knightLeftId = PieceLibrary.knightBasic.id;
    if (!keepOrReset(bishopLeftId)) bishopLeftId = PieceLibrary.bishopBasic.id;
    if (!keepOrReset(bishopRightId)) bishopRightId = PieceLibrary.bishopBasic.id;
    if (!keepOrReset(knightRightId)) knightRightId = PieceLibrary.knightBasic.id;
    if (!keepOrReset(rookRightId)) rookRightId = PieceLibrary.rookBasic.id;
    for (int i = 0; i < 8; i++) {
      if (!keepOrReset(pawnSlotIds[i])) pawnSlotIds[i] = PieceLibrary.pawn.id;
    }
  }

  Map<String, dynamic> toJson() => {
        'rookLeftId': rookLeftId,
        'knightLeftId': knightLeftId,
        'bishopLeftId': bishopLeftId,
        'queenId': queenId,
        'kingId': kingId,
        'bishopRightId': bishopRightId,
        'knightRightId': knightRightId,
        'rookRightId': rookRightId,
        'pawnSlotIds': List<String>.from(pawnSlotIds),
      };

  void restoreFromJson(Map<String, dynamic> json) {
    rookLeftId = json['rookLeftId'] as String? ?? rookLeftId;
    knightLeftId = json['knightLeftId'] as String? ?? knightLeftId;
    bishopLeftId = json['bishopLeftId'] as String? ?? bishopLeftId;
    queenId = json['queenId'] as String? ?? queenId;
    kingId = json['kingId'] as String? ?? kingId;
    bishopRightId = json['bishopRightId'] as String? ?? bishopRightId;
    knightRightId = json['knightRightId'] as String? ?? knightRightId;
    rookRightId = json['rookRightId'] as String? ?? rookRightId;
    final pawns = json['pawnSlotIds'];
    if (pawns is List && pawns.length == 8) {
      pawnSlotIds = pawns.map((e) => e.toString()).toList();
    }
  }

  @visibleForTesting
  void resetForTest() {
    rookLeftId = PieceLibrary.rookBasic.id;
    knightLeftId = PieceLibrary.knightBasic.id;
    bishopLeftId = PieceLibrary.bishopBasic.id;
    queenId = PieceLibrary.queen.id;
    kingId = PieceLibrary.king.id;
    bishopRightId = PieceLibrary.bishopBasic.id;
    knightRightId = PieceLibrary.knightBasic.id;
    rookRightId = PieceLibrary.rookBasic.id;
    pawnSlotIds = List.filled(8, PieceLibrary.pawn.id);
  }
}
