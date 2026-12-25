import 'package:flutter/material.dart';
import '../l10n/localization_service.dart';
import '../models/piece_library.dart';
import '../models/cosmetic_service.dart';
import '../controllers/board_controller.dart';
import '../theme/app_theme.dart';
import '../utils/rarity_utils.dart';
import 'piece_emblem.dart';
import 'game_ui.dart';

/// AAA mobil oyun 8x8 Arena Tahtası:
/// - Çift katmanlı metalik altın/obsidyen 3D çerçeve + köşe perçinleri
/// - Her karede hafif 3D ışık-gölge derinliği (bevel)
/// - `a–h` / `1–8` kenar koordinatları (Siyah için otomatik ters döner)
/// - Son hamle ışıltısı, seçili taş yükselme animasyonu, yasal hamle/yeme/takas halkaları
/// - Şah çekme kırmızı nabız çerçevesi & ateş/kalkan/donma görsel efektleri
class BoardGrid extends StatelessWidget {
  final BoardController controller;
  final int? selectedRow;
  final int? selectedCol;
  final Point? inspectedSquare;
  final List<Point> highlightedMoves;
  final Set<Point> specialMoves;
  final void Function(int row, int col) onSquareTap;
  final void Function(Piece piece)? onPieceLongPress;
  final bool flipped;

  const BoardGrid({
    super.key,
    required this.controller,
    required this.selectedRow,
    required this.selectedCol,
    this.inspectedSquare,
    required this.highlightedMoves,
    this.specialMoves = const {},
    required this.onSquareTap,
    this.onPieceLongPress,
    this.flipped = false,
  });

  static const int rows = BoardController.rows;
  static const int cols = BoardController.cols;
  static const String _files = 'abcdefgh';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: CosmeticService.instance,
      builder: (context, _) {
        final theme = CosmeticService.instance.activeBoard;
        return AspectRatio(
          aspectRatio: 1.0,
          child: Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(theme.frameColor, theme.accentColor, 0.25)!,
                  theme.frameColor,
                  Colors.black,
                ],
              ),
              border: Border.all(
                color: theme.accentColor.withValues(alpha: 0.72),
                width: 2.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.75),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
                BoxShadow(
                  color: theme.accentColor.withValues(alpha: 0.16),
                  blurRadius: 20,
                ),
              ],
            ),
            child: Stack(
              children: [
                // Köşe altın perçinleri
                for (final align in const [
                  Alignment.topLeft,
                  Alignment.topRight,
                  Alignment.bottomLeft,
                  Alignment.bottomRight,
                ])
                  Align(
                    alignment: align,
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: theme.accentColor.withValues(alpha: 0.85),
                      ),
                    ),
                  ),
                Container(
                  margin: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.black.withValues(alpha: 0.75),
                      width: 1.8,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final squareSize = constraints.maxWidth / cols;
                        return GridView.builder(
                          physics: const NeverScrollableScrollPhysics(),
                          padding: EdgeInsets.zero,
                          itemCount: rows * cols,
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: cols,
                          ),
                          itemBuilder: (context, index) {
                            final displayRow = index ~/ cols;
                            final displayCol = index % cols;
                            final row = flipped ? (rows - 1 - displayRow) : displayRow;
                            final col = flipped ? (cols - 1 - displayCol) : displayCol;
                            return _buildSquare(
                              row: row,
                              col: col,
                              displayRow: displayRow,
                              displayCol: displayCol,
                              squareSize: squareSize,
                              theme: theme,
                            );
                          },
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSquare({
    required int row,
    required int col,
    required int displayRow,
    required int displayCol,
    required double squareSize,
    required BoardThemeItem theme,
  }) {
    final isDark = (row + col) % 2 == 1;
    final piece = controller.grid[row][col];
    final pt = Point(row, col);
    final isSelected = selectedRow == row && selectedCol == col;
    final isInspected = !isSelected && inspectedSquare == pt;
    final isMoveTarget = highlightedMoves.contains(pt);
    final isSpecialTarget = isMoveTarget && specialMoves.contains(pt);
    final isLastMove = controller.lastMoveFrom == pt || controller.lastMoveTo == pt;
    final isOnFire = controller.isSquareOnFire(row, col);
    final isKingInCheck = controller.lastMoveWasCheck &&
        !controller.isGameOver &&
        piece != null &&
        piece.isKingPiece &&
        piece.team == controller.currentTurn;

    final selectedPiece = (selectedRow != null && selectedCol != null)
        ? controller.grid[selectedRow!][selectedCol!]
        : null;
    final isAllySwapTarget = isMoveTarget &&
        piece != null &&
        selectedPiece != null &&
        piece.team == selectedPiece.team;

    Color baseColor = isDark ? theme.darkSquare : theme.lightSquare;
    if (isOnFire) {
      baseColor = Color.lerp(baseColor, AppColors.ember, 0.72)!;
    } else if (isSelected) {
      baseColor = Color.lerp(baseColor, theme.accentColor, 0.45)!;
    } else if (isInspected) {
      baseColor = Color.lerp(baseColor, AppColors.skyBlue, 0.32)!;
    } else if (isLastMove) {
      baseColor = Color.alphaBlend(theme.lastMoveColor, baseColor);
    }

    final coordColor = (isDark ? theme.lightSquare : theme.darkSquare)
        .withValues(alpha: 0.72);

    return GestureDetector(
      onTap: () => onSquareTap(row, col),
      onLongPress: piece != null && onPieceLongPress != null
          ? () => onPieceLongPress!(piece)
          : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(baseColor, Colors.white, 0.06)!,
              baseColor,
              Color.lerp(baseColor, Colors.black, 0.12)!,
            ],
          ),
          border: isKingInCheck
              ? Border.all(color: AppColors.crimson, width: 2.6)
              : isSelected
                  ? Border.all(color: theme.accentColor, width: 2.2)
                  : isInspected
                      ? Border.all(color: AppColors.skyBlue, width: 2.0)
                      : Border.all(
                          color: Colors.black.withValues(alpha: 0.12),
                          width: 0.4,
                        ),
          boxShadow: isKingInCheck
              ? [
                  BoxShadow(
                    color: AppColors.crimson.withValues(alpha: 0.75),
                    blurRadius: 12,
                    spreadRadius: 1,
                  ),
                ]
              : null,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (displayCol == 0)
              Positioned(
                left: 2.5,
                top: 1.5,
                child: Text(
                  '${8 - row}',
                  style: TextStyle(
                    fontSize: (squareSize * 0.21).clamp(8.0, 10.5),
                    fontWeight: FontWeight.w800,
                    color: coordColor,
                  ),
                ),
              ),
            if (displayRow == rows - 1)
              Positioned(
                right: 2.5,
                bottom: 1.5,
                child: Text(
                  _files[col],
                  style: TextStyle(
                    fontSize: (squareSize * 0.21).clamp(8.0, 10.5),
                    fontWeight: FontWeight.w800,
                    color: coordColor,
                  ),
                ),
              ),
            if (isOnFire)
              Icon(
                Icons.local_fire_department,
                color: Colors.amberAccent.withValues(alpha: 0.92),
                size: squareSize * 0.60,
              ),
            if (piece != null)
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                curve: Curves.easeOutBack,
                transform: Matrix4.translationValues(0, isSelected ? -3.0 : 0.0, 0),
                child: AnimatedScale(
                  scale: isSelected ? 1.12 : 1.0,
                  duration: const Duration(milliseconds: 150),
                  child: PieceEmblem(
                    piece: piece,
                    size: (squareSize * 0.80).clamp(24.0, 58.0),
                  ),
                ),
              ),
            if (isMoveTarget && piece == null)
              isSpecialTarget
                  ? Container(
                      width: squareSize * 0.48,
                      height: squareSize * 0.48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.gold.withValues(alpha: 0.28),
                        border: Border.all(color: AppColors.gold, width: 1.8),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.gold.withValues(alpha: 0.65),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.auto_awesome,
                        size: squareSize * 0.28,
                        color: const Color(0xFFFFF4D2),
                      ),
                    )
                  : Container(
                      width: squareSize * 0.30,
                      height: squareSize * 0.30,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            Colors.white.withValues(alpha: 0.9),
                            AppColors.emerald,
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.emerald.withValues(alpha: 0.6),
                            blurRadius: 7,
                          ),
                        ],
                      ),
                    ),
            if (isMoveTarget && piece != null)
              Container(
                width: squareSize * 0.92,
                height: squareSize * 0.92,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSpecialTarget
                        ? AppColors.gold
                        : (isAllySwapTarget ? AppColors.cyan : AppColors.crimson),
                    width: 3.0,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (isSpecialTarget
                              ? AppColors.gold
                              : (isAllySwapTarget ? AppColors.cyan : AppColors.crimson))
                          .withValues(alpha: 0.55),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: isSpecialTarget
                    ? Align(
                        alignment: Alignment.bottomLeft,
                        child: Container(
                          padding: const EdgeInsets.all(1.5),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFF0A2426),
                          ),
                          child: Icon(
                            Icons.auto_awesome,
                            size: (squareSize * 0.26).clamp(10.0, 14.0),
                            color: AppColors.gold,
                          ),
                        ),
                      )
                    : null,
              ),
          ],
        ),
      ),
    );
  }
}

/// Maç sırasında seçili/incelenen taşın adını, özel yeteneğini, kalan hakkını
/// ve son tetiklenen yetenek olayını tek bakışta anlaşılır şekilde gösterir.
class MatchPieceInspectorBar extends StatelessWidget {
  final BoardController controller;
  final Piece? activePiece;
  final bool hasSpecialMoveAvailable;

  const MatchPieceInspectorBar({
    super.key,
    required this.controller,
    required this.activePiece,
    this.hasSpecialMoveAvailable = false,
  });

  @override
  Widget build(BuildContext context) {
    final piece = activePiece;
    if (piece != null) {
      final isSpecial = piece.hasSpecialAbility;
      final isReady = isSpecial && !piece.isAbilityDepleted;
      final accent = isSpecial
          ? (isReady ? rarityColor(piece.rarity) : AppColors.textMuted)
          : AppColors.border;

      final statusTag = !isSpecial
          ? loc('tag_classic')
          : (isReady ? loc('tag_special_ready') : loc('tag_special_spent'));
      final desc = isSpecial
          ? (isReady ? piece.abilityDescription : '${loc('ability_spent_hint')} (${piece.moveDescription})')
          : piece.moveDescription;

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
        child: GestureDetector(
          onTap: () => showPieceInfoDialog(context, piece),
          child: GamePanel(
            accentColor: accent,
            borderRadius: 12,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            child: Row(
              children: [
                PieceEmblem(piece: piece, size: 34, showStatusBadges: true),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              piece.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: accent.withValues(alpha: 0.7)),
                            ),
                            child: Text(
                              statusTag,
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color: isSpecial ? accent : AppColors.textSecondary,
                              ),
                            ),
                          ),
                          if (hasSpecialMoveAvailable) ...[
                            const SizedBox(width: 5),
                            const Icon(Icons.auto_awesome, size: 13, color: AppColors.gold),
                          ],
                          if (piece.shieldTurns > 0) ...[
                            const SizedBox(width: 4),
                            const Icon(Icons.shield, size: 13, color: Color(0xFF38BDF8)),
                          ],
                          if (piece.frozenTurns > 0) ...[
                            const SizedBox(width: 4),
                            const Icon(Icons.ac_unit, size: 13, color: Color(0xFF67E8F9)),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        desc,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.8,
                          height: 1.25,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(Icons.info_outline, size: 17, color: AppColors.textMuted),
              ],
            ),
          ),
        ),
      );
    }

    final event = controller.lastAbilityEvent;
    final specials = controller.activeSpecialPiecesOnBoard();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: GamePanel(
        accentColor: event != null ? AppColors.gold : null,
        borderRadius: 12,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Row(
          children: [
            Icon(
              event != null ? Icons.auto_awesome : Icons.touch_app_outlined,
              size: 16,
              color: event != null ? AppColors.gold : AppColors.skyBlue,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                event ?? loc('inspect_piece_hint'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: event != null ? FontWeight.w700 : FontWeight.w500,
                  color: event != null ? AppColors.goldSoft : AppColors.textSecondary,
                ),
              ),
            ),
            if (specials.isNotEmpty) ...[
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => showActiveSpecialsSheet(context, controller),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.gold.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.gold.withValues(alpha: 0.6)),
                  ),
                  child: Text(
                    '${loc('active_specials_chip')} (${specials.length})',
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.goldSoft,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Bu maçta tahtada bulunan tüm özel kartları Beyaz / Siyah olarak özetler.
void showActiveSpecialsSheet(BuildContext context, BoardController controller) {
  final specials = controller.activeSpecialPiecesOnBoard();
  final whiteSpecials = specials.where((p) => p.team == Team.white).toList();
  final blackSpecials = specials.where((p) => p.team == Team.black).toList();

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GameTitleText(loc('active_specials_title'), fontSize: 18),
            const SizedBox(height: 12),
            if (whiteSpecials.isNotEmpty) ...[
              Text(
                loc('team_white_specials').toUpperCase(),
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.goldSoft,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 6),
              ...whiteSpecials.map((p) => _SpecialOverviewTile(piece: p)),
              const SizedBox(height: 10),
            ],
            if (blackSpecials.isNotEmpty) ...[
              Text(
                loc('team_black_specials').toUpperCase(),
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.skyBlue,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 6),
              ...blackSpecials.map((p) => _SpecialOverviewTile(piece: p)),
            ],
          ],
        ),
      ),
    ),
  );
}

class _SpecialOverviewTile extends StatelessWidget {
  final Piece piece;
  const _SpecialOverviewTile({required this.piece});

  @override
  Widget build(BuildContext context) {
    final ready = !piece.isAbilityDepleted;
    final rColor = ready ? rarityColor(piece.rarity) : AppColors.textMuted;
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: GamePanel(
        accentColor: rColor,
        borderRadius: 11,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          children: [
            PieceEmblem(piece: piece, size: 32, showStatusBadges: true),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        piece.name,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        ready ? '• ${loc('tag_special_ready')}' : '• ${loc('tag_special_spent')}',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: rColor),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    piece.abilityDescription,
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Boyanmış sanat portreli mobil oyun taş bilgi penceresi.
void showPieceInfoDialog(BuildContext context, Piece piece) {
  final rColor = rarityColor(piece.rarity);
  showDialog(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [rColor.withValues(alpha: 0.8), const Color(0xFF141A2C)],
          ),
        ),
        padding: const EdgeInsets.all(2.2),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: const Color(0xFF0E1322),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 155,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      pieceArtworkAsset(piece),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(color: rColor.withValues(alpha: 0.2)),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            const Color(0xFF0E1322).withValues(alpha: 0.96),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      right: 12,
                      top: 12,
                      child: PieceEmblem(piece: piece, size: 48, showStatusBadges: false),
                    ),
                    Positioned(
                      left: 16,
                      bottom: 10,
                      right: 16,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            piece.name,
                            style: const TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            '${rarityLabel(piece.rarity)} · ${piece.roles.map(roleLabel).join(' / ')}',
                            style: TextStyle(fontSize: 12, color: rColor, fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      piece.moveDescription,
                      style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    ),
                    if (piece.hasSpecialAbility) ...[
                      const SizedBox(height: 12),
                      GamePanel(
                        accentColor: rColor,
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.auto_awesome, size: 18, color: rColor),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    piece.abilityDescription,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  if (piece.isAbilityDepleted) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      '(${loc('ability_used')})',
                                      style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Game3DButton(
                      label: loc('piece_info_close'),
                      variant: GameButtonVariant.slate,
                      height: 44,
                      expand: true,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Piyon terfisi seçim penceresi.
Future<Piece?> showPromotionDialog(BuildContext context, Team team) {
  final choices = [
    PieceLibrary.queen,
    PieceLibrary.rookBasic,
    PieceLibrary.bishopBasic,
    PieceLibrary.knightBasic,
  ];
  return showDialog<Piece>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      title: Center(child: GameTitleText(loc('promotion_title'), fontSize: 20)),
      content: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: choices.map((template) {
          final preview = template.copyWith(newTeam: team);
          return InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => Navigator.of(context).pop(template),
            child: GamePanel(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PieceEmblem(piece: preview, size: 44, showStatusBadges: false),
                  const SizedBox(height: 6),
                  Text(template.name,
                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800)),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    ),
  );
}
