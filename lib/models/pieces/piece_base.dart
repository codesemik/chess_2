import '../../l10n/localization_service.dart';

/// Temel taş yapı taşları: enum'lar ve 1-HP satranç modeli [Piece].
/// Her kart tek vuruşta yenir (klasik satranç); stratejik farklılık
/// hareket stilleri ve özel yeteneklerden gelir (seviye/P2W yoktur).

enum Team { white, black }

/// Bir taşın satrançtaki temel hareket deseni.
enum MoveStyle {
  kingStyle,   // Her yöne 1 kare (Şah)
  queenStyle,  // Düz + çapraz, sınırsız (Vezir)
  pawnStyle,   // İleri hareket, çapraz yeme (Piyon)
  rookStyle,   // Düz, sınırsız (Kale)
  bishopStyle, // Çapraz, sınırsız (Fil)
  knightStyle, // L şeklinde sıçrama (At)
}

enum Rarity { common, rare, epic, legendary, mythic }

/// 8x8 satranç dizilişinde bir kartın yerleşebileceği taş rolü.
enum CardRole { pawn, rook, knight, bishop, queen, king }

/// 1-HP gerçek 8x8 satrançta dengeli, tek-kullanımlık ağırlıklı özel yetenekler.
enum SpecialAbility {
  none,
  goblinLeap,        // Goblin: maçta 1 kez At gibi (L) sıçrama (Şah hariç)
  cavalryRush,       // Sipahi: ilk hamlede 3 kare ileri sıçrama
  stoneSkin,         // Maden Muhafızı: maçta 1 kez ilk yenilme girişimini engeller
  blindSpotStrike,   // Gölge Piyonu: maçta 1 kez önündeki taşın üzerinden 2 kare çapraz yeme
  windGlideShield,   // Pegasus: maçta 1 kez taş yiyince komşu dost piyonlara 1 tur kalkan
  fearAura,          // Kabus: maçta 1 kez taş yiyince komşu rakip piyon/at/fili 1 tur dondurur
  crossbowSnipe,     // Okçu İskelet: maçta 1 kez yerinde kalarak 2 kare çaprazdaki düşmanı vurur
  mirrorReflection,  // Büyücü: maçta 1 kez dik/yatay 1 kare boş kareye kayma
  spiritPath,        // Şaman: maçta 1 kez (ölü piyon varsa) çaprazda 90° yön kırar
  quakePush,         // Kaya Golem: maçta 1 kez önündeki rakip şah-dışı taşı 1 kare geri iter
  catapultStrike,    // Mancınık Kulesi: en fazla 2 kare gider; maçta 1 kez 3 kare uzaktan vurur
  barricade,         // Barikat Kalesi: ortogonal bitişik dostları rakip atlardan korur
  shadowSwap,        // Kara Büyücü: maçta 1 kez en fazla 2 kare mesafedeki dost taşla yer değiştirir
  flameLine,         // Ejderha Kraliçe: maçta 1 kez taş yiyince arkasındaki kareyi 1 tur ateşe verir
  timeStep,          // Zaman Lordu: maçta 1 kez At gibi (L) sıçrayabilir
  royalGuard,        // Zırhlı Şah: maçta 1 kez şah altındayken 2 kare güvenli boş kareye sıçrar
  lastStand,         // Savaşçı Kral: maçta 1 kez şah altındayken bitişik (1 kare) tehdidi yok eder
  soulSummon,        // Ölüçağıran Şah: piyon kalmadıysa maçta 1 kez boş bitişik kareye iskelet piyon çağırır
}

class Piece {
  final String id;
  final String nameKey;
  final Team team;
  final MoveStyle moveStyle;
  final String emoji;
  final Rarity rarity;
  final List<CardRole> roles;
  final SpecialAbility ability;

  // --- Maç-içi durum (her yeni maçta sıfırlanır) ---
  bool hasMoved = false;
  int usesRemaining = 1;
  int stoneSkinCharges = 1;
  int shieldTurns = 0;
  int frozenTurns = 0;

  Piece({
    required this.id,
    required this.nameKey,
    required this.team,
    required this.moveStyle,
    required this.emoji,
    this.rarity = Rarity.common,
    this.roles = const [],
    this.ability = SpecialAbility.none,
  });

  String get name => loc(nameKey);

  bool get isKingPiece => roles.contains(CardRole.king);
  bool get isPawnPiece => roles.contains(CardRole.pawn);
  bool get isRookPiece => roles.contains(CardRole.rook);
  bool get isKnightPiece => roles.contains(CardRole.knight);
  bool get isBishopPiece => roles.contains(CardRole.bishop);
  bool get isQueenPiece => roles.contains(CardRole.queen);

  /// Satranç cebirsel notasyonu için standart harf kodu.
  String get notationLetter {
    if (isKingPiece) return 'K';
    if (isQueenPiece) return 'Q';
    if (isRookPiece) return 'R';
    if (isBishopPiece) return 'B';
    if (isKnightPiece) return 'N';
    return '';
  }

  /// Yapay zeka ve materyal sayacı için yaklaşık taş değeri.
  int get materialValue {
    if (isKingPiece) return 20000;
    if (isQueenPiece) return 900;
    if (isRookPiece) return 500;
    if (isBishopPiece) return 330;
    if (isKnightPiece) return 320;
    if (moveStyle == MoveStyle.knightStyle) return 220; // Goblin piyon slotunda
    return 100;
  }

  String get moveDescription {
    switch (moveStyle) {
      case MoveStyle.kingStyle:
        return loc('move_king_style');
      case MoveStyle.queenStyle:
        return loc('move_queen_style');
      case MoveStyle.pawnStyle:
        return loc('move_pawn_style');
      case MoveStyle.rookStyle:
        return loc('move_rook_style');
      case MoveStyle.bishopStyle:
        return loc('move_bishop_style');
      case MoveStyle.knightStyle:
        return loc('move_knight_style');
    }
  }

  bool get hasSpecialAbility => ability != SpecialAbility.none;
  bool get specialUsed => usesRemaining <= 0;
  bool get stoneSkinUsed => stoneSkinCharges <= 0;

  bool get isAbilityDepleted {
    switch (ability) {
      case SpecialAbility.none:
      case SpecialAbility.barricade:
        return false;
      case SpecialAbility.cavalryRush:
        return hasMoved;
      case SpecialAbility.stoneSkin:
        return stoneSkinUsed;
      case SpecialAbility.goblinLeap:
      case SpecialAbility.blindSpotStrike:
      case SpecialAbility.windGlideShield:
      case SpecialAbility.fearAura:
      case SpecialAbility.crossbowSnipe:
      case SpecialAbility.mirrorReflection:
      case SpecialAbility.spiritPath:
      case SpecialAbility.quakePush:
      case SpecialAbility.catapultStrike:
      case SpecialAbility.shadowSwap:
      case SpecialAbility.flameLine:
      case SpecialAbility.timeStep:
      case SpecialAbility.royalGuard:
      case SpecialAbility.lastStand:
      case SpecialAbility.soulSummon:
        return specialUsed;
    }
  }

  void consumeUse() {
    if (usesRemaining > 0) usesRemaining--;
  }

  void consumeStoneSkinCharge() {
    if (stoneSkinCharges > 0) stoneSkinCharges--;
  }

  String get abilityDescription {
    switch (ability) {
      case SpecialAbility.none:
        return '';
      case SpecialAbility.goblinLeap:
        return loc('ability_goblin_leap');
      case SpecialAbility.cavalryRush:
        return loc('ability_cavalry_rush');
      case SpecialAbility.stoneSkin:
        return loc('ability_stone_skin');
      case SpecialAbility.blindSpotStrike:
        return loc('ability_blind_spot');
      case SpecialAbility.windGlideShield:
        return loc('ability_wind_glide');
      case SpecialAbility.fearAura:
        return loc('ability_fear_aura');
      case SpecialAbility.crossbowSnipe:
        return loc('ability_crossbow_snipe');
      case SpecialAbility.mirrorReflection:
        return loc('ability_mirror_reflection');
      case SpecialAbility.spiritPath:
        return loc('ability_spirit_path');
      case SpecialAbility.quakePush:
        return loc('ability_quake_push');
      case SpecialAbility.catapultStrike:
        return loc('ability_catapult_strike');
      case SpecialAbility.barricade:
        return loc('ability_barricade');
      case SpecialAbility.shadowSwap:
        return loc('ability_shadow_swap');
      case SpecialAbility.flameLine:
        return loc('ability_flame_line');
      case SpecialAbility.timeStep:
        return loc('ability_time_step');
      case SpecialAbility.royalGuard:
        return loc('ability_royal_guard');
      case SpecialAbility.lastStand:
        return loc('ability_last_stand');
      case SpecialAbility.soulSummon:
        return loc('ability_soul_summon');
    }
  }

  Piece _instantiate({Team? newTeam, String? newId}) {
    return Piece(
      id: newId ?? id,
      nameKey: nameKey,
      team: newTeam ?? team,
      moveStyle: moveStyle,
      emoji: emoji,
      rarity: rarity,
      roles: roles,
      ability: ability,
    );
  }

  /// Yeni maç başlangıcı için temiz bir kopya oluşturur.
  Piece copyWith({Team? newTeam, String? newId}) {
    final p = _instantiate(newTeam: newTeam, newId: newId);
    p.hasMoved = false;
    p.usesRemaining = 1;
    p.stoneSkinCharges = 1;
    p.shieldTurns = 0;
    p.frozenTurns = 0;
    return p;
  }

  /// Maç-içi mevcut durumu birebir koruyarak klonlar (simülasyon / geri sarma).
  Piece clone() {
    final p = _instantiate();
    p.hasMoved = hasMoved;
    p.usesRemaining = usesRemaining;
    p.stoneSkinCharges = stoneSkinCharges;
    p.shieldTurns = shieldTurns;
    p.frozenTurns = frozenTurns;
    return p;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nameKey': nameKey,
        'team': team.name,
        'moveStyle': moveStyle.name,
        'emoji': emoji,
        'rarity': rarity.name,
        'roles': roles.map((r) => r.name).toList(),
        'ability': ability.name,
        'hasMoved': hasMoved,
        'usesRemaining': usesRemaining,
        'stoneSkinCharges': stoneSkinCharges,
        'shieldTurns': shieldTurns,
        'frozenTurns': frozenTurns,
      };

  factory Piece.fromJson(Map<String, dynamic> json) {
    final p = Piece(
      id: json['id'] as String,
      nameKey: json['nameKey'] as String,
      team: Team.values.byName(json['team'] as String),
      moveStyle: MoveStyle.values.byName(json['moveStyle'] as String),
      emoji: json['emoji'] as String,
      rarity: Rarity.values.byName(json['rarity'] as String? ?? 'common'),
      roles: (json['roles'] as List? ?? [])
          .map((r) => CardRole.values.firstWhere(
                (v) => v.name == r,
                orElse: () => CardRole.pawn,
              ))
          .toList(),
      ability: _parseAbility(json['ability'] as String? ?? 'none'),
    );
    p.hasMoved = json['hasMoved'] as bool? ?? false;
    p.usesRemaining = (json['usesRemaining'] as num?)?.toInt() ?? 1;
    p.stoneSkinCharges = (json['stoneSkinCharges'] as num?)?.toInt() ?? 1;
    p.shieldTurns = (json['shieldTurns'] as num?)?.toInt() ?? 0;
    p.frozenTurns = (json['frozenTurns'] as num?)?.toInt() ?? 0;
    return p;
  }

  static SpecialAbility _parseAbility(String raw) {
    if (raw == 'rewind') return SpecialAbility.timeStep;
    return SpecialAbility.values.firstWhere(
      (a) => a.name == raw,
      orElse: () => SpecialAbility.none,
    );
  }
}
