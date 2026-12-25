import 'package:flutter/material.dart';
import 'collection_service.dart';

class BoardThemeItem {
  final String id;
  final String nameKey;
  final int price;
  final Color lightSquare;
  final Color darkSquare;
  final Color frameColor;
  final Color accentColor;
  final Color lastMoveColor;

  const BoardThemeItem({
    required this.id,
    required this.nameKey,
    required this.price,
    required this.lightSquare,
    required this.darkSquare,
    required this.frameColor,
    required this.accentColor,
    required this.lastMoveColor,
  });
}

class ProfileFrameItem {
  final String id;
  final String nameKey;
  final int price;
  final List<Color> gradientColors;

  const ProfileFrameItem({
    required this.id,
    required this.nameKey,
    required this.price,
    required this.gradientColors,
  });
}

/// Mağazada satılan kozmetik tahta temaları ve profil çerçevelerini yönetir.
class CosmeticService extends ChangeNotifier {
  CosmeticService._internal();
  static final CosmeticService instance = CosmeticService._internal();

  static const List<BoardThemeItem> boardThemes = [
    BoardThemeItem(
      id: 'obsidian_temple',
      nameKey: 'theme_obsidian',
      price: 0,
      lightSquare: Color(0xFFECE6D4),
      darkSquare: Color(0xFF2F6F68),
      frameColor: Color(0xFF0B2729),
      accentColor: Color(0xFFE5B552),
      lastMoveColor: Color(0x66E5B552),
    ),
    BoardThemeItem(
      id: 'royal_walnut',
      nameKey: 'theme_walnut',
      price: 300,
      lightSquare: Color(0xFFD9C39E),
      darkSquare: Color(0xFF7A5638),
      frameColor: Color(0xFF3E2918),
      accentColor: Color(0xFFF3C969),
      lastMoveColor: Color(0x66F59E0B),
    ),
    BoardThemeItem(
      id: 'frost_citadel',
      nameKey: 'theme_frost',
      price: 500,
      lightSquare: Color(0xFF7B9AB8),
      darkSquare: Color(0xFF28415E),
      frameColor: Color(0xFF132235),
      accentColor: Color(0xFF7DD3FC),
      lastMoveColor: Color(0x6638BDF8),
    ),
    BoardThemeItem(
      id: 'lava_arena',
      nameKey: 'theme_lava',
      price: 750,
      lightSquare: Color(0xFF6B4844),
      darkSquare: Color(0xFF2C1919),
      frameColor: Color(0xFF1A0D0E),
      accentColor: Color(0xFFFF6B35),
      lastMoveColor: Color(0x66FF6B35),
    ),
  ];

  static const List<ProfileFrameItem> profileFrames = [
    ProfileFrameItem(
      id: 'frame_steel',
      nameKey: 'frame_steel',
      price: 0,
      gradientColors: [Color(0xFF64748B), Color(0xFF334155)],
    ),
    ProfileFrameItem(
      id: 'frame_arcane',
      nameKey: 'frame_arcane',
      price: 250,
      gradientColors: [Color(0xFFA78BFA), Color(0xFF6366F1)],
    ),
    ProfileFrameItem(
      id: 'frame_royal_gold',
      nameKey: 'frame_royal_gold',
      price: 500,
      gradientColors: [Color(0xFFFDE68A), Color(0xFFD97706)],
    ),
    ProfileFrameItem(
      id: 'frame_mythic_flame',
      nameKey: 'frame_mythic_flame',
      price: 900,
      gradientColors: [Color(0xFFFB7185), Color(0xFFFF6B35), Color(0xFFFACC15)],
    ),
  ];

  final Set<String> _ownedBoards = {'obsidian_temple'};
  final Set<String> _ownedFrames = {'frame_steel'};
  String selectedBoardId = 'obsidian_temple';
  String selectedFrameId = 'frame_steel';

  BoardThemeItem get activeBoard => boardThemes.firstWhere(
        (b) => b.id == selectedBoardId,
        orElse: () => boardThemes.first,
      );

  ProfileFrameItem get activeFrame => profileFrames.firstWhere(
        (f) => f.id == selectedFrameId,
        orElse: () => profileFrames.first,
      );

  bool ownsBoard(String id) => _ownedBoards.contains(id);
  bool ownsFrame(String id) => _ownedFrames.contains(id);

  bool buyBoard(BoardThemeItem item) {
    if (ownsBoard(item.id)) {
      selectBoard(item.id);
      return true;
    }
    if (!CollectionService.instance.spendGold(item.price)) return false;
    _ownedBoards.add(item.id);
    selectedBoardId = item.id;
    notifyListeners();
    return true;
  }

  void selectBoard(String id) {
    if (!ownsBoard(id)) return;
    selectedBoardId = id;
    notifyListeners();
  }

  bool buyFrame(ProfileFrameItem item) {
    if (ownsFrame(item.id)) {
      selectFrame(item.id);
      return true;
    }
    if (!CollectionService.instance.spendGold(item.price)) return false;
    _ownedFrames.add(item.id);
    selectedFrameId = item.id;
    notifyListeners();
    return true;
  }

  void selectFrame(String id) {
    if (!ownsFrame(id)) return;
    selectedFrameId = id;
    notifyListeners();
  }

  Map<String, dynamic> toJson() => {
        'ownedBoards': _ownedBoards.toList(),
        'ownedFrames': _ownedFrames.toList(),
        'selectedBoardId': selectedBoardId,
        'selectedFrameId': selectedFrameId,
      };

  void restoreFromJson(Map<String, dynamic> json) {
    final ob = json['ownedBoards'];
    if (ob is List && ob.isNotEmpty) {
      _ownedBoards
        ..clear()
        ..add('obsidian_temple')
        ..addAll(ob.map((e) => e.toString()));
    }
    final of = json['ownedFrames'];
    if (of is List && of.isNotEmpty) {
      _ownedFrames
        ..clear()
        ..add('frame_steel')
        ..addAll(of.map((e) => e.toString()));
    }
    final sb = json['selectedBoardId'] as String?;
    if (sb != null && _ownedBoards.contains(sb)) selectedBoardId = sb;
    final sf = json['selectedFrameId'] as String?;
    if (sf != null && _ownedFrames.contains(sf)) selectedFrameId = sf;
  }

  @visibleForTesting
  void resetForTest() {
    _ownedBoards
      ..clear()
      ..add('obsidian_temple');
    _ownedFrames
      ..clear()
      ..add('frame_steel');
    selectedBoardId = 'obsidian_temple';
    selectedFrameId = 'frame_steel';
  }
}
