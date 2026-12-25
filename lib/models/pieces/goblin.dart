import 'piece_base.dart';

/// 👺 Goblin — Normal Piyon gibi oynar; maçta 1 kez At gibi (L) sıçrayabilir.
final Piece goblinPiece = Piece(
  id: 'goblin',
  nameKey: 'piece_goblin',
  team: Team.white,
  moveStyle: MoveStyle.pawnStyle,
  emoji: '👺',
  rarity: Rarity.common,
  roles: const [CardRole.pawn],
  ability: SpecialAbility.goblinLeap,
);
