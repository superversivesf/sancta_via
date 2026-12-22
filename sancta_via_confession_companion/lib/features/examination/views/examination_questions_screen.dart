import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sancta_via_shared_ui/sancta_via_shared_ui.dart';
import '../models/examination_model.dart';
import '../models/examination_response_status.dart';
import '../models/examination_session_model.dart';
import '../providers/examination_provider.dart';
import '../providers/examination_session_provider.dart';
import '../../../providers/confession_app_settings_provider.dart';
import '../../../providers/text_scaling_provider.dart';

class ExaminationQuestionsScreen extends ConsumerStatefulWidget {
  final String examinationId;
  final String categoryId;

  const ExaminationQuestionsScreen({
    required this.examinationId,
    required this.categoryId,
    super.key,
  });

  @override
  ConsumerState<ExaminationQuestionsScreen> createState() =>
      _ExaminationQuestionsScreenState();
}

class _ExaminationQuestionsScreenState
    extends ConsumerState<ExaminationQuestionsScreen> {
  String? _currentItemId;
  bool _initScheduled = false;
  final TextEditingController _noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Defer initialisation until the first frame so providers are ready;
    // also listen for delayed session restoration (e.g. deep-link with slow storage).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final session = ref.read(examinationSessionProvider);
      if (session != null) {
        _initCurrentItem(session);
      }
    });
  }

  /// Schedules initialization once per frame while the restored session (or
  /// its examination) is still arriving. Calling this from build lets the
  /// loaded-data path retry without a separate listener for every provider
  /// ordering.
  void _scheduleInit(ExaminationSession sessionState) {
    if (_currentItemId != null || _initScheduled) return;
    _initScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initScheduled = false;
      if (mounted && _currentItemId == null) {
        _initCurrentItem(sessionState);
      }
    });
  }

  void _initCurrentItem(ExaminationSession sessionState) {
    final examinationAsync = ref.read(
      examinationByIdProvider(sessionState.examinationId),
    );

    if (examinationAsync.value != null) {
      final examination = examinationAsync.value!;
      final category = _findCategory(examination, widget.categoryId);

      if (category == null) return;

      // If there's a saved position in this category, use it
      if (sessionState.currentCategoryId == category.id &&
          sessionState.currentItemId != null &&
          category.items.any((item) => item.id == sessionState.currentItemId)) {
        setState(() {
          _currentItemId = sessionState.currentItemId;
        });
      } else {
        // Otherwise start with the first item
        setState(() {
          _currentItemId = category.items.first.id;
        });
      }

      // Save the position
      ref
          .read(examinationSessionProvider.notifier)
          .updatePosition(category.id, _currentItemId!);
    }
  }

  ExaminationCategory? _findCategory(
    ExaminationModel examination,
    String categoryId,
  ) {
    for (final c in examination.categories) {
      if (c.id == categoryId) return c;
    }
    return null;
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sessionState = ref.watch(examinationSessionProvider);
    final textScaling = ref.watch(textScaleProvider);
    final showProgress = ref.watch(showProgressProvider);

    // Subscribe for session arrival/mutations (single listen, outside guard).
    ref.listen<ExaminationSession?>(examinationSessionProvider, (_, next) {
      if (next != null && mounted && _currentItemId == null) {
        _initCurrentItem(next);
      }
    });

    // Guard: session is nullable until SecureStorage restores it.
    if (sessionState == null) {
      return const SafeAreaScaffold(
        body: Center(
          child: CircularProgressIndicator(
            semanticsLabel: 'Loading examination',
          ),
        ),
      );
    }

    final examinationAsync = ref.watch(
      examinationByIdProvider(sessionState.examinationId),
    );

    // Retry initialization from the loaded-data path too: the session and
    // examination can resolve in either order, and a one-shot post-frame
    // callback may have run while the examination was still loading.
    if (_currentItemId == null) {
      _scheduleInit(sessionState);
    }

    return SafeAreaScaffold(
      appBar: AppBar(
        title: const Text('Examination'),
        actions: [
          // Save & Exit button
          TextButton.icon(
            icon: const Icon(Icons.save),
            label: const Text('Save & Exit'),
            onPressed: () {
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
      body: examinationAsync.when(
        data: (examination) {
          if (examination == null) {
            return const Center(child: Text('Examination not found'));
          }

          final category = _findCategory(examination, widget.categoryId);

          if (category == null) {
            return const Center(child: Text('Category not found'));
          }
          final items = category.items;

          if (_currentItemId == null ||
              !items.any((item) => item.id == _currentItemId)) {
            // If we haven't yet resolved a position and session just arrived,
            // show loading briefly rather than an error flash.
            if (_currentItemId == null) {
              return const Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Loading examination',
                ),
              );
            }
            return const Center(child: Text('Item not found'));
          }

          final currentItem = items.firstWhere(
            (item) => item.id == _currentItemId,
          );
          final currentIndex = items.indexWhere(
            (item) => item.id == _currentItemId,
          );
          final responseStatus =
              sessionState.itemResponses[currentItem.id] ??
              ExaminationResponseStatus.notReviewed;
          final note = sessionState.notes[currentItem.id] ?? '';

          // Set the note controller text if it's not already set
          if (_noteController.text != note) {
            _noteController.text = note;
          }

          return Column(
            children: [
              // Progress through this category
              if (showProgress)
                LinearProgressIndicator(
                  value: (currentIndex + 1) / items.length,
                ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Category title
                      Text(
                        category.title,
                        style: textScaling
                            .scaledTitleLarge(context)
                            .copyWith(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 32),

                      // Question number
                      Text(
                        'Question ${currentIndex + 1} of ${items.length}',
                        style: textScaling
                            .scaledBodySmall(context)
                            .copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),

                      // Question text
                      Text(
                        currentItem.text,
                        style: const TextStyle(fontSize: 20, height: 1.5),
                      ),

                      // Optional clarification
                      if (currentItem.clarification != null) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Theme.of(
                              context,
                            ).colorScheme.secondaryContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.info_outline,
                                color: Theme.of(context).colorScheme.secondary,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  currentItem.clarification!,
                                  style: TextStyle(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.secondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 32),

                      // Response buttons
                      Row(
                        children: [
                          // Need to Confess button
                          Expanded(
                            child: ElevatedButton.icon(
                              icon: Icon(
                                responseStatus ==
                                        ExaminationResponseStatus.needConfess
                                    ? Icons.check_circle
                                    : Icons.add_circle_outline,
                              ),
                              label: const Text('Need to Confess'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    responseStatus ==
                                        ExaminationResponseStatus.needConfess
                                    ? Theme.of(context).colorScheme.primary
                                    : null,
                                foregroundColor:
                                    responseStatus ==
                                        ExaminationResponseStatus.needConfess
                                    ? Theme.of(context).colorScheme.onPrimary
                                    : null,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                              ),
                              onPressed: () {
                                ref
                                    .read(examinationSessionProvider.notifier)
                                    .setResponseStatus(
                                      currentItem.id,
                                      ExaminationResponseStatus.needConfess,
                                    );
                              },
                            ),
                          ),
                          const SizedBox(width: 16),
                          // All Good button
                          Expanded(
                            child: OutlinedButton.icon(
                              icon: Icon(
                                responseStatus ==
                                        ExaminationResponseStatus.noIssue
                                    ? Icons.check_circle
                                    : Icons.check_circle_outline,
                              ),
                              label: const Text('This is OK'),
                              style: OutlinedButton.styleFrom(
                                backgroundColor:
                                    responseStatus ==
                                        ExaminationResponseStatus.noIssue
                                    ? Theme.of(
                                        context,
                                      ).colorScheme.secondaryContainer
                                    : null,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                              ),
                              onPressed: () {
                                ref
                                    .read(examinationSessionProvider.notifier)
                                    .setResponseStatus(
                                      currentItem.id,
                                      ExaminationResponseStatus.noIssue,
                                    );
                              },
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // Add note (only appears when "Need to Confess" is selected)
                      if (responseStatus ==
                          ExaminationResponseStatus.needConfess) ...[
                        const Text(
                          'Add a note (optional):',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _noteController,
                          decoration: const InputDecoration(
                            hintText: 'E.g., frequency, circumstances, etc.',
                            border: OutlineInputBorder(),
                          ),
                          maxLines: 3,
                          onChanged: (value) {
                            ref
                                .read(examinationSessionProvider.notifier)
                                .updateNote(currentItem.id, value);
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // The screen shell already owns the body inset; kept so the bar
              // still sits clear of the home indicator if it is ever hoisted
              // out of body.
              SafeArea(
                top: false, // Don't add top padding, we only want bottom
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Previous button
                      if (currentIndex > 0)
                        ElevatedButton.icon(
                          onPressed: () {
                            final prevItem = items[currentIndex - 1];
                            setState(() {
                              _currentItemId = prevItem.id;
                            });

                            // Save position
                            ref
                                .read(examinationSessionProvider.notifier)
                                .updatePosition(category.id, prevItem.id);
                          },
                          icon: const Icon(Icons.chevron_left),
                          label: const Text('Previous'),
                        )
                      else
                        const SizedBox(width: 100),

                      // Next button
                      ElevatedButton.icon(
                        onPressed: () {
                          if (currentIndex < items.length - 1) {
                            // Go to next question
                            final nextItem = items[currentIndex + 1];
                            setState(() {
                              _currentItemId = nextItem.id;
                            });

                            // Save position
                            ref
                                .read(examinationSessionProvider.notifier)
                                .updatePosition(category.id, nextItem.id);
                          } else {
                            // Last question in category - show completion dialog
                            _showCategoryCompletionDialog(
                              context,
                              examination,
                              category,
                            );
                          }
                        },
                        icon: const Icon(Icons.arrow_forward),
                        label: Text(
                          currentIndex < items.length - 1
                              ? 'Next'
                              : 'Complete Section',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(
            semanticsLabel: 'Loading examination',
          ),
        ),
        error: (error, _) => Center(
          child: Text(
            'Error loading examination: $error',
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      ),
    );
  }

  void _showCategoryCompletionDialog(
    BuildContext context,
    ExaminationModel examination,
    ExaminationCategory category,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Section Complete'),
        content: Text(
          'You have completed "${category.title}". What would you like to do next?',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop(); // Close dialog
              Navigator.of(context).pop(); // Go back to examination list
            },
            child: const Text('Finish for Now'),
          ),
          if (_hasNextCategory(examination, category))
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(); // Close dialog
                final nextCategory = _getNextCategory(examination, category);
                if (nextCategory != null) {
                  context.push(
                    '/examination/${examination.id}/category/${nextCategory.id}',
                  );
                }
              },
              child: const Text('Continue to Next Section'),
            ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop(); // Close dialog
              // Navigate to summary screen
              context.push('/examination/${examination.id}/summary');
            },
            child: const Text('View Summary'),
          ),
        ],
      ),
    );
  }

  bool _hasNextCategory(
    ExaminationModel examination,
    ExaminationCategory currentCategory,
  ) {
    final currentIndex = examination.categories.indexWhere(
      (c) => c.id == currentCategory.id,
    );
    return currentIndex < examination.categories.length - 1;
  }

  ExaminationCategory? _getNextCategory(
    ExaminationModel examination,
    ExaminationCategory currentCategory,
  ) {
    final currentIndex = examination.categories.indexWhere(
      (c) => c.id == currentCategory.id,
    );
    if (currentIndex < examination.categories.length - 1) {
      return examination.categories[currentIndex + 1];
    }
    return null;
  }
}
