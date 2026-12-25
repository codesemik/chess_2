import 'package:flutter/material.dart';
import '../l10n/localization_service.dart';
import '../models/piece_library.dart';
import '../models/collection_service.dart';
import '../models/cosmetic_service.dart';
import '../theme/app_theme.dart';
import '../widgets/board_grid.dart';
import '../widgets/game_ui.dart';

/// Mobil oyun kalitesinde TCG Mağaza + Arena Kozmetik ekranı.
class StoreScreen extends StatelessWidget {
  const StoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        LocalizationService.instance,
        CollectionService.instance,
        CosmeticService.instance,
      ]),
      builder: (context, _) {
        final collection = CollectionService.instance;
        return DefaultTabController(
          length: 2,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 14, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GameTitleText(loc('store_title'), fontSize: 24),
                          Text(
                            loc('store_subtitle'),
                            style: const TextStyle(color: AppColors.textSecondary, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                    GameHudPill(
                      icon: Icons.monetization_on,
                      accent: AppColors.gold,
                      value: '${collection.gold}',
                    ),
                  ],
                ),
              ),
              GameSegmentedTabs(
                tabs: [loc('store_tab_cards'), loc('store_tab_cosmetics')],
              ),
              const Expanded(
                child: TabBarView(
                  children: [
                    _CardsStoreTab(),
                    _CosmeticsStoreTab(),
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

class _CardsStoreTab extends StatelessWidget {
  const _CardsStoreTab();

  @override
  Widget build(BuildContext context) {
    final collection = CollectionService.instance;
    final sections = <MapEntry<String, List<Piece>>>[
      MapEntry(loc('tier_pawn'), PieceLibrary.pawnTierStoreItems),
      MapEntry(loc('tier_knight'), PieceLibrary.knightTierStoreItems),
      MapEntry(loc('tier_bishop'), PieceLibrary.bishopTierStoreItems),
      MapEntry(loc('tier_rook'), PieceLibrary.rookTierStoreItems),
      MapEntry(loc('tier_queen'), PieceLibrary.queenTierStoreItems),
      MapEntry(loc('tier_king'), PieceLibrary.kingTierStoreItems),
    ];

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
      itemCount: sections.length,
      itemBuilder: (context, sectionIndex) {
        final section = sections[sectionIndex];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 14, 4, 10),
              child: Row(
                children: [
                  Container(
                    width: 4,
                    height: 14,
                    decoration: BoxDecoration(
                      color: AppColors.gold,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    section.key.toUpperCase(),
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                      color: AppColors.goldSoft,
                      letterSpacing: 1.1,
                    ),
                  ),
                ],
              ),
            ),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: section.value.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.66,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              itemBuilder: (context, i) {
                final piece = section.value[i];
                final owned = collection.isOwned(piece);
                final price = priceForRarity(piece.rarity);

                return GameCollectorCard(
                  piece: piece,
                  onTap: () => showPieceInfoDialog(context, piece),
                  footer: owned
                      ? Container(
                          height: 32,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.emerald.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.emerald.withValues(alpha: 0.6)),
                          ),
                          child: Text(
                            loc('owned').toUpperCase(),
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: AppColors.emerald,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.6,
                            ),
                          ),
                        )
                      : Game3DButton(
                          label: '$price',
                          icon: Icons.monetization_on,
                          variant: GameButtonVariant.gold,
                          height: 34,
                          fontSize: 12.5,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          expand: true,
                          onPressed: () {
                            final ok = collection.buy(piece);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(ok
                                    ? '${piece.name} ${loc('purchased')}'
                                    : loc('not_enough_gold')),
                                duration: const Duration(seconds: 1),
                              ),
                            );
                          },
                        ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}

class _CosmeticsStoreTab extends StatelessWidget {
  const _CosmeticsStoreTab();

  @override
  Widget build(BuildContext context) {
    final cosmetics = CosmeticService.instance;
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
      children: [
        Text(
          loc('cosmetic_boards_title').toUpperCase(),
          style: const TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 11.5,
            color: AppColors.goldSoft,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 10),
        ...CosmeticService.boardThemes.map((item) {
          final owned = cosmetics.ownsBoard(item.id);
          final equipped = cosmetics.selectedBoardId == item.id;
          return GamePanel(
            margin: const EdgeInsets.only(bottom: 10),
            accentColor: equipped ? AppColors.gold : null,
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                _MiniBoardPreview(item: item),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(loc(item.nameKey),
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5)),
                      const SizedBox(height: 2),
                      Text(
                        item.price == 0 ? loc('owned') : '${item.price} ${loc('gold')}',
                        style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                if (equipped)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.gold.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.gold),
                    ),
                    child: Text(
                      loc('equipped'),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: AppColors.goldSoft,
                      ),
                    ),
                  )
                else if (owned)
                  Game3DButton(
                    label: loc('equip'),
                    variant: GameButtonVariant.emerald,
                    height: 36,
                    fontSize: 12,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    onPressed: () => cosmetics.selectBoard(item.id),
                  )
                else
                  Game3DButton(
                    label: '${item.price}',
                    icon: Icons.monetization_on,
                    variant: GameButtonVariant.gold,
                    height: 36,
                    fontSize: 12,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    onPressed: () {
                      final ok = cosmetics.buyBoard(item);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(ok
                              ? '${loc(item.nameKey)} ${loc('purchased')}'
                              : loc('not_enough_gold')),
                          duration: const Duration(seconds: 1),
                        ),
                      );
                    },
                  ),
              ],
            ),
          );
        }),
        const SizedBox(height: 16),
        Text(
          loc('cosmetic_frames_title').toUpperCase(),
          style: const TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 11.5,
            color: AppColors.goldSoft,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 10),
        ...CosmeticService.profileFrames.map((item) {
          final owned = cosmetics.ownsFrame(item.id);
          final equipped = cosmetics.selectedFrameId == item.id;
          return GamePanel(
            margin: const EdgeInsets.only(bottom: 10),
            accentColor: equipped ? AppColors.gold : null,
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: item.gradientColors),
                    boxShadow: [
                      BoxShadow(
                        color: item.gradientColors.first.withValues(alpha: 0.45),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: const CircleAvatar(
                    backgroundColor: AppColors.surface,
                    child: Text('👑', style: TextStyle(fontSize: 20)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(loc(item.nameKey),
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5)),
                      const SizedBox(height: 2),
                      Text(
                        item.price == 0 ? loc('owned') : '${item.price} ${loc('gold')}',
                        style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                if (equipped)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.gold.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.gold),
                    ),
                    child: Text(
                      loc('equipped'),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: AppColors.goldSoft,
                      ),
                    ),
                  )
                else if (owned)
                  Game3DButton(
                    label: loc('equip'),
                    variant: GameButtonVariant.emerald,
                    height: 36,
                    fontSize: 12,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    onPressed: () => cosmetics.selectFrame(item.id),
                  )
                else
                  Game3DButton(
                    label: '${item.price}',
                    icon: Icons.monetization_on,
                    variant: GameButtonVariant.gold,
                    height: 36,
                    fontSize: 12,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    onPressed: () {
                      final ok = cosmetics.buyFrame(item);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(ok
                              ? '${loc(item.nameKey)} ${loc('purchased')}'
                              : loc('not_enough_gold')),
                          duration: const Duration(seconds: 1),
                        ),
                      );
                    },
                  ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

class _MiniBoardPreview extends StatelessWidget {
  final BoardThemeItem item;
  const _MiniBoardPreview({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 50,
      height: 50,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: item.frameColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: item.accentColor, width: 1.5),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Column(
          children: [
            Expanded(
              child: Row(
                children: [
                  Expanded(child: Container(color: item.lightSquare)),
                  Expanded(child: Container(color: item.darkSquare)),
                ],
              ),
            ),
            Expanded(
              child: Row(
                children: [
                  Expanded(child: Container(color: item.darkSquare)),
                  Expanded(child: Container(color: item.lightSquare)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
