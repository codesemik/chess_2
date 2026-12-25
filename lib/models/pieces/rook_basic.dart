import 'piece_base.dart';

/// ♖ Temel Kale — düz sınırsız hareket ve rok.
final Piece rookBasicPiece = Piece(
  id: 'rook_basic',
  nameKey: 'piece_rook_basic',
  team: Team.white,
  moveStyle: MoveStyle.rookStyle,
  emoji: '♖',
  rarity: Rarity.common,
  roles: const [CardRole.rook],
  ability: SpecialAbility.none,
);
