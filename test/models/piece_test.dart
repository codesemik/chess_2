import 'package:flutter_test/flutter_test.dart';
import 'package:chess_2/models/piece_library.dart';

void main() {
  group('Piece.copyWith (1-HP temiz kopya)', () {
    test('yeni kopyada maç-içi durumlar sıfırlanır ve şablon kirlenmez', () {
      final p = PieceLibrary.madenMuhafizi.copyWith(newTeam: Team.black, newId: 'b_p_0');
      expect(p.team, Team.black);
      expect(p.id, 'b_p_0');
      expect(p.hasMoved, isFalse);
      expect(p.usesRemaining, 1);
      expect(p.stoneSkinCharges, 1);
      expect(p.shieldTurns, 0);
      expect(p.frozenTurns, 0);
      expect(PieceLibrary.madenMuhafizi.team, Team.white);
    });
  });

  group('Piece.clone', () {
    test('mevcut maç-içi durumu birebir ve bağımsız olarak kopyalar', () {
      final p = PieceLibrary.pawn.copyWith(newTeam: Team.white, newId: 'x');
      p.hasMoved = true;
      p.shieldTurns = 1;
      p.frozenTurns = 1;
      p.usesRemaining = 0;

      final cloned = p.clone();
      expect(cloned.hasMoved, isTrue);
      expect(cloned.shieldTurns, 1);
      expect(cloned.frozenTurns, 1);
      expect(cloned.usesRemaining, 0);

      cloned.shieldTurns = 0;
      expect(p.shieldTurns, 1);
    });
  });

  group('Piece.toJson / fromJson (Firestore round-trip)', () {
    test('tam 1-HP taş durumu kayıpsız geri yüklenir', () {
      final p = PieceLibrary.ejderhaKralice.copyWith(newTeam: Team.black, newId: 'b_q');
      p.hasMoved = true;
      p.shieldTurns = 1;
      p.frozenTurns = 1;
      p.usesRemaining = 0;

      final restored = Piece.fromJson(p.toJson());
      expect(restored.id, p.id);
      expect(restored.team, p.team);
      expect(restored.moveStyle, p.moveStyle);
      expect(restored.ability, p.ability);
      expect(restored.roles, p.roles);
      expect(restored.hasMoved, isTrue);
      expect(restored.shieldTurns, 1);
      expect(restored.frozenTurns, 1);
      expect(restored.usesRemaining, 0);
    });
  });

  group('Rol tabanlı kimlik ve yetenek tüketimi', () {
    test('Goblin piyon rolünde tek kullanımlık L sıçramasına sahiptir', () {
      expect(PieceLibrary.goblin.isPawnPiece, isTrue);
      expect(PieceLibrary.goblin.moveStyle, MoveStyle.pawnStyle);
      expect(PieceLibrary.goblin.ability, SpecialAbility.goblinLeap);
    });

    test('isAbilityDepleted sınırlı ve pasif yetenekleri doğru raporlar', () {
      final maden = PieceLibrary.madenMuhafizi.copyWith(newTeam: Team.white, newId: 'm');
      expect(maden.isAbilityDepleted, isFalse);
      maden.consumeStoneSkinCharge();
      expect(maden.isAbilityDepleted, isTrue);

      final zaman = PieceLibrary.zamanLordu.copyWith(newTeam: Team.white, newId: 'z');
      expect(zaman.isAbilityDepleted, isFalse);
      zaman.consumeUse();
      expect(zaman.isAbilityDepleted, isTrue);

      // Pasif yetenek asla tükenmez
      final barikat = PieceLibrary.barikat.copyWith(newTeam: Team.white, newId: 'b');
      expect(barikat.isAbilityDepleted, isFalse);
    });
  });
}
