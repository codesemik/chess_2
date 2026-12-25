import 'piece_base.dart';

/// ♗ Temel Fil — çapraz sınırsız hareket eder.
final Piece bishopBasicPiece = Piece(
  id: 'bishop_basic',
  nameKey: 'piece_bishop_basic',
  team: Team.white,
  moveStyle: MoveStyle.bishopStyle,
  emoji: '♗',
  rarity: Rarity.common,
  roles: const [CardRole.bishop],
  ability: SpecialAbility.none,
);
