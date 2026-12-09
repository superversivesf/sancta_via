import 'package:material_ui/material_ui.dart';
import 'package:flutter/widget_previews.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sancta_via_devotional_engine/sancta_via_devotional_engine.dart';
import 'package:sancta_via_devotionals/providers/session_player_provider.dart';
import 'package:sancta_via_devotionals/widgets/session/step_views.dart';

Future<void> _noop() async {}
Future<void> _noopInt(int value) async {}
Future<void> _noopString(String value) async {}
Future<void> _noopDate(String item, DateTime date) async {}
Future<void> _noopDuration(Duration duration) async {}

const SessionStepActions _previewActions = SessionStepActions(
  onAdvance: _noop,
  onRecord: _noopInt,
  onToggleCheckpoint: _noopString,
  onCheckpointDate: _noopDate,
  onTickReflection: _noopDuration,
);

Widget _stepPreview(SessionStep step) {
  final script = SessionScript(
    id: 'preview-script',
    steps: <SessionStep>[step],
  );
  final state = SessionPlayerState(
    session: SessionRunner.forState(script),
    script: script,
    status: SessionPlayerStatus.active,
    day: DateTime(2026, 12, 5),
    checkpoints: const <String, bool>{'communion': true},
    checkpointDates: <String, DateTime>{'communion': DateTime(2026, 12, 5)},
    fatimaPrayer: PrayerText(
      id: 'fatima',
      text: 'O my Jesus, forgive us our sins.',
      source: 'Traditional',
      license: 'Public domain',
    ),
  );

  return ProviderScope(
    child: MaterialApp(
      theme: ThemeData(useMaterial3: true),
      home: Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Consumer(
              builder: (context, ref, _) => sessionStepView(
                context: context,
                ref: ref,
                state: state,
                stepIndex: 0,
                actions: _previewActions,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

@Preview(name: 'Prayer', group: 'Session steps', size: Size(390, 844))
Widget sessionPrayerStepPreview() {
  return _stepPreview(
    PrayerStep(
      id: 'prayer',
      title: 'Morning Offering',
      text: PrayerText(
        id: 'offering',
        text: 'O Jesus, I offer you my day. Amen.',
        latin: 'Iesu, tibi offero diem meum. Amen.',
        source: 'Traditional',
        license: 'Public domain',
      ),
    ),
  );
}

@Preview(name: 'Rosary decade', group: 'Session steps', size: Size(390, 844))
Widget sessionBeadStepPreview() {
  return _stepPreview(
    BeadGroupStep(
      id: 'decade-1',
      title: 'The First Joyful Mystery',
      mysteryTitle: 'The Annunciation',
      mysteryFruit: 'Humility',
      hailMaryCount: 10,
      includeFatimaPrayer: true,
    ),
  );
}

@Preview(name: 'Repetition', group: 'Session steps', size: Size(390, 844))
Widget sessionRepetitionStepPreview() {
  return _stepPreview(
    RepetitionStep(
      id: 'mercy',
      title: 'Divine Mercy',
      count: 3,
      text: PrayerText(
        id: 'mercy-prayer',
        text: 'Holy God, Holy Mighty One, Holy Immortal One.',
        source: 'Traditional',
        license: 'Public domain',
      ),
    ),
  );
}

@Preview(name: 'Token leak guard', group: 'Session steps', size: Size(390, 844))
Widget sessionTokenLeakPreview() {
  return _stepPreview(
    PrayerStep(
      id: 'leaky',
      text: PrayerText(
        id: 'leaky-prayer',
        text: 'Unresolved {{token}}',
        source: 'Preview',
        license: 'Preview',
      ),
    ),
  );
}
