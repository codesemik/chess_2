import 'piece_base.dart';

/// 🧙‍♀️ Kara Büyücü — Gölge Takası: maçta 1 kez şah-dışı herhangi bir dost taşla yer değiştirebilir.
final Piece darkEnchantressPiece = Piece(
  id: 'dark_enchantress',
  nameKey: 'piece_dark_enchantress',
  team: Team.white,
  moveStyle: MoveStyle.queenStyle,
  emoji: '🧙‍♀️',
  rarity: Rarity.epic,
  roles: const [CardRole.queen],
  ability: SpecialAbility.shadowSwap,
);
