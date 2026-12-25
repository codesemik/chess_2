import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:chess_2/main.dart';
import 'package:chess_2/screens/card_test_screen.dart';
import 'package:chess_2/widgets/game_ui.dart';

void main() {
  testWidgets('Chess 2 app opens with custom 5-tab GameBottomDock (PvE leftmost)',
      (WidgetTester tester) async {
    await tester.pumpWidget(const Chess2App());
    await tester.pumpAndSettle();

    final dock = tester.widget<GameBottomDock>(find.byType(GameBottomDock));
    expect(dock.items.length, 5);
    expect(dock.currentIndex, 2); // Oyun sekmesi ortada varsayılan
  });

  testWidgets('Tüm ana sekmeler ve 8x8 tahta ekranları dar mobil ekranda taşma hatasız çizilir',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const Chess2App());
    await tester.pumpAndSettle();

    // 1) Lobi (Oyun)
    expect(tester.takeException(), isNull);

    // 2) Sol sekme: Eğlence & PvE
    await tester.tap(find.byIcon(Icons.extension_outlined));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // 3) Mağaza (Kartlar + Kozmetik)
    await tester.tap(find.byIcon(Icons.storefront_outlined));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // 4) Kartlarım (Koleksiyon + 8x8 Diziliş)
    await tester.tap(find.byIcon(Icons.style_outlined));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('8×8 Diziliş'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // 5) Arkadaşlar
    await tester.tap(find.byIcon(Icons.people_outline).last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // 6) Kart Test Odası (8x8 BoardGrid + PieceEmblem + MatchPieceInspectorBar)
    await tester.pumpWidget(const MaterialApp(home: CardTestScreen()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
