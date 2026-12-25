import 'piece_base.dart';

/// 👹 Kabus — Korku Halesi: iniş karesi komşusu rakip piyon/kale/fil taşlarını 1 tur kilitler.
final Piece kabusPiece = Piece(
  id: 'kabus',
  nameKey: 'piece_kabus',
  team: Team.white,
  moveStyle: MoveStyle.knightStyle,
  emoji: '👹',
  rarity: Rarity.legendary,
  roles: const [CardRole.knight],
  ability: SpecialAbility.fearAura,
);
