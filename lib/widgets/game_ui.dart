import 'package:flutter/material.dart';
import '../models/piece_library.dart';
import '../theme/app_theme.dart';
import '../utils/rarity_utils.dart';
import 'piece_emblem.dart';

/// Bir kartın sınıfına göre sanat portresi yolunu döndürür.
String pieceArtworkAsset(Piece piece) {
  if (piece.isKingPiece) return 'assets/images/card_king.jpg';
  if (piece.isQueenPiece) return 'assets/images/card_queen.jpg';
  if (piece.isRookPiece) return 'assets/images/card_rook.jpg';
  if (piece.isBishopPiece) return 'assets/images/card_bishop.jpg';
  if (piece.isKnightPiece || piece.moveStyle == MoveStyle.knightStyle) {
    return 'assets/images/card_knight.jpg';
  }
  return 'assets/images/card_pawn.jpg';
}

/// İmparatorluk Yeşimi (Imperial Jade) rafine geometrik satranç arka planı.
class GameBackdrop extends StatelessWidget {
  final Widget child;
  final double imageOpacity;

  const GameBackdrop({
    super.key,
    required this.child,
    this.imageOpacity = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF103F40),
                Color(0xFF0C2E31),
                Color(0xFF071D21),
              ],
            ),
          ),
        ),
        const CustomPaint(
          painter: _ImperialChessPatternPainter(),
          size: Size.infinite,
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, -0.3),
              radius: 0.95,
              colors: [
                AppColors.gold.withValues(alpha: 0.09),
                Colors.transparent,
                const Color(0xFF041013).withValues(alpha: 0.55),
              ],
              stops: const [0.0, 0.55, 1.0],
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _ImperialChessPatternPainter extends CustomPainter {
  const _ImperialChessPatternPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF05181A).withValues(alpha: 0.28)
      ..style = PaintingStyle.fill;

    const tile = 54.0;
    final cols = (size.width / tile).ceil() + 2;
    final rows = (size.height / tile).ceil() + 2;

    for (int r = -1; r < rows; r++) {
      for (int c = -1; c < cols; c++) {
        if ((r + c) % 2 != 0) continue;
        final cx = c * tile;
        final cy = r * tile;
        final path = Path()
          ..moveTo(cx, cy - tile / 2)
          ..lineTo(cx + tile / 2, cy)
          ..lineTo(cx, cy + tile / 2)
          ..lineTo(cx - tile / 2, cy)
          ..close();
        canvas.drawPath(path, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Olgun, net ve rafine oyun başlık tipografisi (çizgi film konturu olmadan,
/// temiz gölge ve zarif metalik geçiş).
class GameTitleText extends StatelessWidget {
  final String text;
  final double fontSize;
  final double letterSpacing;
  final List<Color> gradientColors;
  final TextAlign textAlign;

  const GameTitleText(
    this.text, {
    super.key,
    this.fontSize = 20,
    this.letterSpacing = 0.6,
    this.gradientColors = const [Color(0xFFFFFFFF), Color(0xFFE6F0EF)],
    this.textAlign = TextAlign.center,
  });

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (bounds) => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: gradientColors,
      ).createShader(bounds),
      child: Text(
        text,
        textAlign: textAlign,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          letterSpacing: letterSpacing,
          color: Colors.white,
          shadows: [
            Shadow(
              color: Colors.black.withValues(alpha: 0.55),
              offset: const Offset(0, 1.5),
              blurRadius: 3,
            ),
          ],
        ),
      ),
    );
  }
}

enum GameButtonVariant { gold, emerald, blue, arcane, crimson, slate }

/// Olgun, fırçalanmış metalik hisli 3D basma efektli premium oyun butonu.
class Game3DButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final GameButtonVariant variant;
  final double height;
  final double fontSize;
  final EdgeInsetsGeometry? padding;
  final bool expand;

  const Game3DButton({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
    this.variant = GameButtonVariant.gold,
    this.height = 52,
    this.fontSize = 15.5,
    this.padding,
    this.expand = false,
  });

  @override
  State<Game3DButton> createState() => _Game3DButtonState();
}

class _Game3DButtonState extends State<Game3DButton> {
  bool _pressed = false;

  (Color top, Color bottom, Color lip, Color textCol, Color rim) _palette() {
    switch (widget.variant) {
      case GameButtonVariant.gold:
        return (
          const Color(0xFFF0C76B),
          const Color(0xFFC58A29),
          const Color(0xFF7D5211),
          const Color(0xFF1A1104),
          const Color(0xFFFBE5A6),
        );
      case GameButtonVariant.emerald:
        return (
          const Color(0xFF34C78E),
          const Color(0xFF158A63),
          const Color(0xFF0C563E),
          Colors.white,
          const Color(0xFF7CE8BE),
        );
      case GameButtonVariant.blue:
        return (
          const Color(0xFF2EA9A1),
          const Color(0xFF196E6B),
          const Color(0xFF0E4544),
          Colors.white,
          const Color(0xFF6FE3DB),
        );
      case GameButtonVariant.arcane:
        return (
          const Color(0xFF9E77ED),
          const Color(0xFF6941C6),
          const Color(0xFF422487),
          Colors.white,
          const Color(0xFFCBB6FF),
        );
      case GameButtonVariant.crimson:
        return (
          const Color(0xFFE55C6C),
          const Color(0xFFB52B3B),
          const Color(0xFF731823),
          Colors.white,
          const Color(0xFFF59AA4),
        );
      case GameButtonVariant.slate:
        return (
          const Color(0xFF235256),
          const Color(0xFF143538),
          const Color(0xFF0A1F21),
          AppColors.textPrimary,
          const Color(0xFF438487),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final (top, bottom, lip, textCol, rim) = _palette();
    final depth = _pressed ? 1.5 : 4.0;

    final btn = GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled
          ? (_) {
              setState(() => _pressed = false);
              widget.onPressed?.call();
            }
          : null,
      onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 70),
        height: widget.height,
        transform: Matrix4.translationValues(0, _pressed ? 2.5 : 0.0, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(13),
          color: enabled ? lip : const Color(0xFF18292B),
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.42),
                    blurRadius: _pressed ? 4 : 12,
                    offset: Offset(0, _pressed ? 2 : 5),
                  ),
                ]
              : null,
        ),
        padding: EdgeInsets.only(bottom: depth),
        child: Container(
          padding: widget.padding ?? const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: enabled
                  ? [top, bottom]
                  : [const Color(0xFF283D3F), const Color(0xFF1C2D2F)],
            ),
            border: Border.all(
              color: enabled ? rim.withValues(alpha: 0.55) : Colors.white12,
              width: 1.1,
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                top: 1.5,
                left: 6,
                right: 6,
                height: (widget.height - depth) * 0.36,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(alpha: enabled ? 0.24 : 0.05),
                        Colors.white.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
              Row(
                mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (widget.icon != null) ...[
                    Icon(
                      widget.icon,
                      size: widget.fontSize + 3,
                      color: enabled ? textCol : AppColors.textMuted,
                    ),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: widget.fontSize,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.0,
                        color: enabled ? textCol : AppColors.textMuted,
                        shadows: textCol == Colors.white
                            ? [
                                Shadow(
                                  color: Colors.black.withValues(alpha: 0.45),
                                  offset: const Offset(0, 1),
                                  blurRadius: 2,
                                ),
                              ]
                            : null,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    return widget.expand ? SizedBox(width: double.infinity, child: btn) : btn;
  }
}

/// Rafine yeşim-çam yeşili oyun paneli.
class GamePanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final Color? accentColor;
  final double borderRadius;

  const GamePanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(12),
    this.margin,
    this.accentColor,
    this.borderRadius = 14,
  });

  @override
  Widget build(BuildContext context) {
    final borderCol = accentColor ?? AppColors.border;
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF154346).withValues(alpha: 0.92),
            const Color(0xFF0B272A).withValues(alpha: 0.96),
          ],
        ),
        border: Border.all(
          color: borderCol.withValues(alpha: accentColor != null ? 0.78 : 0.6),
          width: 1.25,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.34),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// Üst kaynak çubuğu kapsülü (Altın / Galibiyet).
class GameHudPill extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final String value;
  final String? suffix;
  final bool showPlus;

  const GameHudPill({
    super.key,
    required this.icon,
    required this.accent,
    required this.value,
    this.suffix,
    this.showPlus = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 29,
      padding: const EdgeInsets.fromLTRB(4, 2, 8, 2),
      decoration: BoxDecoration(
        color: const Color(0xFF0A2124),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.65), width: 1.1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 21,
            height: 21,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                center: const Alignment(-0.3, -0.3),
                colors: [Colors.white, accent, Color.lerp(accent, Colors.black, 0.3)!],
              ),
            ),
            child: Icon(icon, size: 12.5, color: const Color(0xFF121818)),
          ),
          const SizedBox(width: 6),
          Text(
            suffix != null ? '$value $suffix' : value,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          if (showPlus) ...[
            const SizedBox(width: 6),
            Container(
              width: 17,
              height: 17,
              decoration: BoxDecoration(
                color: AppColors.emerald,
                borderRadius: BorderRadius.circular(5),
              ),
              child: const Icon(Icons.add, size: 13, color: Color(0xFF062118)),
            ),
          ],
        ],
      ),
    );
  }
}

/// Rafine TCG koleksiyon / mağaza kart çerçevesi.
class GameCollectorCard extends StatelessWidget {
  final Piece piece;
  final VoidCallback? onTap;
  final Widget? footer;
  final bool compact;

  const GameCollectorCard({
    super.key,
    required this.piece,
    this.onTap,
    this.footer,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = rarityColor(piece.rarity);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              color.withValues(alpha: 0.72),
              const Color(0xFF184A4D),
              const Color(0xFF0B2528),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.42),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        padding: const EdgeInsets.all(1.8),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14.5),
            color: const Color(0xFF0C2629),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 6,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      pieceArtworkAsset(piece),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(color: color.withValues(alpha: 0.2)),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.transparent,
                            const Color(0xFF0C2629).withValues(alpha: 0.94),
                          ],
                          stops: const [0.0, 0.52, 1.0],
                        ),
                      ),
                    ),
                    Positioned(
                      top: 6,
                      left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: const Color(0xCC07181A),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: color.withValues(alpha: 0.8), width: 1),
                        ),
                        child: Text(
                          rarityLabel(piece.rarity).toUpperCase(),
                          style: TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                            color: color,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: PieceEmblem(piece: piece, size: 30, showStatusBadges: true),
                    ),
                    Positioned(
                      left: 8,
                      right: 8,
                      bottom: 4,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            piece.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                              color: Colors.white,
                              shadows: [Shadow(color: Colors.black, blurRadius: 4)],
                            ),
                          ),
                          Text(
                            piece.roles.map(roleLabel).join(' · '),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: color,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: compact ? 3 : 4,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 5, 8, 7),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          piece.hasSpecialAbility ? piece.abilityDescription : piece.moveDescription,
                          maxLines: footer == null ? 3 : 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.textSecondary,
                            height: 1.25,
                          ),
                        ),
                      ),
                      if (footer != null) ...[
                        const SizedBox(height: 4),
                        footer!,
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 5 sekmeli genişleyen İmparatorluk Yeşimi alt navigasyon barı.
class GameBottomDockItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final Color? accent;

  const GameBottomDockItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.accent,
  });
}

class GameBottomDock extends StatelessWidget {
  final int currentIndex;
  final List<GameBottomDockItem> items;
  final ValueChanged<int> onTap;

  const GameBottomDock({
    super.key,
    required this.currentIndex,
    required this.items,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF154144), Color(0xFF0A2225)],
        ),
        border: Border(
          top: BorderSide(color: AppColors.border.withValues(alpha: 0.7), width: 1.4),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.55),
            blurRadius: 14,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 66,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: List.generate(items.length, (index) {
              final item = items[index];
              final selected = index == currentIndex;
              final accent = item.accent ?? AppColors.gold;

              return Expanded(
                flex: selected ? 16 : 10,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onTap(index),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                    decoration: BoxDecoration(
                      gradient: selected
                          ? const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xFF1F5D61), Color(0xFF113538)],
                            )
                          : null,
                      border: Border(
                        left: index == 0
                            ? BorderSide.none
                            : BorderSide(
                                color: const Color(0xFF07191B).withValues(alpha: 0.8),
                                width: 1.1,
                              ),
                        top: selected
                            ? BorderSide(color: accent, width: 2.2)
                            : BorderSide.none,
                      ),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        if (selected) ...[
                          Positioned(
                            left: 6,
                            child: Icon(Icons.chevron_left,
                                color: accent.withValues(alpha: 0.55), size: 15),
                          ),
                          Positioned(
                            right: 6,
                            child: Icon(Icons.chevron_right,
                                color: accent.withValues(alpha: 0.55), size: 15),
                          ),
                        ],
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedScale(
                              scale: selected ? 1.18 : 1.0,
                              duration: const Duration(milliseconds: 180),
                              child: Icon(
                                selected ? item.activeIcon : item.icon,
                                size: 24,
                                color: selected ? accent : AppColors.textMuted,
                              ),
                            ),
                            if (selected) ...[
                              const SizedBox(height: 3),
                              Text(
                                item.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

/// Rafine kapsül sekme çubuğu.
class GameSegmentedTabs extends StatelessWidget {
  final List<String> tabs;

  const GameSegmentedTabs({super.key, required this.tabs});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.topBar,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.65), width: 1.2),
      ),
      child: TabBar(
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(
          borderRadius: BorderRadius.circular(9),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF0C76B), Color(0xFFC58A29)],
          ),
        ),
        labelColor: const Color(0xFF1A1104),
        unselectedLabelColor: AppColors.textSecondary,
        labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
        tabs: tabs.map((t) => Tab(height: 35, text: t)).toList(),
      ),
    );
  }
}
