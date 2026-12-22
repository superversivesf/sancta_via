import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sancta_via_shared_ui/sancta_via_shared_ui.dart';

const Key _bodyKey = Key('body');

/// A minimal app bar, so the null-body case still exercises a real slot.
class _TitleBar extends StatelessWidget implements PreferredSizeWidget {
  const _TitleBar();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) => AppBar(title: const Text('title'));
}

/// Pumps a [SafeAreaScaffold] inside a fixed 800x600 surface carrying the
/// given insets, and returns the rectangle the body occupies.
Future<Rect> _pumpBody(
  WidgetTester tester, {
  required EdgeInsets padding,
  EdgeInsets viewInsets = EdgeInsets.zero,
  Widget? bottomNavigationBar,
  bool safeArea = true,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
          size: const Size(800, 600),
          padding: padding,
          viewInsets: viewInsets,
        ),
        child: SafeAreaScaffold(
          bottomNavigationBar: bottomNavigationBar,
          safeArea: safeArea,
          body: const SizedBox.expand(key: _bodyKey),
        ),
      ),
    ),
  );
  return tester.getRect(find.byKey(_bodyKey));
}

void main() {
  testWidgets('body clears the bottom and lateral insets', (
    WidgetTester tester,
  ) async {
    final Rect rect = await _pumpBody(
      tester,
      padding: const EdgeInsets.only(left: 44, right: 44, bottom: 34),
    );

    expect(rect.left, 44.0);
    expect(rect.right, 756.0);
    expect(rect.bottom, 566.0);
  });

  testWidgets('a bottom navigation bar takes the bottom inset, not the body', (
    WidgetTester tester,
  ) async {
    final Rect rect = await _pumpBody(
      tester,
      padding: const EdgeInsets.only(left: 44, right: 44, bottom: 34),
      bottomNavigationBar: const SizedBox(height: 56),
    );

    expect(rect.bottom, 544.0);
  });

  testWidgets('a null body does not throw', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: SafeAreaScaffold(appBar: _TitleBar())),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('title'), findsOneWidget);
  });

  testWidgets('a keyboard inset shrinks the body', (WidgetTester tester) async {
    // A real MediaQuery derives padding from viewPadding minus viewInsets, so
    // padding.bottom is zero whenever the keyboard is up.
    final Rect rect = await _pumpBody(
      tester,
      padding: EdgeInsets.zero,
      viewInsets: const EdgeInsets.only(bottom: 300),
    );

    expect(rect.bottom, 300.0);
  });

  testWidgets('safeArea: false leaves the body uninset', (
    WidgetTester tester,
  ) async {
    final Rect rect = await _pumpBody(
      tester,
      padding: const EdgeInsets.only(left: 44, right: 44, bottom: 34),
      safeArea: false,
    );

    expect(rect.left, 0.0);
    expect(rect.bottom, 600.0);
  });
}
