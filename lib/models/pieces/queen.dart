import 'piece_base.dart';

/// ♕ Temel Vezir — düz ve çapraz sınırsız hareket.
final Piece queenBasicPiece = Piece(
  id: 'queen_basic',
  nameKey: 'piece_queen',
  team: Team.white,
  moveStyle: MoveStyle.queenStyle,
  emoji: '♕',
  rarity: Rarity.common,
  roles: const [CardRole.queen],
  ability: SpecialAbility.none,
);
