import 'package:flutter/material.dart';
import '../l10n/localization_service.dart';
import '../models/piece_library.dart';

Color rarityColor(Rarity r) {
  switch (r) {
    case Rarity.common:
      return const Color(0xFF94A3B8);
    case Rarity.rare:
      return const Color(0xFF38BDF8);
    case Rarity.epic:
      return const Color(0xFFA855F7);
    case Rarity.legendary:
      return const Color(0xFFF59E0B);
    case Rarity.mythic:
      return const Color(0xFFF43F5E);
  }
}

String rarityLabel(Rarity r) {
  switch (r) {
    case Rarity.common:
      return loc('rarity_common');
    case Rarity.rare:
      return loc('rarity_rare');
    case Rarity.epic:
      return loc('rarity_epic');
    case Rarity.legendary:
      return loc('rarity_legendary');
    case Rarity.mythic:
      return loc('rarity_mythic');
  }
}

String roleLabel(CardRole role) {
  switch (role) {
    case CardRole.pawn:
      return loc('role_pawn');
    case CardRole.rook:
      return loc('role_rook');
    case CardRole.knight:
      return loc('role_knight');
    case CardRole.bishop:
      return loc('role_bishop');
    case CardRole.queen:
      return loc('role_queen');
    case CardRole.king:
      return loc('role_king');
  }
}
