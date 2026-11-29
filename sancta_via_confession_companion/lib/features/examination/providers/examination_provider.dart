import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/examination_model.dart';
import '../models/examination_session_model.dart';
import '../models/confession_item_model.dart';
import '../models/examination_response_status.dart';
import '../repositories/examination_repository.dart';
import 'examination_session_provider.dart';
import '../../../providers/confession_app_settings_provider.dart';
import '../../../utils/logger.dart';

// Re-export the repository provider for convenience
export '../repositories/examination_repository.dart'
    show examinationRepositoryProvider;

// Provider for available examinations
final examinationsProvider = FutureProvider<List<ExaminationModel>>((
  ref,
) async {
  final repository = ref.watch(examinationRepositoryProvider);
  return await repository.getExaminations();
});

// Provider for a specific examination by ID
final examinationByIdProvider =
    FutureProvider.family<ExaminationModel?, String>((ref, id) async {
      AppLogger.examination('examinationByIdProvider called with ID: $id');
      final repository = ref.watch(examinationRepositoryProvider);
      final result = await repository.getExaminationById(id);
      if (result == null) {
        AppLogger.examination('Examination with ID $id not found');
      } else {
        AppLogger.examination(
          'Successfully loaded examination: ${result.title}',
        );
      }
      return result;
    });

final examinationsUpdateProvider = FutureProvider<bool>((ref) async {
  final repository = ref.watch(examinationRepositoryProvider);
  return await repository.checkForUpdates();
});

// Provider to trigger examination updates
final examinationsUpdateTriggerProvider = FutureProvider.autoDispose<bool>((
  ref,
) async {
  final repository = ref.watch(examinationRepositoryProvider);
  final result = await repository.downloadUpdates();

  // Refresh examinations list if update successful
  if (result) {
    ref.invalidate(examinationsProvider);
  }

  return result;
});

// Provider for favorite examinations (derived from unified settings)
final favoriteExaminationsProvider = Provider<List<ExaminationModel>>((ref) {
  final examinations = ref.watch(examinationsProvider).value ?? [];
  final favoriteIds = ref
      .watch(confessionAppSettingsProvider)
      .favoriteExaminationIds;

  if (favoriteIds.isEmpty) {
    return [];
  }

  return examinations.where((exam) => favoriteIds.contains(exam.id)).toList();
});

// Provider for default examination (derived from unified settings)
final defaultExaminationProvider = Provider<ExaminationModel?>((ref) {
  final examinations = ref.watch(examinationsProvider).value ?? [];
  final defaultId = ref
      .watch(confessionAppSettingsProvider)
      .defaultExaminationId;

  if (defaultId == null) {
    return null;
  }

  try {
    return examinations.firstWhere((exam) => exam.id == defaultId);
  } catch (e) {
    return null;
  }
});

final completedExaminationsProvider = FutureProvider<List<ExaminationSession>>((
  ref,
) async {
  final repository = ref.watch(examinationRepositoryProvider);
  return await repository.getCompletedSessions();
});

// Provider for generating confession items from current session
final confessionItemsProvider = Provider<List<ConfessionItem>>((ref) {
  final session = ref.watch(examinationSessionProvider);
  final examinationAsync = ref.watch(examinationsProvider);

  if (session == null || !examinationAsync.hasValue) {
    return [];
  }

  final examinations = examinationAsync.value ?? [];
  final examination = examinations
      .where((exam) => exam.id == session.examinationId)
      .cast<ExaminationModel?>()
      .firstWhere((e) => e != null, orElse: () => null);

  if (examination == null) {
    return [];
  }

  final List<ConfessionItem> items = [];

  for (final category in examination.categories) {
    for (final item in category.items) {
      final status = session.itemResponses[item.id];
      if (status == ExaminationResponseStatus.needConfess) {
        items.add(
          ConfessionItem.fromExaminationItem(
            itemText: item.text,
            note: session.notes[item.id],
            isMortal: false,
          ),
        );
      }
    }
  }

  return items;
});

// Provider for a specific completed session
final completedSessionProvider =
    FutureProvider.family<ExaminationSession?, String>((ref, id) async {
      final repository = ref.watch(examinationRepositoryProvider);
      final sessions = await repository.getCompletedSessions();

      final matchingSessions = sessions.where((s) => s.id == id).toList();
      return matchingSessions.isNotEmpty ? matchingSessions.first : null;
    });

// Provider for generating confession items from a completed session
final completedSessionItemsProvider =
    Provider.family<List<ConfessionItem>, String>((ref, sessionId) {
      final sessionAsync = ref.watch(completedSessionProvider(sessionId));

      if (!sessionAsync.hasValue || sessionAsync.value == null) {
        return [];
      }

      final session = sessionAsync.value!;
      final examinationAsync = ref.watch(
        examinationByIdProvider(session.examinationId),
      );

      if (!examinationAsync.hasValue || examinationAsync.value == null) {
        return [];
      }

      final examination = examinationAsync.value!;
      final List<ConfessionItem> items = [];

      for (final category in examination.categories) {
        for (final item in category.items) {
          final status = session.itemResponses[item.id];
          if (status == ExaminationResponseStatus.needConfess) {
            items.add(
              ConfessionItem.fromExaminationItem(
                itemText: item.text,
                note: session.notes[item.id],
                isMortal: false,
              ),
            );
          }
        }
      }

      return items;
    });
