import 'piece_base.dart';

/// ⚔️ Savaşçı Kral — Son Direniş: maçta 1 kez şah altındayken 2 kare içindeki tehdit eden şah-dışı taşı uzaktan yok eder.
final Piece savasciKralPiece = Piece(
  id: 'savasci_kral',
  nameKey: 'piece_savasci_kral',
  team: Team.white,
  moveStyle: MoveStyle.kingStyle,
  emoji: '⚔️',
  rarity: Rarity.epic,
  roles: const [CardRole.king],
  ability: SpecialAbility.lastStand,
);
