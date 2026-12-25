import 'piece_base.dart';

/// 🪶 Şaman — Ruh Yolu: en az 1 dost piyon yenildiyse çapraz hattında 90° yön kırabilir.
final Piece samanPiece = Piece(
  id: 'saman',
  nameKey: 'piece_saman',
  team: Team.white,
  moveStyle: MoveStyle.bishopStyle,
  emoji: '🪶',
  rarity: Rarity.epic,
  roles: const [CardRole.bishop],
  ability: SpecialAbility.spiritPath,
);
