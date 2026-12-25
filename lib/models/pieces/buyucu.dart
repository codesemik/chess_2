import 'piece_base.dart';

/// 🔮 Büyücü — Ayna Yansıması: maçta 1 kez dik/yatay 1 kare boş kareye kayarak kare rengi değiştirir.
final Piece buyucuPiece = Piece(
  id: 'buyucu',
  nameKey: 'piece_buyucu',
  team: Team.white,
  moveStyle: MoveStyle.bishopStyle,
  emoji: '🔮',
  rarity: Rarity.rare,
  roles: const [CardRole.bishop],
  ability: SpecialAbility.mirrorReflection,
);
