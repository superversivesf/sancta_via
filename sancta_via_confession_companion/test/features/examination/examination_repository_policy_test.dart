import 'dart:convert';

import 'package:confession_companion/features/examination/models/examination_session_model.dart';
import 'package:confession_companion/features/examination/repositories/examination_repository.dart';
import 'package:confession_companion/services/secure_storage_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/platform_mocks.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ExaminationRepository repository;

  setUp(() {
    installConfessionPlatformMocks(TestDefaultBinaryMessengerBinding.instance);
    repository = ExaminationRepository();
  });

  Future<void> seedCompleted(List<ExaminationSession> sessions) async {
    await SecureStorageService.saveCompletedExaminations(
      jsonEncode(<Map<String, dynamic>>[
        for (final session in sessions) session.toJson(),
      ]),
    );
  }

  Future<List<ExaminationSession>> completed() =>
      repository.getCompletedSessions();

  test('save-off clears the active session without archiving it', () async {
    final existing = ExaminationSession(
      id: 'existing',
      examinationId: 'ten-commandments',
    );
    await seedCompleted(<ExaminationSession>[existing]);
    final session = ExaminationSession(
      id: 'new',
      examinationId: 'ten-commandments',
    );
    await SecureStorageService.saveActiveExaminationSession(
      jsonEncode(session.toJson()),
    );

    await repository.completeSession(session, saveToHistory: false);

    expect(await repository.getActiveSession(), isNull);
    final history = await completed();
    expect(history.map((s) => s.id), <String>['existing']);
  });

  test(
    'save-on archives and prunes sessions past the retention window',
    () async {
      final now = DateTime.now();
      final expired = ExaminationSession(
        id: 'expired',
        examinationId: 'ten-commandments',
        createdAt: now.subtract(const Duration(days: 10)),
      );
      final recent = ExaminationSession(
        id: 'recent',
        examinationId: 'ten-commandments',
        createdAt: now.subtract(const Duration(days: 1)),
      );
      await seedCompleted(<ExaminationSession>[expired, recent]);
      final session = ExaminationSession(
        id: 'new',
        examinationId: 'ten-commandments',
      );
      await SecureStorageService.saveActiveExaminationSession(
        jsonEncode(session.toJson()),
      );

      await repository.completeSession(
        session,
        saveToHistory: true,
        historyRetentionDays: 7,
      );

      final history = await completed();
      expect(history.map((s) => s.id), containsAll(<String>['recent', 'new']));
      expect(history.map((s) => s.id), isNot(contains('expired')));
    },
  );
}
