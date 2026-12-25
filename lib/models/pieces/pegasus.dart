import 'piece_base.dart';

/// 🦄 Pegasus — Rüzgar Süzülüşü: iniş karesi komşusu dost piyonlara 1 turluk koruma kalkanı verir.
final Piece pegasusPiece = Piece(
  id: 'pegasus',
  nameKey: 'piece_pegasus',
  team: Team.white,
  moveStyle: MoveStyle.knightStyle,
  emoji: '🦄',
  rarity: Rarity.rare,
  roles: const [CardRole.knight],
  ability: SpecialAbility.windGlideShield,
);
