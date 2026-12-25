import 'piece_base.dart';

/// 🏹 Okçu İskelet — Çapraz Atış: yerinde kalarak tam 2 kare çaprazdaki düşmanı uzaktan vurur.
final Piece skeleArcherPiece = Piece(
  id: 'skele_archer',
  nameKey: 'piece_skele_archer',
  team: Team.white,
  moveStyle: MoveStyle.bishopStyle,
  emoji: '🏹',
  rarity: Rarity.rare,
  roles: const [CardRole.bishop],
  ability: SpecialAbility.crossbowSnipe,
);
