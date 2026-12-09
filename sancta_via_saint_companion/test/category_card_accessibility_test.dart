import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saint_companion/widgets/category_card.dart';
import 'package:saint_data/saint_data.dart';

/// Category tiles have a fixed 130dp extent. At accessibility text scales
/// the icon + label + count column must stay inside that extent (the count
/// landed 46px below the tile at platform 1.5 before the fix).
void main() {
  testWidgets('CategoryCard content fits its fixed extent at platform 1.5', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(280, 800);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GridView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 200,
              mainAxisExtent: 130,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
            ),
            children: const [
              CategoryCard(category: SaintCategory.spiritual, count: 34),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);

    final Rect cardRect = tester.getRect(
      find.ancestor(of: find.text('34 saints'), matching: find.byType(Card)),
    );
    final Rect countRect = tester.getRect(find.text('34 saints'));
    expect(
      countRect.bottom,
      lessThanOrEqualTo(cardRect.bottom + 0.1),
      reason: 'the saint count must stay inside its category card',
    );
  });
}
