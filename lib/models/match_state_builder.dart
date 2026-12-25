import 'piece_library.dart';
import '../controllers/board_controller.dart';

/// Bir oyuncunun Firestore'daki ham 8x8 diziliş verisinden, yerel servislere
/// dokunmadan 16 taşlık başlangıç ordusunu kurar.
class FormationSnapshot {
  final List<Piece> backRank; // 8 taş: a..h
  final List<Piece> pawns;    // 8 piyon: a..h

  FormationSnapshot({
    required this.backRank,
    required this.pawns,
  });

  factory FormationSnapshot.classic() => FormationSnapshot(
        backRank: [
          PieceLibrary.rookBasic,
          PieceLibrary.knightBasic,
          PieceLibrary.bishopBasic,
          PieceLibrary.queen,
          PieceLibrary.king,
          PieceLibrary.bishopBasic,
          PieceLibrary.knightBasic,
          PieceLibrary.rookBasic,
        ],
        pawns: List.filled(8, PieceLibrary.pawn),
      );

  factory FormationSnapshot.fromRaw(Map<String, dynamic>? json) {
    if (json == null) return FormationSnapshot.classic();

    Piece resolve(String? id, Piece fallback) =>
        (id == null) ? fallback : PieceLibrary.byId(id);

    final rawPawnIds = json['pawnSlotIds'];
    final pawnIds = (rawPawnIds is List && rawPawnIds.length == 8)
        ? rawPawnIds.map((e) => e.toString()).toList()
        : null;

    final pawns = List<Piece>.generate(8, (i) {
      final id = pawnIds != null ? pawnIds[i] : null;
      return resolve(id, PieceLibrary.pawn);
    });

    final backRank = [
      resolve(json['rookLeftId'] as String?, PieceLibrary.rookBasic),
      resolve(json['knightLeftId'] as String?, PieceLibrary.knightBasic),
      resolve(json['bishopLeftId'] as String?, PieceLibrary.bishopBasic),
      resolve(json['queenId'] as String?, PieceLibrary.queen),
      resolve(json['kingId'] as String?, PieceLibrary.king),
      resolve(json['bishopRightId'] as String?, PieceLibrary.bishopBasic),
      resolve(json['knightRightId'] as String?, PieceLibrary.knightBasic),
      resolve(json['rookRightId'] as String?, PieceLibrary.rookBasic),
    ];

    return FormationSnapshot(backRank: backRank, pawns: pawns);
  }
}

Map<String, dynamic> buildInitialMatchStateJson({
  required Map<String, dynamic>? whiteFormationJson,
  required Map<String, dynamic>? blackFormationJson,
}) {
  final white = FormationSnapshot.fromRaw(whiteFormationJson);
  final black = FormationSnapshot.fromRaw(blackFormationJson);

  final controller = BoardController();
  controller.initBoard(
    whiteBackRank: white.backRank,
    whitePawns: white.pawns,
    blackBackRank: black.backRank,
    blackPawns: black.pawns,
  );
  return controller.toMatchStateJson();
}
