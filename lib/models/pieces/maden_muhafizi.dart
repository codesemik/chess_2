import 'piece_base.dart';

/// ⛏️ Maden Muhafızı — Taş Deri: maçta 1 kez ilk yenilme girişimini engeller.
final Piece madenMuhafiziPiece = Piece(
  id: 'maden_muhafizi',
  nameKey: 'piece_maden_muhafizi',
  team: Team.white,
  moveStyle: MoveStyle.pawnStyle,
  emoji: '⛏️',
  rarity: Rarity.rare,
  roles: const [CardRole.pawn],
  ability: SpecialAbility.stoneSkin,
);
