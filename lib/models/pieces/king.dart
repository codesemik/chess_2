import 'piece_base.dart';

/// ♔ Temel Şah — her yöne 1 kare hareket ve rok. Mat olursa oyun biter.
final Piece kingBasicPiece = Piece(
  id: 'king_basic',
  nameKey: 'piece_king',
  team: Team.white,
  moveStyle: MoveStyle.kingStyle,
  emoji: '♔',
  rarity: Rarity.common,
  roles: const [CardRole.king],
  ability: SpecialAbility.none,
);
