import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sancta_via_liturgical_calendar_riverpod/sancta_via_liturgical_calendar_riverpod.dart';
import 'package:novena_companion/config/routes.dart';
import 'package:novena_companion/main.dart';
import 'package:novena_companion/services/auth_service.dart';

import '../helpers/platform_mocks.dart';

class MockAuthWithPin extends AuthService {
  @override
  Future<bool> hasPinCode() async => true;

  @override
  bool get isAuthenticated => false;
}

class MockAuthFailing extends AuthService {
  @override
  Future<bool> hasPinCode() async {
    throw Exception('secure storage read failed');
  }

  @override
  bool get isAuthenticated => false;
}

class MockAuthNoPin extends AuthService {
  @override
  Future<bool> hasPinCode() async => false;

  @override
  bool get isAuthenticated => false;
}

Widget _appWithRouter(GoRouter router, AuthService mockAuth) {
  return ProviderScope(
    overrides: [
      authServiceProvider.overrideWithValue(mockAuth),
      currentDateProvider.overrideWith(
        (ref) => Stream.value(DateTime(2026, 11, 12)),
      ),
    ],
    child: NovenaCompanionApp(router: router),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(const {});
    installNovenaPlatformMocks(TestDefaultBinaryMessengerBinding.instance);
  });

  testWidgets('router redirects to /auth when PIN is configured', (
    tester,
  ) async {
    final mockAuth = MockAuthWithPin();
    final router = createAppRouter(mockAuth);

    await tester.pumpWidget(_appWithRouter(router, mockAuth));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    // PinAuthScreen opens a modal animation that never settles; use bounded pumps.
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(router.routeInformationProvider.value.uri.path, '/auth');
  });

  testWidgets('router shows error/retry when secure storage read fails', (
    tester,
  ) async {
    final mockAuth = MockAuthFailing();
    final router = createAppRouter(mockAuth);

    await tester.pumpWidget(_appWithRouter(router, mockAuth));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(router.routeInformationProvider.value.uri.path, '/error');
    expect(find.text('Secure storage unavailable'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('router goes to Home when no PIN configured', (tester) async {
    final mockAuth = MockAuthNoPin();
    final router = createAppRouter(mockAuth);

    await tester.pumpWidget(_appWithRouter(router, mockAuth));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(router.routeInformationProvider.value.uri.path, '/');
    expect(find.text('Novena Companion'), findsOneWidget);
  });
}
