import 'dart:math';
import 'package:flutter/material.dart';
import '../l10n/localization_service.dart';
import '../controllers/board_controller.dart';
import '../controllers/chess_ai.dart';
import '../models/piece_library.dart';
import '../models/formation_service.dart';
import '../models/collection_service.dart';
import '../models/sound_service.dart';
import '../theme/app_theme.dart';
import '../widgets/board_grid.dart';
import '../widgets/game_ui.dart';

/// En sol sekme: Boyanmış sanat banner'lı PvE Eğlence Modları & Mini Oyunlar.
class PveScreen extends StatelessWidget {
  const PveScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LocalizationService.instance,
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
          children: [
            GameTitleText(loc('pve_title'), fontSize: 24),
            const SizedBox(height: 2),
            Text(
              loc('pve_subtitle'),
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 16),

            // 1) Yapay Zeka Arenası
            _ArtBannerModeCard(
              imageAsset: 'assets/images/pve_ai_banner.jpg',
              accent: AppColors.gold,
              badgeText: 'BOT ARENA',
              title: loc('pve_ai_title'),
              description: loc('pve_ai_desc'),
              footer: Row(
                children: [
                  Expanded(
                    child: Game3DButton(
                      label: loc('pve_diff_easy'),
                      variant: GameButtonVariant.emerald,
                      height: 40,
                      fontSize: 12,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      onPressed: () => _openAiMatch(context, AiDifficulty.easy, _PveMode.standard),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Game3DButton(
                      label: loc('pve_diff_medium'),
                      variant: GameButtonVariant.gold,
                      height: 40,
                      fontSize: 12,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      onPressed: () => _openAiMatch(context, AiDifficulty.medium, _PveMode.standard),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Game3DButton(
                      label: loc('pve_diff_hard'),
                      variant: GameButtonVariant.crimson,
                      height: 40,
                      fontSize: 12,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      onPressed: () => _openAiMatch(context, AiDifficulty.hard, _PveMode.standard),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // 2) Taktik Bulmacalar
            _ArtBannerModeCard(
              imageAsset: 'assets/images/pve_puzzle_banner.jpg',
              accent: AppColors.cyan,
              badgeText: '+40 ${loc('gold').toUpperCase()}',
              title: loc('pve_puzzle_title'),
              description: loc('pve_puzzle_desc'),
              footer: Game3DButton(
                label: loc('pve_play'),
                icon: Icons.play_arrow_rounded,
                variant: GameButtonVariant.arcane,
                height: 44,
                expand: true,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const _TacticalPuzzleScreen()),
                ),
              ),
            ),

            const SizedBox(height: 14),

            // 3) Piyon Yarışı (Mini Oyun)
            _ArtBannerModeCard(
              imageAsset: 'assets/images/pve_race_banner.jpg',
              accent: AppColors.emerald,
              badgeText: 'MINI GAME',
              title: loc('pve_pawn_race_title'),
              description: loc('pve_pawn_race_desc'),
              footer: Game3DButton(
                label: loc('pve_play'),
                icon: Icons.directions_run,
                variant: GameButtonVariant.emerald,
                height: 44,
                expand: true,
                onPressed: () => _openAiMatch(context, AiDifficulty.medium, _PveMode.pawnRace),
              ),
            ),

            const SizedBox(height: 14),

            // 4) Kaos Satrancı (Mini Oyun)
            _ArtBannerModeCard(
              imageAsset: 'assets/images/pve_chaos_banner.jpg',
              accent: AppColors.arcane,
              badgeText: 'CHAOS MODE',
              title: loc('pve_chaos_title'),
              description: loc('pve_chaos_desc'),
              footer: Game3DButton(
                label: loc('pve_play'),
                icon: Icons.auto_awesome,
                variant: GameButtonVariant.arcane,
                height: 44,
                expand: true,
                onPressed: () => _openAiMatch(context, AiDifficulty.medium, _PveMode.chaos),
              ),
            ),
          ],
        );
      },
    );
  }

  void _openAiMatch(BuildContext context, AiDifficulty diff, _PveMode mode) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _PveMatchScreen(difficulty: diff, mode: mode),
      ),
    );
  }
}

class _ArtBannerModeCard extends StatelessWidget {
  final String imageAsset;
  final Color accent;
  final String badgeText;
  final String title;
  final String description;
  final Widget footer;

  const _ArtBannerModeCard({
    required this.imageAsset,
    required this.accent,
    required this.badgeText,
    required this.title,
    required this.description,
    required this.footer,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [accent.withValues(alpha: 0.75), const Color(0xFF1A2238)],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.55),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(2),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: const Color(0xFF0E1322),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 126,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    imageAsset,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(color: accent.withValues(alpha: 0.16)),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.15),
                          const Color(0xFF0E1322).withValues(alpha: 0.96),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xCC090C15),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: accent, width: 1.2),
                      ),
                      child: Text(
                        badgeText,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                          color: accent,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 14,
                    right: 14,
                    bottom: 8,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 17,
                            color: Colors.white,
                            shadows: [Shadow(color: Colors.black, blurRadius: 6)],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: footer,
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
// PvE MAÇ EKRANI (AI Arena / Piyon Yarışı / Kaos Satrancı)
// ---------------------------------------------------------------------

enum _PveMode { standard, pawnRace, chaos }

class _PveMatchScreen extends StatefulWidget {
  final AiDifficulty difficulty;
  final _PveMode mode;

  const _PveMatchScreen({required this.difficulty, required this.mode});

  @override
  State<_PveMatchScreen> createState() => _PveMatchScreenState();
}

class _PveMatchScreenState extends State<_PveMatchScreen> {
  final BoardController controller = BoardController();
  int? selectedRow;
  int? selectedCol;
  Point? inspectedSquare;
  List<Point> highlightedMoves = [];
  Set<Point> specialMoves = {};
  bool aiThinking = false;
  bool gameOverShown = false;

  @override
  void initState() {
    super.initState();
    _setupBoard();
  }

  void _setupBoard() {
    final rng = Random();
    if (widget.mode == _PveMode.pawnRace) {
      final placements = <ScenarioPlacement>[
        ScenarioPlacement(PieceLibrary.king, Team.black, 0, 4),
        ScenarioPlacement(PieceLibrary.king, Team.white, 7, 4),
      ];
      for (int c = 0; c < 8; c++) {
        placements.add(ScenarioPlacement(PieceLibrary.pawn, Team.black, 1, c));
        placements.add(ScenarioPlacement(PieceLibrary.pawn, Team.white, 6, c));
      }
      controller.loadScenario(placements, sandbox: false);
    } else if (widget.mode == _PveMode.chaos) {
      Piece pick(List<Piece> pool) => pool[rng.nextInt(pool.length)];
      List<Piece> randomBack() => [
            pick(PieceLibrary.rookTierStoreItems),
            pick(PieceLibrary.knightTierStoreItems),
            pick(PieceLibrary.bishopTierStoreItems),
            pick(PieceLibrary.queenTierStoreItems),
            pick(PieceLibrary.kingTierStoreItems),
            pick(PieceLibrary.bishopTierStoreItems),
            pick(PieceLibrary.knightTierStoreItems),
            pick(PieceLibrary.rookTierStoreItems),
          ];
      List<Piece> randomPawns() =>
          List.generate(8, (_) => pick([PieceLibrary.pawn, ...PieceLibrary.pawnTierStoreItems]));
      controller.initBoard(
        whiteBackRank: randomBack(),
        whitePawns: randomPawns(),
        blackBackRank: randomBack(),
        blackPawns: randomPawns(),
      );
    } else {
      FormationService.instance.sanitize();
      final f = FormationService.instance;
      // Bot da oyuncular gibi en fazla 3 özel kart kuralına uyar.
      final botBack = [
        PieceLibrary.rookBasic,
        PieceLibrary.pegasus,
        PieceLibrary.skeleArcher,
        PieceLibrary.queen,
        PieceLibrary.armoredKing,
        PieceLibrary.bishopBasic,
        PieceLibrary.knightBasic,
        PieceLibrary.rookBasic,
      ];
      controller.initBoard(
        whiteBackRank: f.backRank,
        whitePawns: f.pawns,
        blackBackRank: botBack,
        blackPawns: List.filled(8, PieceLibrary.pawn),
      );
    }
    selectedRow = null;
    selectedCol = null;
    inspectedSquare = null;
    highlightedMoves = [];
    specialMoves = {};
    aiThinking = false;
    gameOverShown = false;
  }

  Future<void> _onSquareTap(int row, int col) async {
    final tapped = controller.grid[row][col];
    if (aiThinking || controller.isGameOver || controller.currentTurn != Team.white) {
      setState(() {
        inspectedSquare = tapped != null ? Point(row, col) : null;
      });
      return;
    }

    if (selectedRow == null && selectedCol == null) {
      if (tapped != null && tapped.team == Team.white) {
        setState(() {
          selectedRow = row;
          selectedCol = col;
          inspectedSquare = null;
          highlightedMoves = controller.legalMovesFor(row, col);
          specialMoves = controller.specialMovesFor(row, col);
        });
      } else {
        setState(() {
          inspectedSquare = tapped != null ? Point(row, col) : null;
        });
      }
      return;
    }

    final fromR = selectedRow!;
    final fromC = selectedCol!;
    final isLegal = highlightedMoves.contains(Point(row, col));

    if (!isLegal && tapped != null && tapped.team == Team.white) {
      setState(() {
        selectedRow = row;
        selectedCol = col;
        inspectedSquare = null;
        highlightedMoves = controller.legalMovesFor(row, col);
        specialMoves = controller.specialMovesFor(row, col);
      });
      return;
    }

    if (!isLegal) {
      setState(() {
        selectedRow = null;
        selectedCol = null;
        highlightedMoves = [];
        specialMoves = {};
        inspectedSquare = tapped != null ? Point(row, col) : null;
      });
      return;
    }

    setState(() {
      selectedRow = null;
      selectedCol = null;
      inspectedSquare = null;
      highlightedMoves = [];
      specialMoves = {};
    });

    final hadEnemy = controller.grid[row][col] != null;
    Piece? promoteTo;
    final wasPromotion = controller.needsPromotion(fromR, fromC, row, col);
    if (wasPromotion) {
      promoteTo = await showPromotionDialog(context, Team.white);
    }
    setState(() {
      controller.movePiece(fromR, fromC, row, col, promoteTo: promoteTo);
    });

    if (controller.lastMoveWasCheck) {
      SoundService.instance.playCheck();
    } else if (hadEnemy) {
      SoundService.instance.playCapture();
    } else {
      SoundService.instance.playMove();
    }

    if (widget.mode == _PveMode.pawnRace && wasPromotion) {
      _finishWithCustomResult(won: true, customMsg: loc('pve_pawn_race_win'), reward: 45);
      return;
    }

    if (controller.isGameOver) {
      _showGameOver();
      return;
    }

    _runAiTurn();
  }

  Future<void> _runAiTurn() async {
    setState(() => aiThinking = true);
    await Future.delayed(const Duration(milliseconds: 380));
    if (!mounted) return;

    final move = ChessAi.chooseMove(controller, widget.difficulty);
    if (move != null) {
      final aiPromoted = controller.needsPromotion(
        move.fromRow,
        move.fromCol,
        move.toRow,
        move.toCol,
      );
      setState(() {
        controller.movePiece(move.fromRow, move.fromCol, move.toRow, move.toCol);
        aiThinking = false;
      });
      if (controller.lastMoveWasCheck) {
        SoundService.instance.playCheck();
      } else {
        SoundService.instance.playMove();
      }
      if (widget.mode == _PveMode.pawnRace && aiPromoted) {
        _finishWithCustomResult(won: false, customMsg: loc('pve_pawn_race_lose'), reward: 10);
        return;
      }
    } else {
      setState(() => aiThinking = false);
    }

    if (controller.isGameOver) {
      _showGameOver();
    }
  }

  void _finishWithCustomResult({
    required bool won,
    required String customMsg,
    required int reward,
  }) {
    if (gameOverShown) return;
    gameOverShown = true;
    CollectionService.instance.addGold(reward);
    if (won) SoundService.instance.playVictory();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Center(child: GameTitleText(loc('game_over'), fontSize: 22)),
        content: Text(customMsg, textAlign: TextAlign.center),
        actions: [
          Row(
            children: [
              Expanded(
                child: Game3DButton(
                  label: loc('test_reset'),
                  variant: GameButtonVariant.slate,
                  height: 42,
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    setState(_setupBoard);
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Game3DButton(
                  label: loc('close'),
                  variant: GameButtonVariant.gold,
                  height: 42,
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    Navigator.of(context).pop();
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showGameOver() {
    if (gameOverShown) return;
    final won = !controller.isDraw && controller.winner == Team.white;
    final reward = won
        ? (widget.difficulty == AiDifficulty.hard
            ? 75
            : (widget.difficulty == AiDifficulty.medium ? 50 : 35))
        : (controller.isDraw ? 20 : 10);
    final msg = controller.isDraw
        ? loc('match_draw')
        : (won ? '${loc('match_you_won')} (+$reward ${loc('gold')})' : loc('match_you_lost'));
    _finishWithCustomResult(won: won, customMsg: msg, reward: reward);
  }

  String get _modeTitle {
    switch (widget.mode) {
      case _PveMode.pawnRace:
        return loc('pve_pawn_race_title');
      case _PveMode.chaos:
        return loc('pve_chaos_title');
      case _PveMode.standard:
        return loc('pve_ai_title');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_modeTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppColors.gold),
            onPressed: () => setState(_setupBoard),
          ),
        ],
      ),
      body: GameBackdrop(
        imageOpacity: 0.25,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                child: GamePanel(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (aiThinking) ...[
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.gold),
                        ),
                        const SizedBox(width: 8),
                        Text(loc('pve_ai_thinking'),
                            style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.gold)),
                      ] else ...[
                        Text(
                          controller.currentTurn == Team.white ? loc('your_turn') : loc('opponent_turn'),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        if (controller.lastMoveWasCheck && !controller.isGameOver) ...[
                          const SizedBox(width: 10),
                          Text(loc('check'),
                              style: const TextStyle(color: AppColors.crimson, fontWeight: FontWeight.w900)),
                        ],
                      ],
                    ],
                  ),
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
                      inspectedSquare: inspectedSquare,
                      highlightedMoves: highlightedMoves,
                      specialMoves: specialMoves,
                      onSquareTap: _onSquareTap,
                      onPieceLongPress: (p) => showPieceInfoDialog(context, p),
                    ),
                  ),
                ),
              ),
              MatchPieceInspectorBar(
                controller: controller,
                activePiece: (selectedRow != null && selectedCol != null)
                    ? controller.grid[selectedRow!][selectedCol!]
                    : (inspectedSquare != null
                        ? controller.grid[inspectedSquare!.row][inspectedSquare!.col]
                        : null),
                hasSpecialMoveAvailable: specialMoves.isNotEmpty,
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
// TAKTİK BULMACALAR
// ---------------------------------------------------------------------

class _ChessPuzzle {
  final String title;
  final String hint;
  final List<ScenarioPlacement> placements;
  final Point expectedFrom;
  final Point expectedTo;

  const _ChessPuzzle({
    required this.title,
    required this.hint,
    required this.placements,
    required this.expectedFrom,
    required this.expectedTo,
  });
}

class _TacticalPuzzleScreen extends StatefulWidget {
  const _TacticalPuzzleScreen();

  @override
  State<_TacticalPuzzleScreen> createState() => _TacticalPuzzleScreenState();
}

class _TacticalPuzzleScreenState extends State<_TacticalPuzzleScreen> {
  static final List<_ChessPuzzle> _puzzles = [
    _ChessPuzzle(
      title: '1. Arka Sıra Matı',
      hint: 'Kale ile tek hamlede şah mat yap.',
      placements: [
        ScenarioPlacement(PieceLibrary.king, Team.black, 0, 6),
        ScenarioPlacement(PieceLibrary.pawn, Team.black, 1, 5),
        ScenarioPlacement(PieceLibrary.pawn, Team.black, 1, 6),
        ScenarioPlacement(PieceLibrary.pawn, Team.black, 1, 7),
        ScenarioPlacement(PieceLibrary.rookBasic, Team.white, 7, 3),
        ScenarioPlacement(PieceLibrary.king, Team.white, 7, 6),
      ],
      expectedFrom: const Point(7, 3),
      expectedTo: const Point(0, 3),
    ),
    _ChessPuzzle(
      title: '2. Vezir Öpücüğü Matı',
      hint: 'Şahının desteğiyle Veziri rakip şahın dibine getir.',
      placements: [
        ScenarioPlacement(PieceLibrary.king, Team.black, 0, 4),
        ScenarioPlacement(PieceLibrary.king, Team.white, 2, 4),
        ScenarioPlacement(PieceLibrary.queen, Team.white, 4, 2),
      ],
      expectedFrom: const Point(4, 2),
      expectedTo: const Point(1, 4),
    ),
    _ChessPuzzle(
      title: '3. Mancınık Kuşatması',
      hint: 'Mancınık Kulesi tam 3 kare uzaktaki tehdidi yerinden kalkmadan yok eder!',
      placements: [
        ScenarioPlacement(PieceLibrary.king, Team.black, 0, 7),
        ScenarioPlacement(PieceLibrary.queen, Team.black, 2, 3),
        ScenarioPlacement(PieceLibrary.pawn, Team.white, 4, 3),
        ScenarioPlacement(PieceLibrary.mancinik, Team.white, 5, 3),
        ScenarioPlacement(PieceLibrary.king, Team.white, 7, 4),
      ],
      expectedFrom: const Point(5, 3),
      expectedTo: const Point(2, 3),
    ),
    _ChessPuzzle(
      title: '4. Gölge Piyonu Pususu',
      hint: 'Gölge Piyonu önündeki taşın üzerinden aşıp 2 kare çaprazdaki Veziri avlayabilir!',
      placements: [
        ScenarioPlacement(PieceLibrary.king, Team.black, 0, 7),
        ScenarioPlacement(PieceLibrary.queen, Team.black, 3, 5),
        ScenarioPlacement(PieceLibrary.pawn, Team.white, 4, 4),
        ScenarioPlacement(PieceLibrary.golgePiyonu, Team.white, 5, 3),
        ScenarioPlacement(PieceLibrary.king, Team.white, 7, 4),
      ],
      expectedFrom: const Point(5, 3),
      expectedTo: const Point(3, 5),
    ),
  ];

  final BoardController controller = BoardController();
  int puzzleIndex = 0;
  int? selectedRow;
  int? selectedCol;
  Point? inspectedSquare;
  List<Point> highlightedMoves = [];
  Set<Point> specialMoves = {};
  bool solved = false;

  @override
  void initState() {
    super.initState();
    _loadCurrent();
  }

  void _loadCurrent() {
    final p = _puzzles[puzzleIndex];
    controller.loadScenario(p.placements, sandbox: false);
    selectedRow = null;
    selectedCol = null;
    inspectedSquare = null;
    highlightedMoves = [];
    specialMoves = {};
    solved = false;
  }

  void _onSquareTap(int row, int col) {
    if (solved) return;
    final piece = controller.grid[row][col];
    if (selectedRow == null && selectedCol == null) {
      if (piece != null && piece.team == Team.white) {
        setState(() {
          selectedRow = row;
          selectedCol = col;
          inspectedSquare = null;
          highlightedMoves = controller.legalMovesFor(row, col);
          specialMoves = controller.specialMovesFor(row, col);
        });
      } else {
        setState(() {
          inspectedSquare = piece != null ? Point(row, col) : null;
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
      inspectedSquare = (!isLegal && piece != null) ? Point(row, col) : null;
    });
    if (!isLegal) return;

    final p = _puzzles[puzzleIndex];
    final correct = Point(fromR, fromC) == p.expectedFrom && Point(row, col) == p.expectedTo;
    if (correct) {
      setState(() {
        controller.movePiece(fromR, fromC, row, col);
        solved = true;
      });
      CollectionService.instance.addGold(40);
      SoundService.instance.playVictory();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(loc('pve_puzzle_solved'))),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(loc('pve_puzzle_wrong'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final puzzle = _puzzles[puzzleIndex];
    return Scaffold(
      appBar: AppBar(title: Text(loc('pve_puzzle_title'))),
      body: GameBackdrop(
        imageOpacity: 0.22,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
                child: GamePanel(
                  accentColor: AppColors.cyan,
                  child: Row(
                    children: [
                      const Icon(Icons.lightbulb, color: AppColors.gold, size: 24),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(puzzle.title,
                                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
                            const SizedBox(height: 2),
                            Text(puzzle.hint,
                                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          ],
                        ),
                      ),
                    ],
                  ),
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
                      inspectedSquare: inspectedSquare,
                      highlightedMoves: highlightedMoves,
                      specialMoves: specialMoves,
                      onSquareTap: _onSquareTap,
                      onPieceLongPress: (p) => showPieceInfoDialog(context, p),
                    ),
                  ),
                ),
              ),
              MatchPieceInspectorBar(
                controller: controller,
                activePiece: (selectedRow != null && selectedCol != null)
                    ? controller.grid[selectedRow!][selectedCol!]
                    : (inspectedSquare != null
                        ? controller.grid[inspectedSquare!.row][inspectedSquare!.col]
                        : null),
                hasSpecialMoveAvailable: specialMoves.isNotEmpty,
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Expanded(
                      child: Game3DButton(
                        label: loc('test_reset'),
                        icon: Icons.refresh,
                        variant: GameButtonVariant.slate,
                        height: 44,
                        onPressed: () => setState(_loadCurrent),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Game3DButton(
                        label: loc('pve_puzzle_next'),
                        icon: Icons.arrow_forward,
                        variant: GameButtonVariant.gold,
                        height: 44,
                        onPressed: () {
                          setState(() {
                            puzzleIndex = (puzzleIndex + 1) % _puzzles.length;
                            _loadCurrent();
                          });
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
