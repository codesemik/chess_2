import 'piece_base.dart';

/// 💀 Ölüçağıran Şah — Ruh Çağırma: piyon kalmadıysa maçta 1 kez boş bitişik kareye iskelet piyon çağırır.
final Piece necromancerSahPiece = Piece(
  id: 'necromancer_sah',
  nameKey: 'piece_necromancer_sah',
  team: Team.white,
  moveStyle: MoveStyle.kingStyle,
  emoji: '💀',
  rarity: Rarity.legendary,
  roles: const [CardRole.king],
  ability: SpecialAbility.soulSummon,
);
