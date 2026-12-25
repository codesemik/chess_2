import 'piece_base.dart';

/// 🐉 Ejderha Kraliçe — Alev Hattı: yeme sonrası geldiği yöndeki 1 kare arkasını 1 tur ateşe verir.
final Piece ejderhaKralicePiece = Piece(
  id: 'ejderha_kralice',
  nameKey: 'piece_ejderha_kralice',
  team: Team.white,
  moveStyle: MoveStyle.queenStyle,
  emoji: '🐉',
  rarity: Rarity.legendary,
  roles: const [CardRole.queen],
  ability: SpecialAbility.flameLine,
);
