import 'package:confession_companion/features/examination/data/examinations.dart';
import 'package:confession_companion/features/examination/models/examination_response_status.dart';
import 'package:confession_companion/features/examination/models/examination_session_model.dart';
import 'package:confession_companion/features/examination/providers/examination_provider.dart'
    as exam_provider;
import 'package:confession_companion/features/examination/repositories/examination_repository.dart';
import 'package:confession_companion/features/examination/views/examination_summary_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sancta_via_liturgical_calendar_riverpod/sancta_via_liturgical_calendar_riverpod.dart';

class _FakeRepository implements ExaminationRepository {
  _FakeRepository(this.session);

  ExaminationSession? session;

  @override
  Future<ExaminationSession?> getActiveSession() async => session;

  @override
  Future<void> completeSession(
    ExaminationSession session, {
    bool saveToHistory = true,
    int? historyRetentionDays,
  }) async {
    this.session = null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError(
    'not covered by the fake: ${invocation.memberName}',
  );
}

GoRouter _router(String examinationId) {
  return GoRouter(
    initialLocation: '/examination/$examinationId/summary',
    routes: <RouteBase>[
      GoRoute(
        path: '/',
        builder: (BuildContext context, GoRouterState state) =>
            const Scaffold(body: Text('Home screen')),
      ),
      GoRoute(
        path: '/examination/:id/summary',
        builder: (BuildContext context, GoRouterState state) =>
            ExaminationSummaryScreen(
              examinationId: state.pathParameters['id']!,
            ),
      ),
    ],
  );
}

Future<void> _pumpSummary(
  WidgetTester tester, {
  required ExaminationSession? session,
  required String examinationId,
}) async {
  final repository = _FakeRepository(session);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentLiturgicalDayProvider.overrideWith(
          (ref) =>
              LiturgicalCalendarService.getDayForDate(DateTime(2026, 12, 5)),
        ),
        examinationRepositoryProvider.overrideWith((ref) => repository),
        exam_provider.examinationsProvider.overrideWith(
          (ref) async => sampleExaminations,
        ),
        exam_provider.examinationByIdProvider.overrideWith(
          (ref, id) async => sampleExaminations.firstWhere(
            (examination) => examination.id == id,
          ),
        ),
      ],
      child: MaterialApp.router(routerConfig: _router(examinationId)),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  final examination = sampleExaminations.first;

  testWidgets('missing session shows an explicit error and Home action', (
    tester,
  ) async {
    await _pumpSummary(tester, session: null, examinationId: examination.id);

    expect(find.text('No active examination'), findsOneWidget);
    await tester.tap(find.text('Back to Home'));
    await tester.pumpAndSettle();
    expect(find.text('Home screen'), findsOneWidget);
  });

  testWidgets('a session for another examination shows an explicit error', (
    tester,
  ) async {
    await _pumpSummary(
      tester,
      session: ExaminationSession(
        examinationId: 'another-examination',
        currentCategoryId: examination.categories.first.id,
        currentItemId: examination.categories.first.items.first.id,
      ),
      examinationId: examination.id,
    );

    expect(find.text('No active examination'), findsOneWidget);
  });

  testWidgets('completion navigates to Home instead of popping the stack', (
    tester,
  ) async {
    final item = examination.categories.first.items.first;
    await _pumpSummary(
      tester,
      session: ExaminationSession(
        examinationId: examination.id,
        currentCategoryId: examination.categories.first.id,
        currentItemId: item.id,
        itemResponses: <String, ExaminationResponseStatus>{
          item.id: ExaminationResponseStatus.needConfess,
        },
      ),
      examinationId: examination.id,
    );

    await tester.tap(find.text('Complete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Complete').last);
    await tester.pumpAndSettle();

    expect(find.text('Home screen'), findsOneWidget);
  });
}
