import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:confession_companion/features/examination/data/examinations.dart';
import 'package:confession_companion/features/examination/models/examination_session_model.dart';
import 'package:confession_companion/features/examination/providers/examination_provider.dart'
    as exam_provider;
import 'package:confession_companion/features/examination/repositories/examination_repository.dart';
import 'package:confession_companion/features/examination/views/examination_questions_screen.dart';
import 'package:confession_companion/previews/widget_previews.dart';
import 'package:confession_companion/providers/confession_app_settings_provider.dart';
import 'package:sancta_via_liturgical_calendar_riverpod/sancta_via_liturgical_calendar_riverpod.dart';

import '../../helpers/platform_mocks.dart';

/// Repository that delays getActiveSession to simulate slow SecureStorage.
class DelayedRepository extends ExaminationRepository {
  ExaminationSession? sessionToReturn;
  Duration delay;
  DelayedRepository({this.sessionToReturn, this.delay = Duration.zero});

  @override
  Future<ExaminationSession?> getActiveSession() async {
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    return sessionToReturn;
  }
}

Widget appWithDelayedSession({
  required DelayedRepository repository,
  required String examinationId,
  required String categoryId,
  List<Override> extraOverrides = const <Override>[],
}) {
  return ProviderScope(
    overrides: [
      currentLiturgicalDayProvider.overrideWith(
        (ref) =>
            LiturgicalCalendarService.getDayForDate(DateTime(2026, 11, 12)),
      ),
      examinationRepositoryProvider.overrideWith((ref) => repository),
      ...extraOverrides,
    ],
    child: MaterialApp(
      home: ExaminationQuestionsScreen(
        examinationId: examinationId,
        categoryId: categoryId,
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(const {});
    installConfessionPlatformMocks(TestDefaultBinaryMessengerBinding.instance);
  });

  testWidgets(
    'deep-link with delayed SecureStorage shows loading then content, not throw (Review Focus #1)',
    (tester) async {
      final exam = sampleExaminations.first;
      final categoryId = exam.categories.first.id;

      final session = ExaminationSession(
        examinationId: exam.id,
        currentCategoryId: categoryId,
        currentItemId: exam.categories.first.items.first.id,
      );

      final repository = DelayedRepository(
        sessionToReturn: session,
        delay: const Duration(seconds: 2),
      );

      await tester.pumpWidget(
        appWithDelayedSession(
          repository: repository,
          examinationId: exam.id,
          categoryId: categoryId,
          extraOverrides: <Override>[
            exam_provider.examinationByIdProvider.overrideWith((ref, id) async {
              await Future<void>.delayed(const Duration(milliseconds: 500));
              return exam;
            }),
          ],
        ),
      );

      await tester.pump();
      expect(
        find.bySemanticsLabel('Loading examination'),
        findsOneWidget,
        reason: 'must show loading while session restores',
      );

      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(milliseconds: 500));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      // The examination asset loads through a real platform future; let it
      // finish outside fake-async before asserting the restored content.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 500)),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(
        find.text(exam.categories.first.items.first.text),
        findsOneWidget,
        reason: 'the restored session must reach its first question',
      );
      expect(find.bySemanticsLabel('Loading examination'), findsNothing);
    },
  );

  testWidgets('progress visibility follows the setting', (tester) async {
    final exam = sampleExaminations.first;
    final categoryId = exam.categories.first.id;
    final session = ExaminationSession(
      examinationId: exam.id,
      currentCategoryId: categoryId,
      currentItemId: exam.categories.first.items.first.id,
    );

    await tester.pumpWidget(
      appWithDelayedSession(
        repository: DelayedRepository(sessionToReturn: session),
        examinationId: exam.id,
        categoryId: categoryId,
        extraOverrides: <Override>[
          showProgressProvider.overrideWith((ref) => false),
        ],
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 500));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('null session does not throw and shows loading indicator', (
    tester,
  ) async {
    final exam = sampleExaminations.first;
    // Immediate null (no timer) avoids pending Timer after dispose.
    final repository = DelayedRepository(sessionToReturn: null);

    await tester.pumpWidget(
      appWithDelayedSession(
        repository: repository,
        examinationId: exam.id,
        categoryId: exam.categories.first.id,
      ),
    );

    await tester.pump();
    expect(find.bySemanticsLabel('Loading examination'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('question preview renders the actual question', (tester) async {
    final exam = sampleExaminations.first;

    await tester.pumpWidget(examinationQuestionsPreview());
    await tester.pump();
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text(exam.categories.first.items.first.text), findsOneWidget);
  });

  test(
    'stale defaultExaminationId (deleted examination) does not crash list screen',
    () async {
      SharedPreferences.setMockInitialValues(const {});
      final container = ProviderContainer(
        overrides: [
          currentLiturgicalDayProvider.overrideWith(
            (ref) =>
                LiturgicalCalendarService.getDayForDate(DateTime(2026, 11, 12)),
          ),
        ],
      );
      addTearDown(container.dispose);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      await container
          .read(confessionAppSettingsProvider.notifier)
          .setDefaultExamination('non-existent-id');
      await Future<void>.delayed(const Duration(milliseconds: 50));

      // If repo still needs path_provider, mock it; but this test uses sample fallback.
      final exams = await container.read(
        exam_provider.examinationsProvider.future,
      );
      expect(exams, isNotEmpty);

      final defaultExam = container.read(
        exam_provider.defaultExaminationProvider,
      );
      expect(defaultExam, isNull);
    },
  );
}
