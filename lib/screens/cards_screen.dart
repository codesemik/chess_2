import 'package:flutter/material.dart';
import '../l10n/localization_service.dart';
import '../models/piece_library.dart';
import '../models/collection_service.dart';
import '../models/formation_service.dart';
import '../theme/app_theme.dart';
import '../utils/rarity_utils.dart';
import '../widgets/piece_emblem.dart';
import '../widgets/board_grid.dart';
import '../widgets/game_ui.dart';
import 'card_test_screen.dart';

/// "Kartlarım" sekmesi: Boyanmış TCG Koleksiyonu + 8x8 Satranç Ordu Editörü.
class CardsScreen extends StatelessWidget {
  const CardsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LocalizationService.instance,
      builder: (context, _) {
        return DefaultTabController(
          length: 2,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 14, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GameTitleText(loc('cards_title'), fontSize: 24),
                          Text(
                            loc('cards_subtitle'),
                            style: const TextStyle(color: AppColors.textSecondary, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                    Game3DButton(
                      label: loc('test_lab_entry'),
                      icon: Icons.science,
                      variant: GameButtonVariant.arcane,
                      height: 38,
                      fontSize: 12,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const CardTestScreen()),
                      ),
                    ),
                  ],
                ),
              ),
              GameSegmentedTabs(
                tabs: [loc('tab_collection'), loc('tab_formation')],
              ),
              const Expanded(
                child: TabBarView(
                  children: [
                    _CollectionView(),
                    _FormationView(),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CollectionView extends StatelessWidget {
  const _CollectionView();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        LocalizationService.instance,
        CollectionService.instance,
      ]),
      builder: (context, _) {
        final owned = CollectionService.instance.ownedPieces;
        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 0.72,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: owned.length,
          itemBuilder: (context, index) {
            final piece = owned[index];
            return GameCollectorCard(
              piece: piece,
              compact: true,
              onTap: () => showPieceInfoDialog(context, piece),
            );
          },
        );
      },
    );
  }
}

class _FormationView extends StatelessWidget {
  const _FormationView();

  static const _files = ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h'];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        LocalizationService.instance,
        FormationService.instance,
        CollectionService.instance,
      ]),
      builder: (context, _) {
        FormationService.instance.sanitize();
        final f = FormationService.instance;

        final backSlots = [
          (label: 'a1', role: CardRole.rook, piece: f.rookLeft, onPick: f.setRookLeft),
          (label: 'b1', role: CardRole.knight, piece: f.knightLeft, onPick: f.setKnightLeft),
          (label: 'c1', role: CardRole.bishop, piece: f.bishopLeft, onPick: f.setBishopLeft),
          (label: 'd1', role: CardRole.queen, piece: f.queen, onPick: f.setQueen),
          (label: 'e1', role: CardRole.king, piece: f.king, onPick: f.setKing),
          (label: 'f1', role: CardRole.bishop, piece: f.bishopRight, onPick: f.setBishopRight),
          (label: 'g1', role: CardRole.knight, piece: f.knightRight, onPick: f.setKnightRight),
          (label: 'h1', role: CardRole.rook, piece: f.rookRight, onPick: f.setRookRight),
        ];

        return ListView(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        loc('formation_title'),
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                      ),
                      Text(
                        loc('formation_subtitle'),
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
                Game3DButton(
                  label: loc('formation_reset_classic'),
                  icon: Icons.restart_alt,
                  variant: GameButtonVariant.slate,
                  height: 36,
                  fontSize: 11.5,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  onPressed: f.resetToClassic,
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Özel kart limiti göstergesi (Denge kuralı: en fazla 3 özel kart)
            GamePanel(
              accentColor: f.specialCardCount >= FormationService.maxSpecialCards
                  ? AppColors.gold
                  : AppColors.emerald,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              child: Row(
                children: [
                  Icon(
                    Icons.auto_awesome,
                    size: 18,
                    color: f.specialCardCount >= FormationService.maxSpecialCards
                        ? AppColors.gold
                        : AppColors.emerald,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${loc('formation_special_cap_title')}: ${f.specialCardCount} / ${FormationService.maxSpecialCards}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          loc('formation_special_cap_hint'),
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              loc('formation_pawns').toUpperCase(),
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 11,
                color: AppColors.goldSoft,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 8),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 8,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                childAspectRatio: 0.90,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemBuilder: (context, i) => _SlotTile(
                label: '${_files[i]}2',
                role: CardRole.pawn,
                selected: PieceLibrary.byId(f.pawnSlotIds[i]),
                onSelected: (id) => f.setPawnSlot(i, id),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              loc('formation_back_rank').toUpperCase(),
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 11,
                color: AppColors.goldSoft,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 8),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: backSlots.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                childAspectRatio: 0.90,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemBuilder: (context, i) {
                final s = backSlots[i];
                return _SlotTile(
                  label: '${s.label} · ${roleLabel(s.role)}',
                  role: s.role,
                  selected: s.piece,
                  onSelected: s.onPick,
                );
              },
            ),
            const SizedBox(height: 16),
            GamePanel(
              accentColor: AppColors.gold,
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Icon(Icons.balance, size: 18, color: AppColors.gold),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      loc('formation_locked_hint'),
                      style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SlotTile extends StatelessWidget {
  final String label;
  final CardRole role;
  final Piece selected;
  final bool Function(String id) onSelected;

  const _SlotTile({
    required this.label,
    required this.role,
    required this.selected,
    required this.onSelected,
  });

  void _openPicker(BuildContext context) {
    final options = CollectionService.instance.ownedByRole(role);
    final formation = FormationService.instance;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: GameTitleText(label, fontSize: 18)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.gold.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.gold.withValues(alpha: 0.6)),
                    ),
                    child: Text(
                      '${formation.specialCardCount}/${FormationService.maxSpecialCards} ${loc('tag_special_short')}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppColors.goldSoft,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 360),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: options.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (ctx, i) {
                    final piece = options[i];
                    final isSel = piece.id == selected.id;
                    final allowed = formation.canAssign(selected.id, piece.id);
                    final color = rarityColor(piece.rarity);
                    return Opacity(
                      opacity: allowed ? 1.0 : 0.45,
                      child: GestureDetector(
                        onTap: () {
                          if (!allowed) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(loc('formation_special_cap_reached'))),
                            );
                            return;
                          }
                          onSelected(piece.id);
                          Navigator.of(context).pop();
                        },
                        child: GamePanel(
                          accentColor: isSel
                              ? AppColors.emerald
                              : (piece.hasSpecialAbility ? color : null),
                          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 10),
                          child: Row(
                            children: [
                              PieceEmblem(piece: piece, size: 38, showStatusBadges: true),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          piece.name,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        if (piece.hasSpecialAbility) ...[
                                          const SizedBox(width: 6),
                                          Text(
                                            loc('tag_special_short'),
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              color: color,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      piece.hasSpecialAbility
                                          ? piece.abilityDescription
                                          : piece.moveDescription,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (isSel)
                                const Icon(Icons.check_circle, color: AppColors.emerald, size: 20)
                              else if (!allowed)
                                const Icon(Icons.lock_outline, color: AppColors.textMuted, size: 18),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = rarityColor(selected.rarity);
    return GestureDetector(
      onTap: () => _openPicker(context),
      child: GamePanel(
        accentColor: selected.hasSpecialAbility ? color : null,
        padding: const EdgeInsets.all(6),
        borderRadius: 13,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 9.5, color: AppColors.textMuted, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            PieceEmblem(piece: selected, size: 36, showStatusBadges: true),
            const SizedBox(height: 4),
            Text(
              selected.name,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}
