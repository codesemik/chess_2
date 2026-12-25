import 'piece_base.dart';

/// 🏰 Mancınık Kulesi — Uzak Atış: hareket etmez; düz hatta tam 3 kare uzaktaki düşmanı vurur.
final Piece mancinikPiece = Piece(
  id: 'mancinik',
  nameKey: 'piece_mancinik',
  team: Team.white,
  moveStyle: MoveStyle.rookStyle,
  emoji: '🏰',
  rarity: Rarity.rare,
  roles: const [CardRole.rook],
  ability: SpecialAbility.catapultStrike,
);
