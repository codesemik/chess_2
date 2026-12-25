import 'piece_base.dart';

/// ♙ Temel Piyon — ileri gider, çapraz yer, ilk hamlede 2 kare, geçerken alma ve terfi.
final Piece pawnBasicPiece = Piece(
  id: 'pawn_basic',
  nameKey: 'piece_pawn',
  team: Team.white,
  moveStyle: MoveStyle.pawnStyle,
  emoji: '♙',
  rarity: Rarity.common,
  roles: const [CardRole.pawn],
  ability: SpecialAbility.none,
);
