import 'package:flutter/material.dart';
import '../l10n/localization_service.dart';
import '../models/piece_library.dart';
import '../models/piece_test_scenarios.dart';
import '../controllers/board_controller.dart';
import '../theme/app_theme.dart';
import '../utils/rarity_utils.dart';
import '../widgets/board_grid.dart';
import '../widgets/piece_emblem.dart';
import '../widgets/game_ui.dart';

/// 8x8 Kart Test Odası (mobil oyun arayüzü).
class CardTestScreen extends StatefulWidget {
  const CardTestScreen({super.key});

  @override
  State<CardTestScreen> createState() => _CardTestScreenState();
}

class _CardTestScreenState extends State<CardTestScreen> {
  final BoardController controller = BoardController();
  late Piece selectedPiece;

  int? selectedRow;
  int? selectedCol;
  List<Point> highlightedMoves = [];
  Set<Point> specialMoves = {};

  @override
  void initState() {
    super.initState();
    selectedPiece = PieceLibrary.goblin;
    _loadScenario(selectedPiece);
  }

  void _loadScenario(Piece piece) {
    final scenario = scenarioFor(piece);
    controller.loadScenario(
      scenario.placements,
      presetDeadPawns: scenario.presetDeadPawns,
      sandbox: true,
    );
    selectedRow = null;
    selectedCol = null;
    highlightedMoves = [];
    specialMoves = {};
  }

  void _selectPiece(Piece piece) {
    setState(() {
      selectedPiece = piece;
      _loadScenario(piece);
    });
  }

  void _resetScenario() => setState(() => _loadScenario(selectedPiece));

  Future<void> _onSquareTap(int row, int col) async {
    if (selectedRow == null && selectedCol == null) {
      final piece = controller.grid[row][col];
      if (piece != null) {
        setState(() {
          selectedRow = row;
          selectedCol = col;
          highlightedMoves = controller.legalMovesFor(row, col);
          specialMoves = controller.specialMovesFor(row, col);
        });
      }
      return;
    }

    final fromR = selectedRow!;
    final fromC = selectedCol!;
    final isLegal = highlightedMoves.contains(Point(row, col));
    setState(() {
      selectedRow = null;
      selectedCol = null;
      highlightedMoves = [];
      specialMoves = {};
    });

    if (isLegal) {
      Piece? promoteTo;
      if (controller.needsPromotion(fromR, fromC, row, col)) {
        final mover = controller.grid[fromR][fromC]!;
        promoteTo = await showPromotionDialog(context, mover.team);
      }
      setState(() {
        controller.movePiece(fromR, fromC, row, col, promoteTo: promoteTo);
      });
    }
  }

  void _openPiecePicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        final sections = <MapEntry<String, List<Piece>>>[
          MapEntry(loc('tab_collection'), PieceLibrary.starterCards),
          MapEntry(loc('tier_pawn'), PieceLibrary.pawnTierStoreItems),
          MapEntry(loc('tier_knight'), PieceLibrary.knightTierStoreItems),
          MapEntry(loc('tier_bishop'), PieceLibrary.bishopTierStoreItems),
          MapEntry(loc('tier_rook'), PieceLibrary.rookTierStoreItems),
          MapEntry(loc('tier_queen'), PieceLibrary.queenTierStoreItems),
          MapEntry(loc('tier_king'), PieceLibrary.kingTierStoreItems),
        ];
        return DraggableScrollableSheet(
          initialChildSize: 0.75,
          minChildSize: 0.4,
          maxChildSize: 0.92,
          expand: false,
          builder: (context, scrollController) => ListView(
            controller: scrollController,
            padding: const EdgeInsets.all(16),
            children: [
              for (final section in sections) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
                  child: Text(
                    section.key.toUpperCase(),
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 11,
                      color: AppColors.goldSoft,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: section.value.map((piece) {
                    final isSel = piece.id == selectedPiece.id;
                    final color = rarityColor(piece.rarity);
                    return GestureDetector(
                      onTap: () {
                        _selectPiece(piece);
                        Navigator.of(context).pop();
                      },
                      child: GamePanel(
                        accentColor: isSel ? AppColors.emerald : color,
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                        child: SizedBox(
                          width: 72,
                          child: Column(
                            children: [
                              PieceEmblem(piece: piece, size: 38, showStatusBadges: false),
                              const SizedBox(height: 6),
                              Text(
                                piece.name,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LocalizationService.instance,
      builder: (context, _) {
        final selectedBoardPiece = (selectedRow != null && selectedCol != null)
            ? controller.grid[selectedRow!][selectedCol!]
            : null;
        final color = rarityColor(selectedPiece.rarity);

        return Scaffold(
          appBar: AppBar(title: Text(loc('test_lab_title'))),
          body: GameBackdrop(
            imageOpacity: 0.22,
            child: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
                    child: GestureDetector(
                      onTap: _openPiecePicker,
                      child: GamePanel(
                        accentColor: color,
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            PieceEmblem(piece: selectedPiece, size: 44, showStatusBadges: false),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    selectedPiece.name,
                                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                                  ),
                                  Text(
                                    selectedPiece.hasSpecialAbility
                                        ? selectedPiece.abilityDescription
                                        : selectedPiece.moveDescription,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.swap_horiz, color: AppColors.gold),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Game3DButton(
                          label: loc('test_reset'),
                          icon: Icons.refresh,
                          variant: GameButtonVariant.slate,
                          height: 38,
                          fontSize: 12,
                          onPressed: _resetScenario,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: BoardGrid(
                          controller: controller,
                          selectedRow: selectedRow,
                          selectedCol: selectedCol,
                          highlightedMoves: highlightedMoves,
                          specialMoves: specialMoves,
                          onSquareTap: _onSquareTap,
                          onPieceLongPress: (piece) => showPieceInfoDialog(context, piece),
                        ),
                      ),
                    ),
                  ),
                  MatchPieceInspectorBar(
                    controller: controller,
                    activePiece: selectedBoardPiece,
                    hasSpecialMoveAvailable: specialMoves.isNotEmpty,
                  ),
                  const SizedBox(height: 6),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
