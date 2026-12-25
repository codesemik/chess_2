import 'package:flutter_test/flutter_test.dart';
import 'package:chess_2/models/elo_service.dart';
import 'package:chess_2/models/profile_service.dart';
import 'package:chess_2/models/cosmetic_service.dart';
import 'package:chess_2/models/collection_service.dart';
import 'package:chess_2/models/formation_service.dart';

void main() {
  group('EloService hesaplamaları', () {
    test('eşit ELO ile galibiyet +16, mağlubiyet -16, beraberlik 0 verir (K=32)', () {
      expect(EloService.calculateDelta(playerElo: 1000, opponentElo: 1000, score: 1.0), 16);
      expect(EloService.calculateDelta(playerElo: 1000, opponentElo: 1000, score: 0.0), -16);
      expect(EloService.calculateDelta(playerElo: 1000, opponentElo: 1000, score: 0.5), 0);
    });

    test('daha güçlü rakibi yenmek daha fazla ELO kazandırır', () {
      final upset = EloService.calculateDelta(playerElo: 1000, opponentElo: 1400, score: 1.0);
      final expectedWin = EloService.calculateDelta(playerElo: 1400, opponentElo: 1000, score: 1.0);
      expect(upset, greaterThan(expectedWin));
      expect(upset, greaterThan(25));
    });

    test('ProfileService.applyMatchResult ELO ve W/D/L istatistiklerini günceller', () {
      ProfileService.instance.resetForTest();
      final delta = ProfileService.instance.applyMatchResult(
        opponentElo: 1000,
        won: true,
        isDraw: false,
      );
      expect(delta, 16);
      expect(ProfileService.instance.elo, 1016);
      expect(ProfileService.instance.wins, 1);
      expect(ProfileService.instance.losses, 0);
    });
  });

  group('CosmeticService & 8x8 FormationService', () {
    setUp(() {
      CollectionService.instance.resetForTest();
      CosmeticService.instance.resetForTest();
      FormationService.instance.resetForTest();
    });

    test('kozmetik tahta satın alınınca otomatik seçilir ve altın düşer', () {
      final walnut = CosmeticService.boardThemes[1]; // 300 altın
      final ok = CosmeticService.instance.buyBoard(walnut);
      expect(ok, isTrue);
      expect(CosmeticService.instance.ownsBoard(walnut.id), isTrue);
      expect(CosmeticService.instance.selectedBoardId, walnut.id);
      expect(CollectionService.instance.gold, 3000 - walnut.price);
    });

    test('8x8 FormationService 8 arka sıra ve 8 piyon slotunu senkronize eder', () {
      final f = FormationService.instance;
      expect(f.backRank.length, 8);
      expect(f.pawns.length, 8);

      f.setPawnSlot(3, 'goblin');
      final json = f.toJson();
      f.resetForTest();
      expect(f.pawnSlotIds[3], 'pawn_basic');
      f.restoreFromJson(json);
      expect(f.pawnSlotIds[3], 'goblin');
    });

    test('FormationService orduda en fazla 3 özel karta izin verir', () {
      final f = FormationService.instance;
      expect(f.setPawnSlot(0, 'goblin'), isTrue);
      expect(f.setBishopLeft('skele_archer'), isTrue);
      expect(f.setRookLeft('golem'), isTrue);
      expect(f.specialCardCount, 3);

      // 4. özel kart reddedilir
      expect(f.setPawnSlot(1, 'goblin'), isFalse);
      expect(f.specialCardCount, 3);

      // Mevcut bir özel slotu başka özel kartla değiştirmek serbesttir
      expect(f.setPawnSlot(0, 'sipahi'), isTrue);
      expect(f.specialCardCount, 3);
    });
  });
}
