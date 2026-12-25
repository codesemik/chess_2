import '../controllers/board_controller.dart';
import 'piece_library.dart';

/// 8x8 Kart Test Odası senaryo tanımı.
class PieceTestScenario {
  final List<ScenarioPlacement> placements;
  final Map<Team, int>? presetDeadPawns;
  const PieceTestScenario(this.placements, {this.presetDeadPawns});
}

final Map<String, PieceTestScenario> _curatedScenarios = {
  // --- Piyon varyasyonları ---
  PieceLibrary.goblin.id: PieceTestScenario([
    ScenarioPlacement(PieceLibrary.goblin, Team.white, 5, 3),
    ScenarioPlacement(PieceLibrary.pawn, Team.black, 3, 4),
    ScenarioPlacement(PieceLibrary.king, Team.white, 7, 4),
    ScenarioPlacement(PieceLibrary.king, Team.black, 0, 4),
  ]),
  PieceLibrary.sipahi.id: PieceTestScenario([
    ScenarioPlacement(PieceLibrary.sipahi, Team.white, 6, 3),
    ScenarioPlacement(PieceLibrary.king, Team.white, 7, 4),
    ScenarioPlacement(PieceLibrary.king, Team.black, 0, 4),
  ]),
  PieceLibrary.madenMuhafizi.id: PieceTestScenario([
    ScenarioPlacement(PieceLibrary.madenMuhafizi, Team.white, 4, 3),
    ScenarioPlacement(PieceLibrary.rookBasic, Team.black, 4, 6),
    ScenarioPlacement(PieceLibrary.king, Team.white, 7, 4),
    ScenarioPlacement(PieceLibrary.king, Team.black, 0, 4),
  ]),
  PieceLibrary.golgePiyonu.id: PieceTestScenario([
    ScenarioPlacement(PieceLibrary.golgePiyonu, Team.white, 5, 3),
    ScenarioPlacement(PieceLibrary.pawn, Team.white, 4, 4),
    ScenarioPlacement(PieceLibrary.pawn, Team.black, 3, 5),
    ScenarioPlacement(PieceLibrary.king, Team.white, 7, 4),
    ScenarioPlacement(PieceLibrary.king, Team.black, 0, 4),
  ]),

  // --- At varyasyonları ---
  PieceLibrary.pegasus.id: PieceTestScenario([
    ScenarioPlacement(PieceLibrary.pegasus, Team.white, 5, 3),
    ScenarioPlacement(PieceLibrary.pawn, Team.black, 3, 4),
    ScenarioPlacement(PieceLibrary.pawn, Team.white, 3, 5),
    ScenarioPlacement(PieceLibrary.rookBasic, Team.black, 1, 5),
  ]),
  PieceLibrary.kabus.id: PieceTestScenario([
    ScenarioPlacement(PieceLibrary.kabus, Team.white, 5, 3),
    ScenarioPlacement(PieceLibrary.pawn, Team.black, 3, 4),
    ScenarioPlacement(PieceLibrary.bishopBasic, Team.black, 3, 5),
  ]),

  // --- Fil varyasyonları ---
  PieceLibrary.skeleArcher.id: PieceTestScenario([
    ScenarioPlacement(PieceLibrary.skeleArcher, Team.white, 4, 3),
    ScenarioPlacement(PieceLibrary.pawn, Team.white, 3, 4),
    ScenarioPlacement(PieceLibrary.pawn, Team.black, 2, 5),
    ScenarioPlacement(PieceLibrary.pawn, Team.black, 2, 1),
  ]),
  PieceLibrary.buyucu.id: PieceTestScenario([
    ScenarioPlacement(PieceLibrary.buyucu, Team.white, 4, 3),
  ]),
  PieceLibrary.saman.id: PieceTestScenario(
    [
      ScenarioPlacement(PieceLibrary.saman, Team.white, 4, 3),
      ScenarioPlacement(PieceLibrary.pawn, Team.black, 2, 3),
    ],
    presetDeadPawns: {Team.white: 1},
  ),

  // --- Kale varyasyonları ---
  PieceLibrary.golem.id: PieceTestScenario([
    ScenarioPlacement(PieceLibrary.golem, Team.white, 5, 3),
    ScenarioPlacement(PieceLibrary.pawn, Team.black, 3, 3),
  ]),
  PieceLibrary.mancinik.id: PieceTestScenario([
    ScenarioPlacement(PieceLibrary.mancinik, Team.white, 4, 3),
    ScenarioPlacement(PieceLibrary.pawn, Team.white, 2, 3),
    ScenarioPlacement(PieceLibrary.pawn, Team.black, 1, 3),
    ScenarioPlacement(PieceLibrary.pawn, Team.black, 4, 6),
    ScenarioPlacement(PieceLibrary.pawn, Team.black, 4, 0),
  ]),
  PieceLibrary.barikat.id: PieceTestScenario([
    ScenarioPlacement(PieceLibrary.barikat, Team.white, 4, 3),
    ScenarioPlacement(PieceLibrary.pawn, Team.white, 4, 4),
    ScenarioPlacement(PieceLibrary.knightBasic, Team.black, 2, 3),
  ]),

  // --- Vezir varyasyonları ---
  PieceLibrary.darkEnchantress.id: PieceTestScenario([
    ScenarioPlacement(PieceLibrary.darkEnchantress, Team.white, 6, 3),
    ScenarioPlacement(PieceLibrary.rookBasic, Team.white, 4, 5),
    ScenarioPlacement(PieceLibrary.pawn, Team.black, 2, 5),
  ]),
  PieceLibrary.ejderhaKralice.id: PieceTestScenario([
    ScenarioPlacement(PieceLibrary.ejderhaKralice, Team.white, 5, 3),
    ScenarioPlacement(PieceLibrary.pawn, Team.black, 2, 3),
  ]),
  PieceLibrary.zamanLordu.id: PieceTestScenario([
    ScenarioPlacement(PieceLibrary.zamanLordu, Team.white, 5, 3),
    ScenarioPlacement(PieceLibrary.pawn, Team.black, 3, 4),
  ]),

  // --- Şah varyasyonları ---
  PieceLibrary.armoredKing.id: PieceTestScenario([
    ScenarioPlacement(PieceLibrary.armoredKing, Team.white, 5, 4),
    ScenarioPlacement(PieceLibrary.rookBasic, Team.black, 1, 4),
  ]),
  PieceLibrary.savasciKral.id: PieceTestScenario([
    ScenarioPlacement(PieceLibrary.savasciKral, Team.white, 5, 4),
    ScenarioPlacement(PieceLibrary.rookBasic, Team.black, 4, 4),
    ScenarioPlacement(PieceLibrary.rookBasic, Team.black, 4, 0),
  ]),
  PieceLibrary.necromancerSah.id: PieceTestScenario([
    ScenarioPlacement(PieceLibrary.necromancerSah, Team.white, 5, 4),
  ]),
};

PieceTestScenario _genericScenarioFor(Piece piece) {
  return PieceTestScenario([
    ScenarioPlacement(piece, Team.white, 4, 3),
    ScenarioPlacement(PieceLibrary.pawn, Team.black, 4, 6),
    ScenarioPlacement(PieceLibrary.pawn, Team.black, 1, 3),
    ScenarioPlacement(PieceLibrary.pawn, Team.black, 2, 5),
  ]);
}

PieceTestScenario scenarioFor(Piece piece) =>
    _curatedScenarios[piece.id] ?? _genericScenarioFor(piece);
