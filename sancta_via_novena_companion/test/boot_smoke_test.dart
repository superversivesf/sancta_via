import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sancta_via_liturgical_calendar_riverpod/sancta_via_liturgical_calendar_riverpod.dart';

import 'package:novena_companion/config/routes.dart';
import 'package:novena_companion/main.dart';

import 'helpers/platform_mocks.dart';
import 'helpers/pump.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(const {});
    installNovenaPlatformMocks(TestDefaultBinaryMessengerBinding.instance);
  });

  testWidgets('app boots and renders the home screen', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentDateProvider.overrideWith(
            (ref) => Stream.value(DateTime(2026, 11, 12)),
          ),
        ],
        child: const NovenaCompanionApp(),
      ),
    );
    // Proof migration for task-11: pumpUntil replaces pumpAndSettle so
    // perpetual spinners cannot hang this test; follow-up tickets the
    // remaining 80 pumpAndSettle sites.
    await pumpUntil(
      tester,
      () => find.byType(MaterialApp).evaluate().isNotEmpty,
    );

    expect(find.byType(MaterialApp), findsOneWidget);
  });

  testWidgets('principal routes are reachable', (tester) async {
    late GoRouter router;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentDateProvider.overrideWith(
            (ref) => Stream.value(DateTime(2026, 11, 12)),
          ),
        ],
        child: Consumer(
          builder: (context, ref, _) {
            router = ref.watch(appRouterProvider);
            return NovenaCompanionApp(router: router);
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    // The database-backed routes keep async work alive; bounded pumping
    // proves the router mounted the screens instead of waiting for an
    // artificial quiescence.
    router.go('/novenas');
    await tester.pump();
    for (var i = 0; i < 24; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text('Page Not Found'), findsNothing);

    router.go('/settings');
    await tester.pump();
    for (var i = 0; i < 24; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text('Page Not Found'), findsNothing);

    router.go('/');
    await tester.pumpAndSettle();
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
