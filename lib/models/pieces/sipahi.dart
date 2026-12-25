import 'piece_base.dart';

/// 🐎 Sipahi — Süvari Hücumu: ilk hamlesinde 3 kare ileri atlayabilir.
final Piece sipahiPiece = Piece(
  id: 'sipahi',
  nameKey: 'piece_sipahi',
  team: Team.white,
  moveStyle: MoveStyle.pawnStyle,
  emoji: '🐎',
  rarity: Rarity.common,
  roles: const [CardRole.pawn],
  ability: SpecialAbility.cavalryRush,
);
