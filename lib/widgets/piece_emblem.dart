import 'package:flutter/material.dart';
import '../models/piece_library.dart';
import '../utils/rarity_utils.dart';

/// AAA mobil satranç taşı: 3D ışıklandırmalı metalik kaide, parlak üst vurgu,
/// yüksek kontrastlı oyulmuş satranç silueti, nadirlik aura halkası ve
/// kalkan / donma / yetenek kristal rozetleri.
class PieceEmblem extends StatelessWidget {
  final Piece piece;
  final double size;
  final bool showStatusBadges;
  final bool showRarityRim;

  const PieceEmblem({
    super.key,
    required this.piece,
    this.size = 38,
    this.showStatusBadges = true,
    this.showRarityRim = true,
  });

  @override
  Widget build(BuildContext context) {
    final isWhite = piece.team == Team.white;
    final rColor = rarityColor(piece.rarity);
    final isSpecial = piece.hasSpecialAbility;
    final hasActiveAbility = isSpecial && !piece.isAbilityDepleted;

    // Klasik taşlar: sade dairesel madalyon.
    // Özel kartlar: köşeli kalkan/kare-yuvarlatılmış rozet + belirgin nadirlik çerçevesi
    // (tahtada ilk bakışta klasik taşlardan net biçimde ayrılır).
    final tokenRadius = BorderRadius.circular(size * (isSpecial ? 0.24 : 0.50));

    final outerRim = showRarityRim && isSpecial
        ? (hasActiveAbility ? rColor : const Color(0xFF64748B))
        : (isWhite ? const Color(0xFFD6B472) : const Color(0xFF567478));

    final pedestalColors = isWhite
        ? (hasActiveAbility
            ? [const Color(0xFFFFFDF7), Color.lerp(const Color(0xFFF3E2BA), rColor, 0.22)!, const Color(0xFFC9A660)]
            : const [Color(0xFFFFFDF7), Color(0xFFF0E4C8), Color(0xFFC5A872)])
        : (hasActiveAbility
            ? [Color.lerp(const Color(0xFF283A44), rColor, 0.28)!, const Color(0xFF142429), const Color(0xFF071114)]
            : const [Color(0xFF263B40), Color(0xFF132226), Color(0xFF081214)]);

    final glyphTop = isWhite ? const Color(0xFF3A2A12) : const Color(0xFFFFFFFF);
    final glyphBottom = isWhite ? const Color(0xFF160E05) : const Color(0xFFD4E6E3);
    final glyphStroke = isWhite ? const Color(0xFFE7C57C) : const Color(0xFF061012);
    final accentColor = hasActiveAbility
        ? rColor
        : (isWhite ? const Color(0xFFB57B1C) : const Color(0xFF7FA6A4));

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          // 1) Zemin gölgesi
          Positioned(
            bottom: -size * 0.04,
            child: Container(
              width: size * 0.86,
              height: size * 0.30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.52),
                    blurRadius: size * 0.16,
                  ),
                ],
              ),
            ),
          ),

          // 2) Kalkan veya Donma enerji halkası
          if (showStatusBadges && piece.shieldTurns > 0)
            Container(
              width: size * 1.10,
              height: size * 1.10,
              decoration: BoxDecoration(
                borderRadius: tokenRadius,
                border: Border.all(color: const Color(0xFF38BDF8), width: 2.3),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF38BDF8).withValues(alpha: 0.55),
                    blurRadius: 9,
                  ),
                ],
              ),
            ),
          if (showStatusBadges && piece.frozenTurns > 0)
            Container(
              width: size * 1.10,
              height: size * 1.10,
              decoration: BoxDecoration(
                borderRadius: tokenRadius,
                color: const Color(0xFF67E8F9).withValues(alpha: 0.24),
                border: Border.all(color: const Color(0xFF67E8F9), width: 2.2),
              ),
            ),

          // 3) Taş gövdesi (Klasik: daire · Özel kart: belirgin yuvarlatılmış kalkan)
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              borderRadius: tokenRadius,
              gradient: RadialGradient(
                center: const Alignment(-0.30, -0.35),
                radius: 0.95,
                colors: pedestalColors,
                stops: const [0.0, 0.58, 1.0],
              ),
              border: Border.all(
                color: outerRim,
                width: hasActiveAbility
                    ? (size >= 34 ? 2.6 : 1.9)
                    : (size >= 34 ? 1.8 : 1.3),
              ),
              boxShadow: [
                if (hasActiveAbility)
                  BoxShadow(
                    color: rColor.withValues(alpha: 0.52),
                    blurRadius: size * 0.30,
                    spreadRadius: 0.5,
                  ),
              ],
            ),
            child: ClipRRect(
              borderRadius: tokenRadius,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Üst sol hafif ışık yansıması
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white.withValues(alpha: isWhite ? 0.50 : 0.20),
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.24),
                        ],
                        stops: const [0.0, 0.45, 1.0],
                      ),
                    ),
                  ),
                  // Oyulmuş satranç silueti
                  CustomPaint(
                    painter: _SculptedPiecePainter(
                      moveStyle: piece.moveStyle,
                      ability: piece.ability,
                      topColor: glyphTop,
                      bottomColor: glyphBottom,
                      strokeColor: glyphStroke,
                      accentColor: accentColor,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 4) Durum ve özel yetenek rozetleri
          if (showStatusBadges && piece.shieldTurns > 0)
            Positioned(
              left: -3,
              top: -3,
              child: _JewelBadge(
                icon: Icons.shield,
                color: const Color(0xFF38BDF8),
                size: size * 0.38,
              ),
            ),
          if (showStatusBadges && piece.frozenTurns > 0)
            Positioned(
              left: -3,
              bottom: -3,
              child: _JewelBadge(
                icon: Icons.ac_unit,
                color: const Color(0xFF67E8F9),
                size: size * 0.38,
              ),
            ),
          if (showStatusBadges && isSpecial)
            Positioned(
              right: -3,
              top: -3,
              child: _JewelBadge(
                icon: hasActiveAbility ? _abilityIcon(piece.ability) : Icons.check,
                color: hasActiveAbility ? rColor : const Color(0xFF7B8E92),
                size: size * 0.40,
              ),
            ),
        ],
      ),
    );
  }

  IconData _abilityIcon(SpecialAbility ability) {
    switch (ability) {
      case SpecialAbility.goblinLeap:
        return Icons.turn_slight_right;
      case SpecialAbility.cavalryRush:
        return Icons.fast_forward;
      case SpecialAbility.stoneSkin:
        return Icons.security;
      case SpecialAbility.blindSpotStrike:
        return Icons.visibility_off;
      case SpecialAbility.windGlideShield:
        return Icons.air;
      case SpecialAbility.fearAura:
        return Icons.ac_unit;
      case SpecialAbility.crossbowSnipe:
        return Icons.gps_fixed;
      case SpecialAbility.mirrorReflection:
        return Icons.flip;
      case SpecialAbility.spiritPath:
        return Icons.turn_sharp_right;
      case SpecialAbility.quakePush:
        return Icons.waves;
      case SpecialAbility.catapultStrike:
        return Icons.my_location;
      case SpecialAbility.barricade:
        return Icons.view_module;
      case SpecialAbility.shadowSwap:
        return Icons.swap_horiz;
      case SpecialAbility.flameLine:
        return Icons.local_fire_department;
      case SpecialAbility.timeStep:
        return Icons.hourglass_bottom;
      case SpecialAbility.royalGuard:
        return Icons.shield;
      case SpecialAbility.lastStand:
        return Icons.flash_on;
      case SpecialAbility.soulSummon:
        return Icons.auto_awesome;
      case SpecialAbility.none:
        return Icons.circle;
    }
  }
}

class _JewelBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;

  const _JewelBadge({
    required this.icon,
    required this.color,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final box = size.clamp(12.0, 19.0);
    return Container(
      width: box,
      height: box,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.3, -0.3),
          colors: [const Color(0xFF1F2740), const Color(0xFF090C14)],
        ),
        border: Border.all(color: color, width: 1.2),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.55), blurRadius: 4),
        ],
      ),
      child: Icon(icon, size: box * 0.62, color: color),
    );
  }
}

class _SculptedPiecePainter extends CustomPainter {
  final MoveStyle moveStyle;
  final SpecialAbility ability;
  final Color topColor;
  final Color bottomColor;
  final Color strokeColor;
  final Color accentColor;

  const _SculptedPiecePainter({
    required this.moveStyle,
    required this.ability,
    required this.topColor,
    required this.bottomColor,
    required this.strokeColor,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Rect.fromLTWH(0, 0, w, h);

    final fill = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [topColor, bottomColor],
      ).createShader(rect)
      ..style = PaintingStyle.fill;

    final outline = Paint()
      ..color = strokeColor.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.032).clamp(0.8, 1.8)
      ..strokeJoin = StrokeJoin.round;

    final accent = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.048).clamp(1.1, 2.2)
      ..strokeCap = StrokeCap.round;

    final path = _buildSilhouette(w, h);
    canvas.drawPath(path, fill);
    canvas.drawPath(path, outline);

    // Kaide tabanı
    final base = RRect.fromRectAndRadius(
      Rect.fromLTRB(w * 0.25, h * 0.73, w * 0.75, h * 0.81),
      Radius.circular(w * 0.04),
    );
    canvas.drawRRect(base, fill);
    canvas.drawRRect(base, outline);

    // Taş sınıfı detay vurgusu
    switch (moveStyle) {
      case MoveStyle.kingStyle:
        canvas.drawLine(Offset(w * 0.37, h * 0.56), Offset(w * 0.63, h * 0.56), accent);
        break;
      case MoveStyle.queenStyle:
        canvas.drawLine(Offset(w * 0.35, h * 0.64), Offset(w * 0.65, h * 0.64), accent);
        break;
      case MoveStyle.bishopStyle:
        canvas.drawLine(Offset(w * 0.44, h * 0.40), Offset(w * 0.58, h * 0.50), accent);
        break;
      case MoveStyle.knightStyle:
        canvas.drawCircle(
          Offset(w * 0.43, h * 0.35),
          w * 0.038,
          Paint()..color = accentColor,
        );
        break;
      case MoveStyle.rookStyle:
      case MoveStyle.pawnStyle:
        if (ability != SpecialAbility.none) {
          canvas.drawLine(Offset(w * 0.38, h * 0.58), Offset(w * 0.62, h * 0.58), accent);
        }
        break;
    }
  }

  Path _buildSilhouette(double w, double h) {
    switch (moveStyle) {
      case MoveStyle.pawnStyle:
        return Path()
          ..addOval(Rect.fromCircle(center: Offset(w * 0.5, h * 0.33), radius: w * 0.135))
          ..moveTo(w * 0.36, h * 0.48)
          ..quadraticBezierTo(w * 0.5, h * 0.43, w * 0.64, h * 0.48)
          ..quadraticBezierTo(w * 0.62, h * 0.62, w * 0.69, h * 0.73)
          ..lineTo(w * 0.31, h * 0.73)
          ..quadraticBezierTo(w * 0.38, h * 0.62, w * 0.36, h * 0.48)
          ..close();
      case MoveStyle.rookStyle:
        return Path()
          ..moveTo(w * 0.27, h * 0.24)
          ..lineTo(w * 0.37, h * 0.24)
          ..lineTo(w * 0.37, h * 0.33)
          ..lineTo(w * 0.45, h * 0.33)
          ..lineTo(w * 0.45, h * 0.24)
          ..lineTo(w * 0.55, h * 0.24)
          ..lineTo(w * 0.55, h * 0.33)
          ..lineTo(w * 0.63, h * 0.33)
          ..lineTo(w * 0.63, h * 0.24)
          ..lineTo(w * 0.73, h * 0.24)
          ..lineTo(w * 0.73, h * 0.42)
          ..lineTo(w * 0.64, h * 0.47)
          ..lineTo(w * 0.68, h * 0.73)
          ..lineTo(w * 0.32, h * 0.73)
          ..lineTo(w * 0.36, h * 0.47)
          ..lineTo(w * 0.27, h * 0.42)
          ..close();
      case MoveStyle.knightStyle:
        return Path()
          ..moveTo(w * 0.31, h * 0.73)
          ..quadraticBezierTo(w * 0.33, h * 0.56, w * 0.37, h * 0.49)
          ..lineTo(w * 0.25, h * 0.45)
          ..lineTo(w * 0.34, h * 0.29)
          ..lineTo(w * 0.43, h * 0.20)
          ..lineTo(w * 0.55, h * 0.24)
          ..quadraticBezierTo(w * 0.74, h * 0.33, w * 0.71, h * 0.56)
          ..lineTo(w * 0.69, h * 0.73)
          ..close();
      case MoveStyle.bishopStyle:
        return Path()
          ..addOval(Rect.fromCircle(center: Offset(w * 0.5, h * 0.22), radius: w * 0.055))
          ..moveTo(w * 0.5, h * 0.27)
          ..quadraticBezierTo(w * 0.72, h * 0.42, w * 0.62, h * 0.60)
          ..lineTo(w * 0.68, h * 0.73)
          ..lineTo(w * 0.32, h * 0.73)
          ..lineTo(w * 0.38, h * 0.60)
          ..quadraticBezierTo(w * 0.28, h * 0.42, w * 0.5, h * 0.27)
          ..close();
      case MoveStyle.queenStyle:
        return Path()
          ..addOval(Rect.fromCircle(center: Offset(w * 0.24, h * 0.32), radius: w * 0.042))
          ..addOval(Rect.fromCircle(center: Offset(w * 0.41, h * 0.25), radius: w * 0.045))
          ..addOval(Rect.fromCircle(center: Offset(w * 0.59, h * 0.25), radius: w * 0.045))
          ..addOval(Rect.fromCircle(center: Offset(w * 0.76, h * 0.32), radius: w * 0.042))
          ..moveTo(w * 0.25, h * 0.36)
          ..lineTo(w * 0.36, h * 0.54)
          ..lineTo(w * 0.41, h * 0.29)
          ..lineTo(w * 0.50, h * 0.52)
          ..lineTo(w * 0.59, h * 0.29)
          ..lineTo(w * 0.64, h * 0.54)
          ..lineTo(w * 0.75, h * 0.36)
          ..lineTo(w * 0.68, h * 0.73)
          ..lineTo(w * 0.32, h * 0.73)
          ..close();
      case MoveStyle.kingStyle:
        return Path()
          ..addRect(Rect.fromCenter(center: Offset(w * 0.5, h * 0.24), width: w * 0.065, height: h * 0.16))
          ..addRect(Rect.fromCenter(center: Offset(w * 0.5, h * 0.22), width: w * 0.17, height: h * 0.058))
          ..moveTo(w * 0.28, h * 0.41)
          ..quadraticBezierTo(w * 0.5, h * 0.30, w * 0.72, h * 0.41)
          ..lineTo(w * 0.67, h * 0.73)
          ..lineTo(w * 0.33, h * 0.73)
          ..close();
    }
  }

  @override
  bool shouldRepaint(covariant _SculptedPiecePainter oldDelegate) =>
      oldDelegate.moveStyle != moveStyle ||
      oldDelegate.ability != ability ||
      oldDelegate.topColor != topColor ||
      oldDelegate.accentColor != accentColor;
}
