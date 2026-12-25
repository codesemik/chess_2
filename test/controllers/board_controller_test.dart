import 'package:flutter_test/flutter_test.dart';
import 'package:chess_2/controllers/board_controller.dart';
import 'package:chess_2/controllers/chess_ai.dart';
import 'package:chess_2/models/piece_library.dart';

void main() {
  group('Gerçek 8x8 Satranç Kuralları', () {
    test('initClassicBoard 32 taşı doğru karelere yerleştirir', () {
      final board = BoardController();
      board.initClassicBoard();

      int count = 0;
      for (int r = 0; r < 8; r++) {
        for (int c = 0; c < 8; c++) {
          if (board.grid[r][c] != null) count++;
        }
      }
      expect(count, 32);
      expect(board.grid[7][4]!.isKingPiece, isTrue);
      expect(board.grid[7][3]!.isQueenPiece, isTrue);
      expect(board.grid[0][4]!.isKingPiece, isTrue);
      expect(board.grid[0][4]!.team, Team.black);
    });

    test('açmazdaki (pinned) taş kendi şahını tehdit altında bırakamaz', () {
      final board = BoardController();
      board.loadScenario([
        ScenarioPlacement(PieceLibrary.king, Team.white, 7, 4),
        ScenarioPlacement(PieceLibrary.rookBasic, Team.white, 5, 4),
        ScenarioPlacement(PieceLibrary.rookBasic, Team.black, 0, 4),
        ScenarioPlacement(PieceLibrary.king, Team.black, 0, 0),
      ], sandbox: false);

      final moves = board.legalMovesFor(5, 4);
      // Kale sadece e-dikeyinde (sütun 4) kalabilir, yana kaçamaz
      expect(moves, isNot(contains(const Point(5, 3))));
      expect(moves, isNot(contains(const Point(5, 5))));
      expect(moves, contains(const Point(0, 4)));
    });

    test('Şah Mat (Checkmate) doğru tespit edilir', () {
      final board = BoardController();
      board.loadScenario([
        ScenarioPlacement(PieceLibrary.king, Team.black, 0, 7),
        ScenarioPlacement(PieceLibrary.pawn, Team.black, 1, 6),
        ScenarioPlacement(PieceLibrary.pawn, Team.black, 1, 7),
        ScenarioPlacement(PieceLibrary.rookBasic, Team.white, 7, 0),
        ScenarioPlacement(PieceLibrary.king, Team.white, 7, 4),
      ], sandbox: false);

      expect(board.movePiece(7, 0, 0, 0), isTrue);
      expect(board.winner, Team.white);
      expect(board.endReason, GameEndReason.checkmate);
      expect(board.isDraw, isFalse);
      expect(board.moveHistory.last, endsWith('#'));
    });

    test('Pat (Stalemate) beraberlik olarak tespit edilir', () {
      final board = BoardController();
      board.loadScenario([
        ScenarioPlacement(PieceLibrary.king, Team.black, 0, 7),
        ScenarioPlacement(PieceLibrary.queen, Team.white, 2, 5),
        ScenarioPlacement(PieceLibrary.king, Team.white, 2, 7),
      ], sandbox: false);

      // Vezir (2,5) -> (1,5): Siyah şah şah altında değil ama gidecek karesi yok
      expect(board.movePiece(2, 5, 1, 5), isTrue);
      expect(board.isDraw, isTrue);
      expect(board.winner, isNull);
      expect(board.endReason, GameEndReason.stalemate);
    });

    test('Kısa Rok (O-O) ve Uzun Rok (O-O-O) çalışır', () {
      final board = BoardController();
      board.loadScenario([
        ScenarioPlacement(PieceLibrary.king, Team.white, 7, 4),
        ScenarioPlacement(PieceLibrary.rookBasic, Team.white, 7, 7),
        ScenarioPlacement(PieceLibrary.rookBasic, Team.white, 7, 0),
        ScenarioPlacement(PieceLibrary.king, Team.black, 0, 4),
      ], sandbox: false);

      final kingMoves = board.legalMovesFor(7, 4);
      expect(kingMoves, contains(const Point(7, 6))); // O-O
      expect(kingMoves, contains(const Point(7, 2))); // O-O-O

      expect(board.movePiece(7, 4, 7, 6), isTrue);
      expect(board.grid[7][6]!.isKingPiece, isTrue);
      expect(board.grid[7][5]!.isRookPiece, isTrue);
      expect(board.grid[7][7], isNull);
      expect(board.moveHistory.last, 'O-O');
    });

    test('Geçerken Alma (En Passant) çalışır', () {
      final board = BoardController();
      board.loadScenario([
        ScenarioPlacement(PieceLibrary.king, Team.white, 7, 4),
        ScenarioPlacement(PieceLibrary.king, Team.black, 0, 4),
        ScenarioPlacement(PieceLibrary.pawn, Team.white, 3, 4),
        ScenarioPlacement(PieceLibrary.pawn, Team.black, 1, 3),
      ], startingTurn: Team.black, sandbox: false);

      // Siyah piyon 2 kare çıkar: (1,3) -> (3,3)
      expect(board.movePiece(1, 3, 3, 3), isTrue);
      expect(board.enPassantTarget, const Point(2, 3));

      // Beyaz piyon geçerken alır: (3,4) -> (2,3)
      expect(board.legalMovesFor(3, 4), contains(const Point(2, 3)));
      expect(board.movePiece(3, 4, 2, 3), isTrue);
      expect(board.grid[3][3], isNull);
      expect(board.grid[2][3]!.team, Team.white);
    });

    test('Piyon Terfisi özel taş seçimiyle (ör. At) çalışır', () {
      final board = BoardController();
      board.loadScenario([
        ScenarioPlacement(PieceLibrary.pawn, Team.white, 1, 0),
        ScenarioPlacement(PieceLibrary.king, Team.white, 7, 4),
        ScenarioPlacement(PieceLibrary.king, Team.black, 0, 7),
      ], sandbox: false);

      expect(board.needsPromotion(1, 0, 0, 0), isTrue);
      expect(board.movePiece(1, 0, 0, 0, promoteTo: PieceLibrary.knightBasic), isTrue);
      expect(board.grid[0][0]!.moveStyle, MoveStyle.knightStyle);
    });
  });

  group('Dengeli 1-HP Özel Kart Yetenekleri (8x8)', () {
    test('Goblin maçta 1 kez At gibi (L) sıçrar, sonra normal piyona döner', () {
      final board = BoardController();
      board.loadScenario([
        ScenarioPlacement(PieceLibrary.goblin, Team.white, 5, 3),
        ScenarioPlacement(PieceLibrary.pawn, Team.black, 3, 4),
      ]);
      expect(board.specialMovesFor(5, 3), contains(const Point(3, 4)));
      expect(board.movePiece(5, 3, 3, 4), isTrue);
      expect(board.grid[3][4]!.isAbilityDepleted, isTrue);
      expect(board.lastAbilityEvent, isNotNull);
      // 1x tükendikten sonra artık L sıçraması üretmez
      expect(board.specialMovesFor(3, 4), isEmpty);
    });

    test('Maden Muhafızı (Taş Deri) ilk yenilme girişimini engeller, ikincisinde yenilir', () {
      final board = BoardController();
      board.loadScenario([
        ScenarioPlacement(PieceLibrary.rookBasic, Team.white, 4, 1),
        ScenarioPlacement(PieceLibrary.madenMuhafizi, Team.black, 4, 5),
      ]);
      board.movePiece(4, 1, 4, 5);
      expect(board.grid[4][5]!.id, contains('maden_muhafizi'));
      expect(board.grid[4][5]!.isAbilityDepleted, isTrue);
      expect(board.lastAbilityEvent, isNotNull);
      expect(board.grid[4][1], isNotNull);

      board.movePiece(4, 1, 4, 5);
      expect(board.grid[4][5]!.id, contains('rook_basic'));
      expect(board.grid[4][1], isNull);
    });

    test('Pegasus kalkanı ve Kabus dondurması taş yiyince 1x tetiklenir', () {
      final board = BoardController();
      board.loadScenario([
        ScenarioPlacement(PieceLibrary.pegasus, Team.white, 5, 3),
        ScenarioPlacement(PieceLibrary.pawn, Team.black, 3, 4),
        ScenarioPlacement(PieceLibrary.pawn, Team.white, 3, 5),
      ]);
      board.movePiece(5, 3, 3, 4);
      expect(board.grid[3][5]!.shieldTurns, 1);
      expect(board.grid[3][4]!.isAbilityDepleted, isTrue);

      final board2 = BoardController();
      board2.loadScenario([
        ScenarioPlacement(PieceLibrary.kabus, Team.white, 5, 3),
        ScenarioPlacement(PieceLibrary.pawn, Team.black, 3, 4),
        ScenarioPlacement(PieceLibrary.bishopBasic, Team.black, 3, 5),
      ]);
      board2.movePiece(5, 3, 3, 4);
      expect(board2.grid[3][5]!.frozenTurns, 1);
      expect(board2.rawMovesFor(3, 5), isEmpty);
      expect(board2.grid[3][4]!.isAbilityDepleted, isTrue);
    });

    test('Okçu İskelet (Çapraz Atış) maçta 1 kez yerinde kalarak 2 kare çapraz vurur', () {
      final board = BoardController();
      board.loadScenario([
        ScenarioPlacement(PieceLibrary.skeleArcher, Team.white, 4, 3),
        ScenarioPlacement(PieceLibrary.pawn, Team.white, 3, 4),
        ScenarioPlacement(PieceLibrary.pawn, Team.black, 2, 5),
      ]);
      expect(board.specialMovesFor(4, 3), contains(const Point(2, 5)));
      board.movePiece(4, 3, 2, 5);
      expect(board.grid[4][3], isNotNull);
      expect(board.grid[4][3]!.isAbilityDepleted, isTrue);
      expect(board.grid[2][5], isNull);
    });

    test('Kaya Golem (Sarsıntı İtişi) maçta 1 kez önündeki rakip taşı 1 kare geri iter', () {
      final board = BoardController();
      board.loadScenario([
        ScenarioPlacement(PieceLibrary.golem, Team.white, 6, 3),
        ScenarioPlacement(PieceLibrary.pawn, Team.black, 3, 3),
      ]);
      board.movePiece(6, 3, 4, 3);
      expect(board.grid[3][3], isNull);
      expect(board.grid[2][3]!.team, Team.black);
      expect(board.grid[4][3]!.isAbilityDepleted, isTrue);
    });

    test('Kara Büyücü (Gölge Takası) en fazla 2 kare mesafedeki dost taşla yer değiştirir', () {
      final board = BoardController();
      board.loadScenario([
        ScenarioPlacement(PieceLibrary.darkEnchantress, Team.white, 6, 3),
        ScenarioPlacement(PieceLibrary.rookBasic, Team.white, 4, 5),
        ScenarioPlacement(PieceLibrary.pawn, Team.white, 1, 0), // 2 kareden uzak
      ]);
      final moves = board.rawMovesFor(6, 3);
      expect(moves, contains(const Point(4, 5)));
      expect(moves, isNot(contains(const Point(1, 0))));
      board.movePiece(6, 3, 4, 5);
      expect(board.grid[4][5]!.id, contains('dark_enchantress'));
      expect(board.grid[6][3]!.id, contains('rook_basic'));
      expect(board.grid[4][5]!.isAbilityDepleted, isTrue);
    });

    test('Ejderha Kraliçe (Alev Hattı) maçta 1 kez 1 kare arkayı 1 tur ateşe verir', () {
      final board = BoardController();
      board.loadScenario([
        ScenarioPlacement(PieceLibrary.ejderhaKralice, Team.white, 5, 3),
        ScenarioPlacement(PieceLibrary.pawn, Team.black, 3, 3),
        ScenarioPlacement(PieceLibrary.pawn, Team.black, 1, 0),
      ]);
      board.movePiece(5, 3, 3, 3);
      expect(board.isSquareOnFire(2, 3), isTrue);
      expect(board.grid[3][3]!.isAbilityDepleted, isTrue);
      board.movePiece(1, 0, 2, 0);
      expect(board.isSquareOnFire(2, 3), isFalse);
    });

    test('Zaman Lordu (Zaman Adımı) maçta 1 kez At gibi sıçrar', () {
      final board = BoardController();
      board.loadScenario([
        ScenarioPlacement(PieceLibrary.zamanLordu, Team.white, 5, 3),
        ScenarioPlacement(PieceLibrary.pawn, Team.black, 3, 4),
      ]);
      expect(board.specialMovesFor(5, 3), contains(const Point(3, 4)));
      expect(board.movePiece(5, 3, 3, 4), isTrue);
      expect(board.grid[3][4]!.isAbilityDepleted, isTrue);
      expect(board.specialMovesFor(3, 4), isEmpty);
    });

    test('Zırhlı Şah (Kraliyet Siperi) şah altındayken 2 kare sıçrar', () {
      final board = BoardController();
      board.loadScenario([
        ScenarioPlacement(PieceLibrary.armoredKing, Team.white, 5, 4),
        ScenarioPlacement(PieceLibrary.rookBasic, Team.black, 0, 4),
        ScenarioPlacement(PieceLibrary.king, Team.black, 0, 0),
      ], sandbox: false);
      expect(board.isTeamInCheck(Team.white), isTrue);
      expect(board.legalMovesFor(5, 4), contains(const Point(5, 6)));
      expect(board.movePiece(5, 4, 5, 6), isTrue);
      expect(board.grid[5][6]!.isAbilityDepleted, isTrue);
    });

    test('Savaşçı Kral (Son Direniş) şah altındayken bitişik (1 kare) tehdidi yok eder', () {
      final board = BoardController();
      board.loadScenario([
        ScenarioPlacement(PieceLibrary.savasciKral, Team.white, 5, 4),
        ScenarioPlacement(PieceLibrary.rookBasic, Team.black, 4, 4),
        ScenarioPlacement(PieceLibrary.rookBasic, Team.black, 4, 0), // (4,4)'ü yataydan korur
        ScenarioPlacement(PieceLibrary.king, Team.black, 0, 0),
      ], sandbox: false);
      expect(board.isTeamInCheck(Team.white), isTrue);
      // 4,4 korunduğu için normal Şah yiyemez, ama Son Direniş yerinden yok eder
      expect(board.legalMovesFor(5, 4), contains(const Point(4, 4)));
      expect(board.movePiece(5, 4, 4, 4), isTrue);
      expect(board.grid[4][4], isNull);
      expect(board.grid[5][4]!.isKingPiece, isTrue);
      expect(board.grid[5][4]!.isAbilityDepleted, isTrue);
    });

    test('Firestore round-trip son yetenek olayını ve geçmişi korur', () {
      final source = BoardController();
      source.loadScenario([
        ScenarioPlacement(PieceLibrary.goblin, Team.white, 5, 3),
        ScenarioPlacement(PieceLibrary.pawn, Team.black, 3, 4),
      ]);
      final initJson = source.toMatchStateJson();

      final remote = BoardController();
      remote.loadFromMatchStateJson(initJson);
      expect(remote.hasHistory, isFalse);

      // Aynı durum tekrar gelirse geçmiş kirlenmez
      remote.loadFromMatchStateJson(initJson);
      expect(remote.hasHistory, isFalse);

      source.movePiece(5, 3, 3, 4);
      remote.loadFromMatchStateJson(source.toMatchStateJson());
      expect(remote.hasHistory, isTrue);
      expect(remote.lastAbilityEvent, isNotNull);
      expect(remote.grid[3][4]!.isAbilityDepleted, isTrue);
    });
  });

  group('ChessAi (Yapay Zeka)', () {
    test('tek hamlede matı bulur', () {
      final board = BoardController();
      board.loadScenario([
        ScenarioPlacement(PieceLibrary.king, Team.black, 0, 6),
        ScenarioPlacement(PieceLibrary.pawn, Team.black, 1, 5),
        ScenarioPlacement(PieceLibrary.pawn, Team.black, 1, 6),
        ScenarioPlacement(PieceLibrary.pawn, Team.black, 1, 7),
        ScenarioPlacement(PieceLibrary.rookBasic, Team.white, 7, 3),
        ScenarioPlacement(PieceLibrary.king, Team.white, 7, 6),
      ], sandbox: false);

      final aiMove = ChessAi.chooseMove(board, AiDifficulty.medium);
      expect(aiMove, isNotNull);
      board.movePiece(aiMove!.fromRow, aiMove.fromCol, aiMove.toRow, aiMove.toCol);
      expect(board.endReason, GameEndReason.checkmate);
      expect(board.winner, Team.white);
    });
  });
}
