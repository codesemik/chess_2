import '../models/piece_library.dart';

class Point {
  final int row;
  final int col;
  const Point(this.row, this.col);

  @override
  bool operator ==(Object other) =>
      other is Point && other.row == row && other.col == col;

  @override
  int get hashCode => row * 31 + col;

  /// Satranç cebirsel koordinatı (ör: row=7, col=4 -> 'e1').
  String get algebraic {
    const files = 'abcdefgh';
    final file = (col >= 0 && col < 8) ? files[col] : '?';
    final rank = 8 - row;
    return '$file$rank';
  }

  @override
  String toString() => 'Point($row, $col)';
}

enum GameEndReason {
  checkmate,
  stalemate,
  insufficientMaterial,
  fiftyMoveRule,
  threefoldRepetition,
  kingCaptured,
  resigned,
  timeout,
  opponentDisconnected,
}

class ScenarioPlacement {
  final Piece piece;
  final Team team;
  final int row;
  final int col;
  const ScenarioPlacement(this.piece, this.team, this.row, this.col);
}

class _Snapshot {
  final List<List<Piece?>> grid;
  final Team currentTurn;
  final Team? winner;
  final bool isDraw;
  final GameEndReason? endReason;
  final Point? enPassantTarget;
  final int halfMoveClock;
  final Map<Team, int> deadPawnCount;
  final Map<Point, int> firedSquares;
  final Point? lastMoveFrom;
  final Point? lastMoveTo;
  final String? lastAbilityEvent;
  final List<Piece> capturedWhite;
  final List<Piece> capturedBlack;
  final List<String> moveHistory;
  final Map<String, int> positionCounts;

  _Snapshot({
    required this.grid,
    required this.currentTurn,
    required this.winner,
    required this.isDraw,
    required this.endReason,
    required this.enPassantTarget,
    required this.halfMoveClock,
    required this.deadPawnCount,
    required this.firedSquares,
    required this.lastMoveFrom,
    required this.lastMoveTo,
    required this.lastAbilityEvent,
    required this.capturedWhite,
    required this.capturedBlack,
    required this.moveHistory,
    required this.positionCounts,
  });
}

/// Gerçek 8x8 satranç motoru (1-HP tek vuruşta yeme + tam satranç kuralları:
/// Şah, Mat, Pat, Rok, Geçerken Alma, Terfi, 50 hamle / 3 tekrar / yetersiz
/// materyal beraberliği + 17 özel kart yeteneği).
class BoardController {
  static const int rows = 8;
  static const int cols = 8;

  List<List<Piece?>> grid = List.generate(
    rows,
    (_) => List<Piece?>.filled(cols, null),
  );

  Team currentTurn = Team.white;
  Team? winner;
  bool isDraw = false;
  GameEndReason? endReason;
  bool lastMoveWasCheck = false;

  /// Kart Test Odası / bulmaca kurulumu için: true iken sıra kilidi ve
  /// şah güvenliği filtresi gevşetilir.
  bool sandboxMode = false;

  /// Geçerken alma (en passant) hedef karesi.
  Point? enPassantTarget;

  /// 50 hamle kuralı sayacı (100 yarı-hamlede beraberlik).
  int halfMoveClock = 0;

  /// Son hamle vurgusu için başlangıç/bitiş kareleri.
  Point? lastMoveFrom;
  Point? lastMoveTo;

  /// Son hamlede bir özel kart yeteneği tetiklendiyse kısa Türkçe/İngilizce özet.
  String? lastAbilityEvent;

  /// Yenilen taşlar (UI'da gösterilir).
  final List<Piece> capturedWhite = [];
  final List<Piece> capturedBlack = [];

  /// Cebirsel hamle notasyonu geçmişi (ör. ['e4', 'e5', 'Nf3', ...]).
  final List<String> moveHistory = [];

  /// Şaman (Ruh Yolu) için takım başına kaybedilen piyon sayısı.
  final Map<Team, int> deadPawnCount = {Team.white: 0, Team.black: 0};

  /// Ejderha Kraliçe (Alev Hattı) için ateşteki kareler (kare -> kalan tur).
  final Map<Point, int> firedSquares = {};

  /// 3 kez konum tekrarı takibi.
  final Map<String, int> _positionCounts = {};

  /// Zaman Lordu (Geri Sarma) ve ağ rollback'i için hamle geçmişi.
  final List<_Snapshot> _history = [];

  bool get hasHistory => _history.isNotEmpty;
  bool get isGameOver => winner != null || isDraw;

  bool _inBounds(int r, int c) => r >= 0 && r < rows && c >= 0 && c < cols;
  bool isSquareOnFire(int row, int col) => firedSquares.containsKey(Point(row, col));

  /// Standart 8x8 satranç tahtasını iki oyuncunun 16'şar taşlık dizilimiyle kurar.
  void initBoard({
    required List<Piece> whiteBackRank,
    required List<Piece> whitePawns,
    required List<Piece> blackBackRank,
    required List<Piece> blackPawns,
  }) {
    assert(whiteBackRank.length == cols);
    assert(whitePawns.length == cols);
    assert(blackBackRank.length == cols);
    assert(blackPawns.length == cols);

    _clearState();
    sandboxMode = false;

    for (int c = 0; c < cols; c++) {
      grid[0][c] = blackBackRank[c].copyWith(newTeam: Team.black, newId: 'b_back_$c');
      grid[1][c] = blackPawns[c].copyWith(newTeam: Team.black, newId: 'b_pawn_$c');
      grid[6][c] = whitePawns[c].copyWith(newTeam: Team.white, newId: 'w_pawn_$c');
      grid[7][c] = whiteBackRank[c].copyWith(newTeam: Team.white, newId: 'w_back_$c');
    }

    _recordPositionHash();
  }

  /// Klasik (tüm standart taşlarla) 8x8 tahtayı kurar.
  void initClassicBoard() {
    final back = [
      PieceLibrary.rookBasic,
      PieceLibrary.knightBasic,
      PieceLibrary.bishopBasic,
      PieceLibrary.queen,
      PieceLibrary.king,
      PieceLibrary.bishopBasic,
      PieceLibrary.knightBasic,
      PieceLibrary.rookBasic,
    ];
    final pawns = List.filled(8, PieceLibrary.pawn);
    initBoard(
      whiteBackRank: back,
      whitePawns: pawns,
      blackBackRank: back,
      blackPawns: pawns,
    );
  }

  void _clearState() {
    grid = List.generate(rows, (_) => List<Piece?>.filled(cols, null));
    currentTurn = Team.white;
    winner = null;
    isDraw = false;
    endReason = null;
    lastMoveWasCheck = false;
    enPassantTarget = null;
    halfMoveClock = 0;
    lastMoveFrom = null;
    lastMoveTo = null;
    lastAbilityEvent = null;
    capturedWhite.clear();
    capturedBlack.clear();
    moveHistory.clear();
    deadPawnCount[Team.white] = 0;
    deadPawnCount[Team.black] = 0;
    firedSquares.clear();
    _positionCounts.clear();
    _history.clear();
  }

  /// Test Odası, bulmacalar ve birim testleri için özel tahta kurulumu.
  void loadScenario(
    List<ScenarioPlacement> placements, {
    Map<Team, int>? presetDeadPawns,
    Team startingTurn = Team.white,
    bool sandbox = true,
  }) {
    _clearState();
    currentTurn = startingTurn;
    sandboxMode = sandbox;

    for (final p in placements) {
      grid[p.row][p.col] = p.piece.copyWith(
        newTeam: p.team,
        newId: '${p.piece.id}_s_${p.row}_${p.col}',
      );
    }
    if (presetDeadPawns != null) {
      deadPawnCount.addAll(presetDeadPawns);
    }
    lastMoveWasCheck = isTeamInCheck(currentTurn);
    _recordPositionHash();
  }

  /// Derin kopya oluşturur (AI araması ve şah güvenliği simülasyonu için).
  BoardController cloneBoard() {
    final copy = BoardController();
    copy.grid = grid.map((row) => row.map((p) => p?.clone()).toList()).toList();
    copy.currentTurn = currentTurn;
    copy.winner = winner;
    copy.isDraw = isDraw;
    copy.endReason = endReason;
    copy.lastMoveWasCheck = lastMoveWasCheck;
    copy.sandboxMode = sandboxMode;
    copy.enPassantTarget = enPassantTarget;
    copy.halfMoveClock = halfMoveClock;
    copy.lastMoveFrom = lastMoveFrom;
    copy.lastMoveTo = lastMoveTo;
    copy.lastAbilityEvent = lastAbilityEvent;
    copy.deadPawnCount
      ..clear()
      ..addAll(deadPawnCount);
    copy.firedSquares
      ..clear()
      ..addAll(firedSquares);
    copy._positionCounts.addAll(_positionCounts);
    return copy;
  }

  // ---------------------------------------------------------------------
  // HAREKET ÜRETİMİ (ham hamleler + şah güvenliği filtresi)
  // ---------------------------------------------------------------------

  static const List<Point> _kingOffsets = [
    Point(-1, -1), Point(-1, 0), Point(-1, 1),
    Point(0, -1), Point(0, 1),
    Point(1, -1), Point(1, 0), Point(1, 1),
  ];

  static const List<Point> _knightOffsets = [
    Point(-2, -1), Point(-2, 1), Point(-1, -2), Point(-1, 2),
    Point(1, -2), Point(1, 2), Point(2, -1), Point(2, 1),
  ];

  static const List<Point> _rookDirs = [
    Point(-1, 0), Point(1, 0), Point(0, -1), Point(0, 1),
  ];

  static const List<Point> _bishopDirs = [
    Point(-1, -1), Point(-1, 1), Point(1, -1), Point(1, 1),
  ];

  static const List<Point> _mainDiag = [Point(-1, -1), Point(1, 1)];
  static const List<Point> _antiDiag = [Point(-1, 1), Point(1, -1)];

  /// Bir taşın şah güvenliği filtresi OLMADAN ürettiği tüm sözde-yasal kareler.
  /// [includeKingSpecials] false iken sonsuz özyinelemeyi önlemek için rok ve
  /// şah-altında özel yetenekler hariç tutulur (tehdit kontrolü için).
  List<Point> rawMovesFor(
    int row,
    int col, {
    bool includeKingSpecials = true,
  }) {
    final piece = grid[row][col];
    if (piece == null) return [];
    if (piece.frozenTurns > 0) return [];

    final moves = <Point>[];
    switch (piece.moveStyle) {
      case MoveStyle.kingStyle:
        moves.addAll(_stepMoves(row, col, piece, _kingOffsets));
        if (includeKingSpecials) {
          moves.addAll(_castlingMoves(row, col, piece));
          if (piece.ability == SpecialAbility.royalGuard &&
              !piece.specialUsed &&
              isTeamInCheck(piece.team)) {
            moves.addAll(_royalGuardMoves(row, col));
          }
          if (piece.ability == SpecialAbility.lastStand &&
              !piece.specialUsed &&
              isTeamInCheck(piece.team)) {
            moves.addAll(_lastStandTargets(row, col, piece));
          }
        }
        break;
      case MoveStyle.knightStyle:
        moves.addAll(_knightMoves(row, col, piece));
        break;
      case MoveStyle.rookStyle:
        if (piece.ability == SpecialAbility.catapultStrike) {
          moves.addAll(_slidingMoves(row, col, piece, _rookDirs, maxRange: 2));
          if (!piece.specialUsed) {
            moves.addAll(_catapultTargets(row, col, piece));
          }
        } else {
          moves.addAll(_slidingMoves(row, col, piece, _rookDirs));
        }
        break;
      case MoveStyle.bishopStyle:
        moves.addAll(_slidingMoves(row, col, piece, _bishopDirs));
        if (piece.ability == SpecialAbility.crossbowSnipe && !piece.specialUsed) {
          moves.addAll(_crossbowTargets(row, col, piece));
        }
        if (piece.ability == SpecialAbility.mirrorReflection && !piece.specialUsed) {
          moves.addAll(_mirrorMoves(row, col));
        }
        if (piece.ability == SpecialAbility.spiritPath &&
            !piece.specialUsed &&
            (deadPawnCount[piece.team] ?? 0) > 0) {
          moves.addAll(_shamanBentMoves(row, col, piece));
        }
        break;
      case MoveStyle.queenStyle:
        moves.addAll(_slidingMoves(row, col, piece, [..._rookDirs, ..._bishopDirs]));
        if (piece.ability == SpecialAbility.shadowSwap && !piece.specialUsed) {
          moves.addAll(_shadowSwapTargets(row, col, piece));
        }
        if (piece.ability == SpecialAbility.timeStep && !piece.specialUsed) {
          moves.addAll(_bonusKnightMoves(row, col, piece));
        }
        break;
      case MoveStyle.pawnStyle:
        moves.addAll(_pawnMoves(row, col, piece));
        break;
    }

    // Ateşteki karelere hiçbir taş giremez (uzaktan atış/takas hariç tutulmaz,
    // hedef kare ateşteyse o kare zaten boştur).
    final unique = <Point>{};
    for (final m in moves) {
      if (!firedSquares.containsKey(m)) {
        unique.add(m);
      }
    }
    return unique.toList();
  }

  /// Gerçek satranç kurallarına göre OYNANABİLİR yasal hamleler:
  /// - Sıra kontrolü (sandboxMode hariç)
  /// - Kendi şahını tehdit altında bırakan hamleler kesinlikle elenir
  ///   (tahtada kendi şahı varsa ve sandboxMode kapalıysa).
  List<Point> legalMovesFor(int row, int col) {
    final piece = grid[row][col];
    if (piece == null) return [];
    if (!sandboxMode && piece.team != currentTurn) return [];
    if (isGameOver) return [];

    final candidates = rawMovesFor(row, col, includeKingSpecials: true);
    if (sandboxMode || _findKing(piece.team) == null) {
      return candidates;
    }

    final legal = <Point>[];
    for (final target in candidates) {
      final sim = cloneBoard();
      sim.sandboxMode = true;
      sim._applyMoveInternal(row, col, target.row, target.col, recordMeta: false);
      if (!sim.isTeamInCheck(piece.team)) {
        legal.add(target);
      }
    }
    return legal;
  }

  /// Seçili taşın yasal hamlelerinden hangilerinin doğrudan bir ÖZEL YETENEK
  /// hamlesi olduğunu döndürür (tahtada farklı renkte/ikonla vurgulamak için).
  Set<Point> specialMovesFor(int row, int col) {
    final piece = grid[row][col];
    if (piece == null || !piece.hasSpecialAbility || piece.isAbilityDepleted) {
      return const {};
    }
    final legal = legalMovesFor(row, col);
    final result = <Point>{};
    for (final m in legal) {
      final dr = (m.row - row).abs();
      final dc = (m.col - col).abs();
      final target = grid[m.row][m.col];
      switch (piece.ability) {
        case SpecialAbility.goblinLeap:
        case SpecialAbility.timeStep:
          if ((dr == 2 && dc == 1) || (dr == 1 && dc == 2)) result.add(m);
          break;
        case SpecialAbility.cavalryRush:
          if (dr == 3 && dc == 0) result.add(m);
          break;
        case SpecialAbility.blindSpotStrike:
          if (dr == 2 && dc == 2) result.add(m);
          break;
        case SpecialAbility.crossbowSnipe:
          if (dr == 2 && dc == 2 && target != null && target.team != piece.team && !target.isKingPiece) {
            result.add(m);
          }
          break;
        case SpecialAbility.mirrorReflection:
          if ((dr == 1 && dc == 0) || (dr == 0 && dc == 1)) result.add(m);
          break;
        case SpecialAbility.spiritPath:
          if (dr != dc) result.add(m);
          break;
        case SpecialAbility.catapultStrike:
          if ((dr == 3 && dc == 0) || (dr == 0 && dc == 3)) result.add(m);
          break;
        case SpecialAbility.shadowSwap:
          if (target != null && target.team == piece.team) result.add(m);
          break;
        case SpecialAbility.royalGuard:
          if (isTeamInCheck(piece.team) && (dr == 2 || dc == 2)) result.add(m);
          break;
        case SpecialAbility.lastStand:
          if (isTeamInCheck(piece.team) &&
              dr <= 1 &&
              dc <= 1 &&
              target != null &&
              target.team != piece.team &&
              !target.isKingPiece) {
            result.add(m);
          }
          break;
        case SpecialAbility.soulSummon:
          if (_pawnAliveCount(piece.team) == 0 && target == null && dr <= 1 && dc <= 1) {
            result.add(m);
          }
          break;
        default:
          break;
      }
    }
    return result;
  }

  /// Verilen takımın en az bir yasal hamlesi var mı? (Mat/Pat tespiti)
  bool hasAnyLegalMove(Team team) {
    final savedTurn = currentTurn;
    final savedSandbox = sandboxMode;
    currentTurn = team;
    sandboxMode = false;
    try {
      for (int r = 0; r < rows; r++) {
        for (int c = 0; c < cols; c++) {
          final p = grid[r][c];
          if (p != null && p.team == team) {
            if (legalMovesFor(r, c).isNotEmpty) return true;
          }
        }
      }
      return false;
    } finally {
      currentTurn = savedTurn;
      sandboxMode = savedSandbox;
    }
  }

  /// Hamle bir piyon terfisi gerektiriyor mu? (UI'da terfi seçici göstermek için)
  bool needsPromotion(int fromRow, int fromCol, int toRow, int toCol) {
    final piece = grid[fromRow][fromCol];
    if (piece == null || !piece.isPawnPiece) return false;
    final promoRow = piece.team == Team.white ? 0 : rows - 1;
    if (toRow != promoRow) return false;
    // Maden Muhafızı / kalkanlı hedefe vuruşta piyon yer değiştiremez ama
    // normal durumda terfi penceresi açılır.
    final target = grid[toRow][toCol];
    if (target != null && target.team == piece.team) return false;
    return legalMovesFor(fromRow, fromCol).contains(Point(toRow, toCol));
  }

  List<Point> _stepMoves(int row, int col, Piece piece, List<Point> offsets) {
    final result = <Point>[];
    for (final o in offsets) {
      final r = row + o.row;
      final c = col + o.col;
      if (!_inBounds(r, c)) continue;
      final target = grid[r][c];
      if (target == null || target.team != piece.team) {
        result.add(Point(r, c));
      }
    }
    return result;
  }

  List<Point> _castlingMoves(int row, int col, Piece king) {
    if (king.hasMoved || !king.isKingPiece) return const [];
    final homeRow = king.team == Team.white ? 7 : 0;
    if (row != homeRow || col != 4) return const [];
    if (isTeamInCheck(king.team)) return const [];

    final opponent = king.team == Team.white ? Team.black : Team.white;
    final result = <Point>[];

    // Kısa rok (O-O): e -> g, h-kalesi -> f
    final kingRook = grid[homeRow][7];
    if (kingRook != null &&
        kingRook.team == king.team &&
        kingRook.isRookPiece &&
        kingRook.ability != SpecialAbility.catapultStrike &&
        !kingRook.hasMoved &&
        kingRook.frozenTurns == 0) {
      if (grid[homeRow][5] == null &&
          grid[homeRow][6] == null &&
          !isSquareOnFire(homeRow, 5) &&
          !isSquareOnFire(homeRow, 6) &&
          !isSquareAttackedBy(homeRow, 5, opponent) &&
          !isSquareAttackedBy(homeRow, 6, opponent)) {
        result.add(Point(homeRow, 6));
      }
    }

    // Uzun rok (O-O-O): e -> c, a-kalesi -> d
    final queenRook = grid[homeRow][0];
    if (queenRook != null &&
        queenRook.team == king.team &&
        queenRook.isRookPiece &&
        queenRook.ability != SpecialAbility.catapultStrike &&
        !queenRook.hasMoved &&
        queenRook.frozenTurns == 0) {
      if (grid[homeRow][1] == null &&
          grid[homeRow][2] == null &&
          grid[homeRow][3] == null &&
          !isSquareOnFire(homeRow, 2) &&
          !isSquareOnFire(homeRow, 3) &&
          !isSquareAttackedBy(homeRow, 3, opponent) &&
          !isSquareAttackedBy(homeRow, 2, opponent)) {
        result.add(Point(homeRow, 2));
      }
    }
    return result;
  }

  /// Zırhlı Şah: Kraliyet Siperi — şah altındayken 2 kare düz/çapraz boş kareye sıçrama.
  List<Point> _royalGuardMoves(int row, int col) {
    final result = <Point>[];
    for (final o in _kingOffsets) {
      final r = row + o.row * 2;
      final c = col + o.col * 2;
      if (_inBounds(r, c) && grid[r][c] == null && !isSquareOnFire(r, c)) {
        result.add(Point(r, c));
      }
    }
    return result;
  }

  /// Savaşçı Kral: Son Direniş — şah altındayken bitişiğindeki (1 kare) tehdit
  /// eden şah-dışı rakip taşı yerinden kıpırdamadan yok eder (maçta 1 kez).
  List<Point> _lastStandTargets(int row, int col, Piece king) {
    final result = <Point>[];
    final kingPos = Point(row, col);
    for (final o in _kingOffsets) {
      final r = row + o.row;
      final c = col + o.col;
      if (!_inBounds(r, c)) continue;
      final target = grid[r][c];
      if (target != null &&
          target.team != king.team &&
          !target.isKingPiece &&
          rawMovesFor(r, c, includeKingSpecials: false).contains(kingPos)) {
        result.add(Point(r, c));
      }
    }
    return result;
  }

  /// Goblin & Zaman Lordu için 1x L sıçraması (Şah'a doğrudan sürpriz atış yapmaz).
  List<Point> _bonusKnightMoves(int row, int col, Piece piece) {
    final base = _knightMoves(row, col, piece);
    return base.where((p) {
      final target = grid[p.row][p.col];
      return target == null || !target.isKingPiece;
    }).toList();
  }

  List<Point> _knightMoves(int row, int col, Piece piece) {
    final base = _stepMoves(row, col, piece, _knightOffsets);
    return base.where((p) {
      final target = grid[p.row][p.col];
      if (target == null || target.team == piece.team) return true;
      return !_isProtectedByBarricade(p, target.team);
    }).toList();
  }

  bool _isProtectedByBarricade(Point square, Team protectedTeam) {
    for (final d in _rookDirs) {
      final r = square.row + d.row;
      final c = square.col + d.col;
      if (!_inBounds(r, c)) continue;
      final p = grid[r][c];
      if (p != null && p.team == protectedTeam && p.ability == SpecialAbility.barricade) {
        return true;
      }
    }
    return false;
  }

  List<Point> _slidingMoves(
    int row,
    int col,
    Piece piece,
    List<Point> dirs, {
    int maxRange = 8,
  }) {
    final result = <Point>[];
    for (final d in dirs) {
      int r = row + d.row;
      int c = col + d.col;
      int steps = 0;
      while (_inBounds(r, c) && steps < maxRange) {
        if (isSquareOnFire(r, c)) break;
        final target = grid[r][c];
        if (target == null) {
          result.add(Point(r, c));
        } else {
          if (target.team != piece.team) result.add(Point(r, c));
          break;
        }
        r += d.row;
        c += d.col;
        steps++;
      }
    }
    return result;
  }

  /// Mancınık Kulesi: maçta 1 kez düz hatta tam 3 kare uzaktaki şah-dışı düşmanı vurur.
  List<Point> _catapultTargets(int row, int col, Piece piece) {
    final result = <Point>[];
    for (final d in _rookDirs) {
      final r = row + d.row * 3;
      final c = col + d.col * 3;
      if (!_inBounds(r, c)) continue;
      final target = grid[r][c];
      if (target != null && target.team != piece.team && !target.isKingPiece) {
        result.add(Point(r, c));
      }
    }
    return result;
  }

  /// Okçu İskelet: maçta 1 kez yerinde kalarak tam 2 kare çaprazdaki şah-dışı düşmanı vurur.
  List<Point> _crossbowTargets(int row, int col, Piece piece) {
    final result = <Point>[];
    for (final d in _bishopDirs) {
      final r = row + d.row * 2;
      final c = col + d.col * 2;
      if (!_inBounds(r, c)) continue;
      final target = grid[r][c];
      if (target != null && target.team != piece.team && !target.isKingPiece) {
        result.add(Point(r, c));
      }
    }
    return result;
  }

  /// Büyücü: Ayna Yansıması (boş ortogonal 1 kare kayma).
  List<Point> _mirrorMoves(int row, int col) {
    final result = <Point>[];
    for (final d in _rookDirs) {
      final r = row + d.row;
      final c = col + d.col;
      if (_inBounds(r, c) && grid[r][c] == null) {
        result.add(Point(r, c));
      }
    }
    return result;
  }

  /// Kara Büyücü: Gölge Takası — maçta 1 kez en fazla 2 kare mesafedeki şah-dışı dost taşla yer değiştirme.
  List<Point> _shadowSwapTargets(int row, int col, Piece piece) {
    final result = <Point>[];
    for (int r = row - 2; r <= row + 2; r++) {
      for (int c = col - 2; c <= col + 2; c++) {
        if (!_inBounds(r, c) || (r == row && c == col)) continue;
        final ally = grid[r][c];
        if (ally != null && ally.team == piece.team && !ally.isKingPiece) {
          result.add(Point(r, c));
        }
      }
    }
    return result;
  }

  /// Şaman: Ruh Yolu — maçta 1 kez (ölü dost piyon varsa) çapraz hattında 90° yön kırar (Şah hariç).
  List<Point> _shamanBentMoves(int row, int col, Piece piece) {
    final result = <Point>[];
    for (final d1 in _bishopDirs) {
      int r = row + d1.row;
      int c = col + d1.col;
      final bendDirs = _mainDiag.contains(d1) ? _antiDiag : _mainDiag;
      while (_inBounds(r, c) && grid[r][c] == null && !isSquareOnFire(r, c)) {
        for (final d2 in bendDirs) {
          int r2 = r + d2.row;
          int c2 = c + d2.col;
          while (_inBounds(r2, c2)) {
            if (isSquareOnFire(r2, c2)) break;
            final target = grid[r2][c2];
            if (target == null) {
              result.add(Point(r2, c2));
            } else {
              if (target.team != piece.team && !target.isKingPiece) {
                result.add(Point(r2, c2));
              }
              break;
            }
            r2 += d2.row;
            c2 += d2.col;
          }
        }
        r += d1.row;
        c += d1.col;
      }
    }
    return result;
  }

  List<Point> _pawnMoves(int row, int col, Piece piece) {
    final result = <Point>[];
    final forward = piece.team == Team.white ? -1 : 1;
    final startRow = piece.team == Team.white ? 6 : 1;

    final oneStepR = row + forward;
    if (_inBounds(oneStepR, col) && grid[oneStepR][col] == null && !isSquareOnFire(oneStepR, col)) {
      result.add(Point(oneStepR, col));

      final twoStepR = row + forward * 2;
      if (row == startRow &&
          _inBounds(twoStepR, col) &&
          grid[twoStepR][col] == null &&
          !isSquareOnFire(twoStepR, col)) {
        result.add(Point(twoStepR, col));

        if (piece.ability == SpecialAbility.cavalryRush) {
          final threeStepR = row + forward * 3;
          if (_inBounds(threeStepR, col) &&
              grid[threeStepR][col] == null &&
              !isSquareOnFire(threeStepR, col)) {
            result.add(Point(threeStepR, col));
          }
        }
      }
    }

    for (final dc in [-1, 1]) {
      final r = row + forward;
      final c = col + dc;
      if (_inBounds(r, c)) {
        final target = grid[r][c];
        if (target != null && target.team != piece.team) {
          result.add(Point(r, c));
        } else if (enPassantTarget != null &&
            enPassantTarget!.row == r &&
            enPassantTarget!.col == c) {
          result.add(Point(r, c));
        }
      }

      if (piece.ability == SpecialAbility.blindSpotStrike && !piece.specialUsed) {
        final r2 = row + forward * 2;
        final c2 = col + dc * 2;
        if (_inBounds(r2, c2)) {
          final target2 = grid[r2][c2];
          if (target2 != null && target2.team != piece.team && !target2.isKingPiece) {
            result.add(Point(r2, c2));
          }
        }
      }
    }
    if (piece.ability == SpecialAbility.goblinLeap && !piece.specialUsed) {
      result.addAll(_bonusKnightMoves(row, col, piece));
    }
    return result;
  }

  // ---------------------------------------------------------------------
  // ŞAH VE TEHDİT KONTROLLERİ
  // ---------------------------------------------------------------------

  Point? _findKing(Team team) {
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final p = grid[r][c];
        if (p != null && p.isKingPiece && p.team == team) {
          return Point(r, c);
        }
      }
    }
    return null;
  }

  bool isSquareAttackedBy(int row, int col, Team attackerTeam) {
    final target = Point(row, col);
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final p = grid[r][c];
        if (p == null || p.team != attackerTeam || p.frozenTurns > 0) continue;
        // Piyonların saldırı kareleri düz ilerleme değil, sadece çaprazdır.
        if (p.moveStyle == MoveStyle.pawnStyle) {
          final forward = p.team == Team.white ? -1 : 1;
          for (final dc in [-1, 1]) {
            if (r + forward == row && c + dc == col) return true;
          }
          continue;
        }
        // Kara Büyücü'nün dost takası bir saldırı değildir.
        final moves = rawMovesFor(r, c, includeKingSpecials: false);
        for (final m in moves) {
          if (m == target) {
            // Eğer shadowSwap hedefi kendi taşıysa (burada hedef düşman/boş) sayma.
            final occ = grid[m.row][m.col];
            if (occ != null && occ.team == attackerTeam) continue;
            return true;
          }
        }
      }
    }
    return false;
  }

  bool isTeamInCheck(Team team) {
    final kingPos = _findKing(team);
    if (kingPos == null) return false;
    final enemy = team == Team.white ? Team.black : Team.white;
    return isSquareAttackedBy(kingPos.row, kingPos.col, enemy);
  }

  int _pawnAliveCount(Team team) {
    int count = 0;
    for (final row in grid) {
      for (final p in row) {
        if (p != null && p.team == team && p.isPawnPiece) count++;
      }
    }
    return count;
  }

  // ---------------------------------------------------------------------
  // HAMLE UYGULAMA
  // ---------------------------------------------------------------------

  /// Bir hamleyi oynar. Yalnızca [legalMovesFor] içindeki yasal hamleler kabul
  /// edilir. Piyon terfisinde [promoteTo] (örn. Vezir/Kale/Fil/At şablonu)
  /// verilebilir; verilmezse Vezir'e terfi eder.
  bool movePiece(
    int fromRow,
    int fromCol,
    int toRow,
    int toCol, {
    Piece? promoteTo,
  }) {
    if (isGameOver) return false;
    final source = grid[fromRow][fromCol];
    if (source == null) return false;
    if (!sandboxMode && source.team != currentTurn) return false;

    final legal = legalMovesFor(fromRow, fromCol);
    if (!legal.contains(Point(toRow, toCol))) return false;

    _pushSnapshot();
    _applyMoveInternal(
      fromRow,
      fromCol,
      toRow,
      toCol,
      promoteTo: promoteTo,
      recordMeta: true,
    );
    return true;
  }

  void _applyMoveInternal(
    int fromRow,
    int fromCol,
    int toRow,
    int toCol, {
    Piece? promoteTo,
    required bool recordMeta,
  }) {
    final source = grid[fromRow][fromCol]!;
    final target = grid[toRow][toCol];
    final freshShieldIds = <String>{};
    final freshFrozenIds = <String>{};
    final freshFirePoints = <Point>{};

    final prevEnPassant = enPassantTarget;
    enPassantTarget = null;
    if (recordMeta) lastAbilityEvent = null;

    bool wasCapture = false;
    bool wasPawnMove = source.moveStyle == MoveStyle.pawnStyle;
    String? specialNotation;

    // 1) Ölüçağıran Şah: Ruh Çağırma
    if (source.isKingPiece &&
        source.ability == SpecialAbility.soulSummon &&
        !source.specialUsed &&
        target == null &&
        (toRow - fromRow).abs() <= 1 &&
        (toCol - fromCol).abs() <= 1 &&
        _pawnAliveCount(source.team) == 0) {
      grid[toRow][toCol] = Piece(
        id: '${source.id}_summon_${toRow}_$toCol',
        nameKey: 'piece_pawn',
        team: source.team,
        moveStyle: MoveStyle.pawnStyle,
        emoji: source.team == Team.white ? '💀' : '☠️',
        roles: const [CardRole.pawn],
      )..hasMoved = true;
      source.consumeUse();
      if (recordMeta) lastAbilityEvent = '${source.name}: İskelet Piyon çağırdı (1x)';
      specialNotation = 'K+${Point(toRow, toCol).algebraic}';
      _finalizeTurn(
        fromRow: fromRow,
        fromCol: fromCol,
        toRow: toRow,
        toCol: toCol,
        source: source,
        wasCapture: false,
        wasPawnMove: true,
        customNotation: specialNotation,
        recordMeta: recordMeta,
      );
      return;
    }

    // 2) Zırhlı Şah: Kraliyet Siperi (2 kare acil kaçış sıçraması)
    if (source.isKingPiece &&
        source.ability == SpecialAbility.royalGuard &&
        !source.specialUsed &&
        target == null &&
        ((toRow - fromRow).abs() == 2 || (toCol - fromCol).abs() == 2) &&
        !(fromRow == toRow && (toCol - fromCol).abs() == 2 && !source.hasMoved && fromCol == 4 && !isTeamInCheck(source.team))) {
      grid[toRow][toCol] = source;
      grid[fromRow][fromCol] = null;
      source.hasMoved = true;
      source.consumeUse();
      if (recordMeta) lastAbilityEvent = '${source.name}: Kraliyet Siperi ile kaçtı (1x)';
      specialNotation = 'K⚡${Point(toRow, toCol).algebraic}';
      _finalizeTurn(
        fromRow: fromRow,
        fromCol: fromCol,
        toRow: toRow,
        toCol: toCol,
        source: source,
        wasCapture: false,
        wasPawnMove: false,
        customNotation: specialNotation,
        recordMeta: recordMeta,
      );
      return;
    }

    // 3) Savaşçı Kral: Son Direniş (şah altındayken bitişik 1 karedeki tehdidi yerinden yok etme)
    if (source.isKingPiece &&
        source.ability == SpecialAbility.lastStand &&
        !source.specialUsed &&
        isTeamInCheck(source.team) &&
        target != null &&
        target.team != source.team &&
        !target.isKingPiece &&
        (toRow - fromRow).abs() <= 1 &&
        (toCol - fromCol).abs() <= 1 &&
        rawMovesFor(toRow, toCol, includeKingSpecials: false).contains(Point(fromRow, fromCol))) {
      wasCapture = _capturePiece(
        source,
        target,
        fromRow,
        fromCol,
        toRow,
        toCol,
        relocateAttacker: false,
        freshFirePoints: freshFirePoints,
        recordMeta: recordMeta,
      );
      source.consumeUse();
      if (recordMeta) lastAbilityEvent = '${source.name}: Son Direniş ile tehdidi yok etti (1x)';
      specialNotation = 'K⚔${Point(toRow, toCol).algebraic}';
      _finalizeTurn(
        fromRow: fromRow,
        fromCol: fromCol,
        toRow: toRow,
        toCol: toCol,
        source: source,
        wasCapture: wasCapture,
        wasPawnMove: false,
        customNotation: specialNotation,
        freshFirePoints: freshFirePoints,
        recordMeta: recordMeta,
      );
      return;
    }

    // 4) Rok (Castling): Şah 2 kare yatay gider
    if (source.isKingPiece &&
        !source.hasMoved &&
        fromRow == toRow &&
        (toCol - fromCol).abs() == 2) {
      final isKingSide = toCol > fromCol;
      final rookFromCol = isKingSide ? 7 : 0;
      final rookToCol = isKingSide ? 5 : 3;
      final rook = grid[fromRow][rookFromCol];

      grid[toRow][toCol] = source;
      grid[fromRow][fromCol] = null;
      source.hasMoved = true;

      if (rook != null) {
        grid[fromRow][rookToCol] = rook;
        grid[fromRow][rookFromCol] = null;
        rook.hasMoved = true;
      }

      specialNotation = isKingSide ? 'O-O' : 'O-O-O';
      _finalizeTurn(
        fromRow: fromRow,
        fromCol: fromCol,
        toRow: toRow,
        toCol: toCol,
        source: source,
        wasCapture: false,
        wasPawnMove: false,
        customNotation: specialNotation,
        recordMeta: recordMeta,
      );
      return;
    }

    // 5) Kara Büyücü: Gölge Takası (dost taşla yer değiştirme)
    if (source.ability == SpecialAbility.shadowSwap &&
        !source.specialUsed &&
        target != null &&
        target.team == source.team &&
        !target.isKingPiece) {
      grid[toRow][toCol] = source;
      grid[fromRow][fromCol] = target;
      source.hasMoved = true;
      target.hasMoved = true;
      source.consumeUse();
      if (recordMeta) lastAbilityEvent = '${source.name}: Gölge Takası ile yer değiştirdi (1x)';
      specialNotation = 'Q⇄${Point(toRow, toCol).algebraic}';
      _finalizeTurn(
        fromRow: fromRow,
        fromCol: fromCol,
        toRow: toRow,
        toCol: toCol,
        source: source,
        wasCapture: false,
        wasPawnMove: false,
        customNotation: specialNotation,
        recordMeta: recordMeta,
      );
      return;
    }

    // 6) Mancınık Kulesi: Uzak Atış (tam 3 kare düz uzaktan, maçta 1 kez, yerinde kalır)
    if (source.ability == SpecialAbility.catapultStrike &&
        !source.specialUsed &&
        target != null &&
        target.team != source.team &&
        ((toRow - fromRow).abs() == 3 || (toCol - fromCol).abs() == 3)) {
      wasCapture = _capturePiece(
        source,
        target,
        fromRow,
        fromCol,
        toRow,
        toCol,
        relocateAttacker: false,
        freshFirePoints: freshFirePoints,
        recordMeta: recordMeta,
      );
      source.consumeUse();
      if (recordMeta && lastAbilityEvent == null) {
        lastAbilityEvent = '${source.name}: Uzak Atış (1x) kullandı!';
      }
      _finalizeTurn(
        fromRow: fromRow,
        fromCol: fromCol,
        toRow: toRow,
        toCol: toCol,
        source: source,
        wasCapture: wasCapture,
        wasPawnMove: false,
        freshFirePoints: freshFirePoints,
        recordMeta: recordMeta,
      );
      return;
    }

    // 7) Okçu İskelet: Çapraz Atış (tam 2 kare çapraz uzaktan, maçta 1 kez, yerinde kalır)
    if (source.ability == SpecialAbility.crossbowSnipe &&
        !source.specialUsed &&
        target != null &&
        target.team != source.team &&
        (toRow - fromRow).abs() == 2 &&
        (toCol - fromCol).abs() == 2) {
      wasCapture = _capturePiece(
        source,
        target,
        fromRow,
        fromCol,
        toRow,
        toCol,
        relocateAttacker: false,
        freshFirePoints: freshFirePoints,
        recordMeta: recordMeta,
      );
      source.consumeUse();
      if (recordMeta && lastAbilityEvent == null) {
        lastAbilityEvent = '${source.name}: Çapraz Atış (1x) kullandı!';
      }
      _finalizeTurn(
        fromRow: fromRow,
        fromCol: fromCol,
        toRow: toRow,
        toCol: toCol,
        source: source,
        wasCapture: wasCapture,
        wasPawnMove: false,
        freshFirePoints: freshFirePoints,
        recordMeta: recordMeta,
      );
      return;
    }

    // 8) Büyücü: Ayna Yansıması (ortogonal 1 kare kayma)
    if (source.ability == SpecialAbility.mirrorReflection &&
        !source.specialUsed &&
        target == null &&
        ((fromRow == toRow && (fromCol - toCol).abs() == 1) ||
            (fromCol == toCol && (fromRow - toRow).abs() == 1))) {
      grid[toRow][toCol] = source;
      grid[fromRow][fromCol] = null;
      source.hasMoved = true;
      source.consumeUse();
      if (recordMeta) lastAbilityEvent = '${source.name}: Ayna Yansıması ile renk değiştirdi (1x)';
      _finalizeTurn(
        fromRow: fromRow,
        fromCol: fromCol,
        toRow: toRow,
        toCol: toCol,
        source: source,
        wasCapture: false,
        wasPawnMove: false,
        recordMeta: recordMeta,
      );
      return;
    }

    // 9) Geçerken Alma (En Passant)
    if (source.moveStyle == MoveStyle.pawnStyle &&
        target == null &&
        prevEnPassant != null &&
        toRow == prevEnPassant.row &&
        toCol == prevEnPassant.col) {
      final capturedPawn = grid[fromRow][toCol];
      if (capturedPawn != null && capturedPawn.team != source.team) {
        final absorbed = _tryDefendCapture(capturedPawn, recordMeta: recordMeta);
        if (!absorbed) {
          grid[fromRow][toCol] = null;
          _recordCapturedPiece(capturedPawn);
          grid[toRow][toCol] = source;
          grid[fromRow][fromCol] = null;
          source.hasMoved = true;
          wasCapture = true;
        }
      }
    } else if (target != null && target.team != source.team) {
      // 10) Normal Yeme (1-HP tek vuruşta yeme)
      wasCapture = _capturePiece(
        source,
        target,
        fromRow,
        fromCol,
        toRow,
        toCol,
        relocateAttacker: true,
        freshFirePoints: freshFirePoints,
        recordMeta: recordMeta,
      );
    } else if (target == null) {
      // 11) Normal Boş Kare Hareketi
      grid[toRow][toCol] = source;
      grid[fromRow][fromCol] = null;
      source.hasMoved = true;

      // Piyon 2+ kare ileri gittiyse geçerken alma hedefini ayarla
      if (source.moveStyle == MoveStyle.pawnStyle &&
          fromCol == toCol &&
          (toRow - fromRow).abs() >= 2) {
        final step = (toRow - fromRow).sign;
        enPassantTarget = Point(fromRow + step, fromCol);
        if (source.ability == SpecialAbility.cavalryRush &&
            (toRow - fromRow).abs() == 3 &&
            recordMeta) {
          lastAbilityEvent = '${source.name}: 3 kare Süvari Hücumu!';
        }
      }
    }

    // 11b) Tek kullanımlık hareket yeteneklerinin tüketimi
    final drAbs = (toRow - fromRow).abs();
    final dcAbs = (toCol - fromCol).abs();
    if (source.ability == SpecialAbility.goblinLeap &&
        !source.specialUsed &&
        ((drAbs == 2 && dcAbs == 1) || (drAbs == 1 && dcAbs == 2))) {
      source.consumeUse();
      if (recordMeta && lastAbilityEvent == null) {
        lastAbilityEvent = '${source.name}: At sıçraması (1x) kullandı!';
      }
    } else if (source.ability == SpecialAbility.timeStep &&
        !source.specialUsed &&
        ((drAbs == 2 && dcAbs == 1) || (drAbs == 1 && dcAbs == 2))) {
      source.consumeUse();
      if (recordMeta && lastAbilityEvent == null) {
        lastAbilityEvent = '${source.name}: Zaman Adımı (1x) kullandı!';
      }
    } else if (source.ability == SpecialAbility.blindSpotStrike &&
        !source.specialUsed &&
        drAbs == 2 &&
        dcAbs == 2) {
      source.consumeUse();
      if (recordMeta && lastAbilityEvent == null) {
        lastAbilityEvent = '${source.name}: Kör Nokta (1x) kullandı!';
      }
    } else if (source.ability == SpecialAbility.spiritPath &&
        !source.specialUsed &&
        drAbs != dcAbs) {
      source.consumeUse();
      if (recordMeta && lastAbilityEvent == null) {
        lastAbilityEvent = '${source.name}: Ruh Yolu ile yön kırdı (1x)!';
      }
    }

    // 12) Kaya Golem: Sarsıntı İtişi (maçta 1 kez, önündeki rakip şah-dışı taşı 1 kare geri iter)
    if (grid[toRow][toCol] == source &&
        source.ability == SpecialAbility.quakePush &&
        !source.specialUsed) {
      _applyQuakePush(source, fromRow, fromCol, toRow, toCol, recordMeta: recordMeta);
    }

    // 13) Piyon Terfisi
    final promotedLetter = _maybePromote(toRow, toCol, promoteTo: promoteTo);

    // 14) At tarzı yeme auraları (Pegasus kalkan / Kabus dondurma — maçta 1 kez, taş yiyince)
    if (wasCapture &&
        grid[toRow][toCol] == source &&
        source.moveStyle == MoveStyle.knightStyle &&
        !source.specialUsed) {
      _applyKnightAuraEffects(
        source,
        toRow,
        toCol,
        freshShieldIds: freshShieldIds,
        freshFrozenIds: freshFrozenIds,
        recordMeta: recordMeta,
      );
    }

    _finalizeTurn(
      fromRow: fromRow,
      fromCol: fromCol,
      toRow: toRow,
      toCol: toCol,
      source: source,
      wasCapture: wasCapture,
      wasPawnMove: wasPawnMove,
      promotedLetter: promotedLetter,
      freshShieldIds: freshShieldIds,
      freshFrozenIds: freshFrozenIds,
      freshFirePoints: freshFirePoints,
      recordMeta: recordMeta,
    );
  }

  bool _tryDefendCapture(Piece target, {required bool recordMeta}) {
    if (target.shieldTurns > 0) {
      target.shieldTurns--;
      if (recordMeta) lastAbilityEvent = '${target.name}: Kalkan saldırıyı engelledi!';
      return true;
    }
    if (target.ability == SpecialAbility.stoneSkin && !target.stoneSkinUsed) {
      target.consumeStoneSkinCharge();
      if (recordMeta) lastAbilityEvent = '${target.name}: Taş Deri saldırıyı engelledi (1x)!';
      return true;
    }
    return false;
  }

  bool _capturePiece(
    Piece attacker,
    Piece target,
    int fromRow,
    int fromCol,
    int toRow,
    int toCol, {
    required bool relocateAttacker,
    Set<Point>? freshFirePoints,
    required bool recordMeta,
  }) {
    if (_tryDefendCapture(target, recordMeta: recordMeta)) {
      return false; // Kalkan veya Taş Deri vuruşu engelledi
    }

    _recordCapturedPiece(target);
    if (target.isKingPiece) {
      winner = attacker.team;
      endReason = GameEndReason.kingCaptured;
    }

    if (relocateAttacker) {
      grid[toRow][toCol] = attacker;
      grid[fromRow][fromCol] = null;
      attacker.hasMoved = true;
      _applyFlameLine(
        attacker,
        fromRow,
        fromCol,
        toRow,
        toCol,
        freshFirePoints,
        recordMeta: recordMeta,
      );
    } else {
      grid[toRow][toCol] = null;
    }
    return true;
  }

  void _recordCapturedPiece(Piece target) {
    if (target.isPawnPiece) {
      deadPawnCount[target.team] = (deadPawnCount[target.team] ?? 0) + 1;
    }
    if (target.team == Team.white) {
      capturedWhite.add(target);
    } else {
      capturedBlack.add(target);
    }
  }

  void _applyQuakePush(
    Piece golem,
    int fromRow,
    int fromCol,
    int toRow,
    int toCol, {
    required bool recordMeta,
  }) {
    final dr = (toRow - fromRow).sign;
    final dc = (toCol - fromCol).sign;
    final adjR = toRow + dr;
    final adjC = toCol + dc;
    final pushR = adjR + dr;
    final pushC = adjC + dc;
    if (!_inBounds(adjR, adjC) || !_inBounds(pushR, pushC)) return;
    final victim = grid[adjR][adjC];
    if (victim == null || victim.team == golem.team || victim.isKingPiece) return;
    if (grid[pushR][pushC] != null || isSquareOnFire(pushR, pushC)) return;
    grid[pushR][pushC] = victim;
    grid[adjR][adjC] = null;
    victim.hasMoved = true;
    golem.consumeUse();
    if (recordMeta) lastAbilityEvent = '${golem.name}: Sarsıntı İtişi rakibi 1 kare itti (1x)!';
  }

  void _applyFlameLine(
    Piece attacker,
    int fromRow,
    int fromCol,
    int toRow,
    int toCol,
    Set<Point>? freshFirePoints, {
    required bool recordMeta,
  }) {
    if (attacker.ability != SpecialAbility.flameLine || attacker.specialUsed) return;
    final dirRow = (toRow - fromRow).sign;
    final dirCol = (toCol - fromCol).sign;
    final fireR = toRow + dirRow;
    final fireC = toCol + dirCol;
    if (_inBounds(fireR, fireC) && grid[fireR][fireC] == null) {
      final pt = Point(fireR, fireC);
      firedSquares[pt] = 1;
      freshFirePoints?.add(pt);
      attacker.consumeUse();
      if (recordMeta) {
        lastAbilityEvent = '${attacker.name}: ${pt.algebraic} karesini 1 tur ateşe verdi (1x)!';
      }
    }
  }

  void _applyKnightAuraEffects(
    Piece mover,
    int landRow,
    int landCol, {
    Set<String>? freshShieldIds,
    Set<String>? freshFrozenIds,
    required bool recordMeta,
  }) {
    if (mover.ability != SpecialAbility.windGlideShield &&
        mover.ability != SpecialAbility.fearAura) {
      return;
    }
    bool triggered = false;
    for (int dr = -1; dr <= 1; dr++) {
      for (int dc = -1; dc <= 1; dc++) {
        if (dr == 0 && dc == 0) continue;
        final r = landRow + dr;
        final c = landCol + dc;
        if (!_inBounds(r, c)) continue;
        final p = grid[r][c];
        if (p == null) continue;

        if (mover.ability == SpecialAbility.windGlideShield &&
            p.team == mover.team &&
            p.isPawnPiece) {
          p.shieldTurns = 1;
          freshShieldIds?.add(p.id);
          triggered = true;
        } else if (mover.ability == SpecialAbility.fearAura &&
            p.team != mover.team &&
            (p.isPawnPiece ||
                p.moveStyle == MoveStyle.knightStyle ||
                p.moveStyle == MoveStyle.bishopStyle)) {
          p.frozenTurns = 1;
          freshFrozenIds?.add(p.id);
          triggered = true;
        }
      }
    }
    if (triggered) {
      mover.consumeUse();
      if (recordMeta) {
        lastAbilityEvent = mover.ability == SpecialAbility.windGlideShield
            ? '${mover.name}: Komşu dost piyonlara 1 tur kalkan verdi (1x)!'
            : '${mover.name}: Komşu rakip taşları 1 tur dondurdu (1x)!';
      }
    }
  }

  String? _maybePromote(int row, int col, {Piece? promoteTo}) {
    final piece = grid[row][col];
    if (piece == null || !piece.isPawnPiece) return null;
    final promotionRow = piece.team == Team.white ? 0 : rows - 1;
    if (row != promotionRow) return null;

    final template = promoteTo ?? PieceLibrary.queen;
    final promoted = template.copyWith(
      newTeam: piece.team,
      newId: '${piece.id}_promo_${moveHistory.length}',
    )..hasMoved = true;

    grid[row][col] = promoted;
    return promoted.notationLetter.isEmpty ? 'Q' : promoted.notationLetter;
  }

  void _finalizeTurn({
    required int fromRow,
    required int fromCol,
    required int toRow,
    required int toCol,
    required Piece source,
    required bool wasCapture,
    required bool wasPawnMove,
    String? promotedLetter,
    String? customNotation,
    Set<String> freshShieldIds = const {},
    Set<String> freshFrozenIds = const {},
    Set<Point> freshFirePoints = const {},
    required bool recordMeta,
  }) {
    if (recordMeta) {
      lastMoveFrom = Point(fromRow, fromCol);
      lastMoveTo = Point(toRow, toCol);
    }

    halfMoveClock = (wasCapture || wasPawnMove) ? 0 : halfMoveClock + 1;

    if (winner == null) {
      if (!sandboxMode) {
        currentTurn = currentTurn == Team.white ? Team.black : Team.white;
      }
      _tickStatuses(
        skipShieldIds: freshShieldIds,
        skipFrozenIds: freshFrozenIds,
        skipFirePoints: freshFirePoints,
      );
      lastMoveWasCheck = isTeamInCheck(currentTurn);

      if (recordMeta && !sandboxMode) {
        _evaluateEndConditions();
      }
    } else {
      lastMoveWasCheck = false;
    }

    if (recordMeta) {
      final notation = customNotation ??
          _buildNotation(
            source: source,
            fromCol: fromCol,
            toRow: toRow,
            toCol: toCol,
            wasCapture: wasCapture,
            promotedLetter: promotedLetter,
          );
      moveHistory.add(notation);
    }
  }

  String _buildNotation({
    required Piece source,
    required int fromCol,
    required int toRow,
    required int toCol,
    required bool wasCapture,
    String? promotedLetter,
  }) {
    const files = 'abcdefgh';
    final dest = Point(toRow, toCol).algebraic;
    final prefix = source.notationLetter.isEmpty
        ? (wasCapture ? files[fromCol] : '')
        : source.notationLetter;
    final cap = wasCapture ? 'x' : '';
    final promo = promotedLetter != null ? '=$promotedLetter' : '';
    final suffix = (endReason == GameEndReason.checkmate)
        ? '#'
        : (lastMoveWasCheck ? '+' : '');
    return '$prefix$cap$dest$promo$suffix';
  }

  void _evaluateEndConditions() {
    // 1) Şah Mat / Pat kontrolü (sadece her iki şah da tahtadaysa)
    if (_findKing(currentTurn) != null) {
      final canMove = hasAnyLegalMove(currentTurn);
      if (!canMove) {
        if (lastMoveWasCheck) {
          winner = currentTurn == Team.white ? Team.black : Team.white;
          endReason = GameEndReason.checkmate;
        } else {
          isDraw = true;
          endReason = GameEndReason.stalemate;
        }
        return;
      }
    }

    // 2) Yetersiz materyal beraberliği
    if (_isInsufficientMaterial()) {
      isDraw = true;
      endReason = GameEndReason.insufficientMaterial;
      return;
    }

    // 3) 50 hamle kuralı
    if (halfMoveClock >= 100) {
      isDraw = true;
      endReason = GameEndReason.fiftyMoveRule;
      return;
    }

    // 4) 3 kez tekrar beraberliği
    final count = _recordPositionHash();
    if (count >= 3) {
      isDraw = true;
      endReason = GameEndReason.threefoldRepetition;
    }
  }

  bool _isInsufficientMaterial() {
    final nonKings = <Piece>[];
    for (final row in grid) {
      for (final p in row) {
        if (p == null || p.isKingPiece) continue;
        // Özel yeteneği olan taşlar (ör. Ölüçağıran/Mancınık) mat üretebilir;
        // sadece temel minör taşlar (Fil / At) yetersiz materyal sayılır.
        if (p.hasSpecialAbility) return false;
        nonKings.add(p);
      }
    }
    if (nonKings.isEmpty) return true; // K vs K
    if (nonKings.length == 1) {
      final only = nonKings.first;
      return only.moveStyle == MoveStyle.bishopStyle ||
          only.moveStyle == MoveStyle.knightStyle;
    }
    return false;
  }

  int _recordPositionHash() {
    final sb = StringBuffer()..write(currentTurn.name);
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final p = grid[r][c];
        if (p == null) {
          sb.write('.');
        } else {
          sb.write('${p.team == Team.white ? 'W' : 'B'}${p.nameKey}${p.hasMoved ? 1 : 0}');
        }
        sb.write(',');
      }
    }
    if (enPassantTarget != null) {
      sb.write('ep:${enPassantTarget!.row}_${enPassantTarget!.col}');
    }
    final key = sb.toString();
    final next = (_positionCounts[key] ?? 0) + 1;
    _positionCounts[key] = next;
    return next;
  }

  void _tickStatuses({
    Set<String> skipShieldIds = const {},
    Set<String> skipFrozenIds = const {},
    Set<Point> skipFirePoints = const {},
  }) {
    for (final row in grid) {
      for (final p in row) {
        if (p == null) continue;
        if (p.shieldTurns > 0 && !skipShieldIds.contains(p.id)) p.shieldTurns--;
        if (p.frozenTurns > 0 && !skipFrozenIds.contains(p.id)) p.frozenTurns--;
      }
    }
    final expired = <Point>[];
    firedSquares.forEach((key, turnsLeft) {
      if (skipFirePoints.contains(key)) return;
      if (turnsLeft <= 1) {
        expired.add(key);
      } else {
        firedSquares[key] = turnsLeft - 1;
      }
    });
    for (final key in expired) {
      firedSquares.remove(key);
    }
  }

  // ---------------------------------------------------------------------
  // ZAMAN LORDU: GERİ SARMA & ROLLBACK
  // ---------------------------------------------------------------------

  void _pushSnapshot() {
    _history.add(_Snapshot(
      grid: grid.map((row) => row.map((p) => p?.clone()).toList()).toList(),
      currentTurn: currentTurn,
      winner: winner,
      isDraw: isDraw,
      endReason: endReason,
      enPassantTarget: enPassantTarget,
      halfMoveClock: halfMoveClock,
      deadPawnCount: Map<Team, int>.from(deadPawnCount),
      firedSquares: Map<Point, int>.from(firedSquares),
      lastMoveFrom: lastMoveFrom,
      lastMoveTo: lastMoveTo,
      lastAbilityEvent: lastAbilityEvent,
      capturedWhite: capturedWhite.map((p) => p.clone()).toList(),
      capturedBlack: capturedBlack.map((p) => p.clone()).toList(),
      moveHistory: List<String>.from(moveHistory),
      positionCounts: Map<String, int>.from(_positionCounts),
    ));
    if (_history.length > 30) _history.removeAt(0);
  }

  void _restoreSnapshot(_Snapshot snap) {
    grid = snap.grid;
    currentTurn = snap.currentTurn;
    winner = snap.winner;
    isDraw = snap.isDraw;
    endReason = snap.endReason;
    enPassantTarget = snap.enPassantTarget;
    halfMoveClock = snap.halfMoveClock;
    deadPawnCount
      ..clear()
      ..addAll(snap.deadPawnCount);
    firedSquares
      ..clear()
      ..addAll(snap.firedSquares);
    lastMoveFrom = snap.lastMoveFrom;
    lastMoveTo = snap.lastMoveTo;
    lastAbilityEvent = snap.lastAbilityEvent;
    capturedWhite
      ..clear()
      ..addAll(snap.capturedWhite);
    capturedBlack
      ..clear()
      ..addAll(snap.capturedBlack);
    moveHistory
      ..clear()
      ..addAll(snap.moveHistory);
    _positionCounts
      ..clear()
      ..addAll(snap.positionCounts);
  }

  bool rollbackLastMove() {
    if (_history.isEmpty) return false;
    _restoreSnapshot(_history.removeLast());
    lastMoveWasCheck = !isGameOver && isTeamInCheck(currentTurn);
    return true;
  }

  /// Tahtada aktif (veya kullanılmış) tüm özel yetenekli taşları listeler.
  List<Piece> activeSpecialPiecesOnBoard() {
    final list = <Piece>[];
    for (final row in grid) {
      for (final p in row) {
        if (p != null && p.hasSpecialAbility) list.add(p);
      }
    }
    return list;
  }

  // ---------------------------------------------------------------------
  // FİRESTORE SENKRONİZASYONU (64 kare düz dizi)
  // ---------------------------------------------------------------------

  Map<String, dynamic> toMatchStateJson() {
    final flatGrid = <Map<String, dynamic>?>[];
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        flatGrid.add(grid[r][c]?.toJson());
      }
    }
    return {
      'grid': flatGrid,
      'currentTurn': currentTurn.name,
      'winner': winner?.name,
      'isDraw': isDraw,
      'endReason': endReason?.name,
      'lastMoveWasCheck': lastMoveWasCheck,
      'enPassant': enPassantTarget == null
          ? null
          : '${enPassantTarget!.row}_${enPassantTarget!.col}',
      'halfMoveClock': halfMoveClock,
      'lastMoveFrom': lastMoveFrom == null
          ? null
          : '${lastMoveFrom!.row}_${lastMoveFrom!.col}',
      'lastMoveTo': lastMoveTo == null
          ? null
          : '${lastMoveTo!.row}_${lastMoveTo!.col}',
      'lastAbilityEvent': lastAbilityEvent,
      'deadPawnCountWhite': deadPawnCount[Team.white] ?? 0,
      'deadPawnCountBlack': deadPawnCount[Team.black] ?? 0,
      'firedSquares': firedSquares.map((k, v) => MapEntry('${k.row}_${k.col}', v)),
      'capturedWhite': capturedWhite.map((p) => p.toJson()).toList(),
      'capturedBlack': capturedBlack.map((p) => p.toJson()).toList(),
      'moveHistory': List<String>.from(moveHistory),
    };
  }

  Point? _parsePoint(dynamic raw) {
    if (raw is! String) return null;
    final parts = raw.split('_');
    if (parts.length != 2) return null;
    final r = int.tryParse(parts[0]);
    final c = int.tryParse(parts[1]);
    if (r == null || c == null) return null;
    return Point(r, c);
  }

  void loadFromMatchStateJson(
    Map<String, dynamic> json, {
    bool recordHistory = true,
  }) {
    final flatGrid = json['grid'] as List? ?? const [];
    final nextGrid = List.generate(rows, (_) => List<Piece?>.filled(cols, null));
    for (int i = 0; i < flatGrid.length && i < rows * cols; i++) {
      final cell = flatGrid[i];
      if (cell != null) {
        final r = i ~/ cols;
        final c = i % cols;
        nextGrid[r][c] = Piece.fromJson(Map<String, dynamic>.from(cell as Map));
      }
    }

    final nextTurn = json['currentTurn'] == 'black' ? Team.black : Team.white;
    final w = json['winner'];
    final nextWinner = w == 'white' ? Team.white : (w == 'black' ? Team.black : null);
    final nextIsDraw = json['isDraw'] as bool? ?? false;
    final rawReason = json['endReason'] as String?;
    final nextEndReason = rawReason == null
        ? null
        : GameEndReason.values.cast<GameEndReason?>().firstWhere(
              (r) => r?.name == rawReason,
              orElse: () => null,
            );
    final nextLastMoveWasCheck = json['lastMoveWasCheck'] as bool? ?? false;
    final nextDeadWhite = (json['deadPawnCountWhite'] as num?)?.toInt() ?? 0;
    final nextDeadBlack = (json['deadPawnCountBlack'] as num?)?.toInt() ?? 0;
    final nextEnPassant = _parsePoint(json['enPassant']);
    final nextHalfMove = (json['halfMoveClock'] as num?)?.toInt() ?? 0;

    final nextFiredSquares = <Point, int>{};
    final fs = json['firedSquares'];
    if (fs is Map) {
      fs.forEach((key, value) {
        final pt = _parsePoint(key.toString());
        if (pt != null && value is num) {
          nextFiredSquares[pt] = value.toInt();
        }
      });
    }

    if (recordHistory &&
        _hasAnyPiece() &&
        !_isSameMatchState(
          nextGrid,
          nextTurn,
          nextWinner,
          nextIsDraw,
          nextDeadWhite,
          nextDeadBlack,
          nextFiredSquares,
        )) {
      _pushSnapshot();
    }

    grid = nextGrid;
    currentTurn = nextTurn;
    winner = nextWinner;
    isDraw = nextIsDraw;
    endReason = nextEndReason;
    lastMoveWasCheck = nextLastMoveWasCheck;
    enPassantTarget = nextEnPassant;
    halfMoveClock = nextHalfMove;
    lastMoveFrom = _parsePoint(json['lastMoveFrom']);
    lastMoveTo = _parsePoint(json['lastMoveTo']);
    lastAbilityEvent = json['lastAbilityEvent'] as String?;
    deadPawnCount[Team.white] = nextDeadWhite;
    deadPawnCount[Team.black] = nextDeadBlack;
    firedSquares
      ..clear()
      ..addAll(nextFiredSquares);

    capturedWhite.clear();
    final cw = json['capturedWhite'];
    if (cw is List) {
      for (final item in cw) {
        if (item is Map) {
          capturedWhite.add(Piece.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }
    capturedBlack.clear();
    final cb = json['capturedBlack'];
    if (cb is List) {
      for (final item in cb) {
        if (item is Map) {
          capturedBlack.add(Piece.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }
    moveHistory.clear();
    final mh = json['moveHistory'];
    if (mh is List) {
      moveHistory.addAll(mh.map((e) => e.toString()));
    }
    sandboxMode = false;
  }

  bool _hasAnyPiece() {
    for (final row in grid) {
      for (final p in row) {
        if (p != null) return true;
      }
    }
    return false;
  }

  bool _isSameMatchState(
    List<List<Piece?>> otherGrid,
    Team otherTurn,
    Team? otherWinner,
    bool otherIsDraw,
    int otherDeadWhite,
    int otherDeadBlack,
    Map<Point, int> otherFiredSquares,
  ) {
    if (currentTurn != otherTurn || winner != otherWinner || isDraw != otherIsDraw) {
      return false;
    }
    if ((deadPawnCount[Team.white] ?? 0) != otherDeadWhite ||
        (deadPawnCount[Team.black] ?? 0) != otherDeadBlack) {
      return false;
    }
    if (firedSquares.length != otherFiredSquares.length) return false;
    for (final entry in firedSquares.entries) {
      if (otherFiredSquares[entry.key] != entry.value) return false;
    }
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final a = grid[r][c];
        final b = otherGrid[r][c];
        if (a == null && b == null) continue;
        if (a == null || b == null) return false;
        if (a.id != b.id ||
            a.team != b.team ||
            a.hasMoved != b.hasMoved ||
            a.usesRemaining != b.usesRemaining ||
            a.stoneSkinCharges != b.stoneSkinCharges ||
            a.shieldTurns != b.shieldTurns ||
            a.frozenTurns != b.frozenTurns) {
          return false;
        }
      }
    }
    return true;
  }
}
