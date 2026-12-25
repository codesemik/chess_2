import 'piece_base.dart';

/// 🗿 Kaya Golem — Sarsıntı İtişi: hamle sonrasında hareket yönündeki bitişik rakip şah-dışı taşı 1 kare geri iter.
final Piece golemPiece = Piece(
  id: 'golem',
  nameKey: 'piece_golem',
  team: Team.white,
  moveStyle: MoveStyle.rookStyle,
  emoji: '🗿',
  rarity: Rarity.epic,
  roles: const [CardRole.rook],
  ability: SpecialAbility.quakePush,
);
