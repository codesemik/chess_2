import 'piece_base.dart';

/// 🥷 Gölge Piyonu — Kör Nokta: önündeki taşın üzerinden aşıp 2 kare çapraz ileri yiyebilir.
final Piece golgePiyonuPiece = Piece(
  id: 'golge_piyonu',
  nameKey: 'piece_golge_piyonu',
  team: Team.white,
  moveStyle: MoveStyle.pawnStyle,
  emoji: '🥷',
  rarity: Rarity.legendary,
  roles: const [CardRole.pawn],
  ability: SpecialAbility.blindSpotStrike,
);
