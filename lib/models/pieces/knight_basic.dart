import 'piece_base.dart';

/// ♘ Temel At — klasik L sıçraması.
final Piece knightBasicPiece = Piece(
  id: 'knight_basic',
  nameKey: 'piece_knight_basic',
  team: Team.white,
  moveStyle: MoveStyle.knightStyle,
  emoji: '♘',
  rarity: Rarity.common,
  roles: const [CardRole.knight],
  ability: SpecialAbility.none,
);
