import 'package:confession_companion/features/examination/data/examinations.dart';
import 'package:confession_companion/features/examination/models/examination_response_status.dart';
import 'package:confession_companion/features/examination/models/examination_session_model.dart';
import 'package:confession_companion/features/examination/providers/examination_provider.dart';
import 'package:confession_companion/features/examination/providers/examination_session_provider.dart';
import 'package:confession_companion/features/examination/repositories/examination_repository.dart';
import 'package:confession_companion/features/examination/views/examination_questions_screen.dart';
import 'package:confession_companion/providers/text_scaling_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class _PreviewRepository implements ExaminationRepository {
  _PreviewRepository(this.session);

  final ExaminationSession session;

  @override
  Future<ExaminationSession?> getActiveSession() async => session;

  @override
  Future<void> saveActiveSession(ExaminationSession session) async {}

  @override
  Future<void> completeSession(
    ExaminationSession session, {
    bool saveToHistory = true,
    int? historyRetentionDays,
  }) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError(
    'not used by the preview: ${invocation.memberName}',
  );
}

@Preview(
  name: 'Question and response',
  group: 'Examination',
  size: Size(390, 844),
)
Widget examinationQuestionsPreview() {
  final examination = sampleExaminations.first;
  final category = examination.categories.first;
  final item = category.items.first;
  final session = ExaminationSession(
    examinationId: examination.id,
    currentCategoryId: category.id,
    currentItemId: item.id,
    itemResponses: <String, ExaminationResponseStatus>{
      item.id: ExaminationResponseStatus.needConfess,
    },
    notes: <String, String>{item.id: 'A short note for confession.'},
  );

  return ProviderScope(
    overrides: <Override>[
      examinationRepositoryProvider.overrideWith(
        (ref) => _PreviewRepository(session),
      ),
      examinationsProvider.overrideWith((ref) async => sampleExaminations),
      examinationByIdProvider.overrideWith(
        (ref, id) async =>
            sampleExaminations.firstWhere((candidate) => candidate.id == id),
      ),
      textScaleProvider.overrideWith(
        (ref) => const TextScaling(baseFontSize: 18),
      ),
    ],
    child: MaterialApp(
      theme: ThemeData(useMaterial3: true),
      home: ExaminationQuestionsScreen(
        examinationId: examination.id,
        categoryId: category.id,
      ),
    ),
  );
}

@Preview(
  name: 'Large text',
  group: 'Examination',
  size: Size(390, 844),
  textScaleFactor: 1.5,
)
Widget examinationQuestionsLargeTextPreview() => examinationQuestionsPreview();
