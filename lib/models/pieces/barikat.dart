import 'piece_base.dart';

/// 🧱 Barikat Kalesi — Ağır Taş: ortogonal bitişiğindeki dost taşları rakip at sıçramalarından korur.
final Piece barikatPiece = Piece(
  id: 'barikat',
  nameKey: 'piece_barikat',
  team: Team.white,
  moveStyle: MoveStyle.rookStyle,
  emoji: '🧱',
  rarity: Rarity.epic,
  roles: const [CardRole.rook],
  ability: SpecialAbility.barricade,
);
