import 'piece_base.dart';

/// 🛡️ Zırhlı Şah — Kraliyet Siperi: maçta 1 kez şah altındayken 2 kare düz/çapraz güvenli boş kareye sıçrar.
final Piece armoredKingPiece = Piece(
  id: 'armored_king',
  nameKey: 'piece_armored_king',
  team: Team.white,
  moveStyle: MoveStyle.kingStyle,
  emoji: '🛡️',
  rarity: Rarity.rare,
  roles: const [CardRole.king],
  ability: SpecialAbility.royalGuard,
);
