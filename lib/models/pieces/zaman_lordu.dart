import 'piece_base.dart';

/// ⏳ Zaman Lordu — Zaman Adımı: maçta 1 kez At gibi (L) sıçrayabilir.
final Piece zamanLorduPiece = Piece(
  id: 'zaman_lordu',
  nameKey: 'piece_zaman_lordu',
  team: Team.white,
  moveStyle: MoveStyle.queenStyle,
  emoji: '⏳',
  rarity: Rarity.mythic,
  roles: const [CardRole.queen],
  ability: SpecialAbility.timeStep,
);
