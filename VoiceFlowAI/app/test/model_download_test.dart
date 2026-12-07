import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voiceflow_app/state/settings_controller.dart';
import 'package:voiceflow_app/state/voice_models_controller.dart';
import 'package:voiceflow_app/ui/settings_page.dart';
import 'package:voiceflow_core/voiceflow_core.dart';

import 'helpers.dart';
import 'voice_setup_test.dart' show FakeModels;

/// A download that the test steps through: it stops after each step until [next] is called.
class SteppedModels extends FakeModels {
  final _steps = StreamController<void>();
  late final StreamIterator<void> _gate = StreamIterator(_steps.stream);
  void next() => _steps.add(null);

  @override
  Future<void> install(
    ModelSpec s, {
    ModelProgress? onProgress,
    CancelToken? cancel,
  }) async {
    onProgress?.call(ModelPhase.downloading, 636, 636);
    await _gate.moveNext();
    onProgress?.call(ModelPhase.verifying, 300, 636);
    await _gate.moveNext();
    onProgress?.call(ModelPhase.extracting, 0, 636);
    onProgress?.call(ModelPhase.extracting, 190, 636);
    await _gate.moveNext();
    biggerInstalled = true;
    onProgress?.call(ModelPhase.done, 1, 1);
  }
}

/// 0.9.4: Ankit's phone showed "100%  Pause" for minutes after the 636 MB download finished,
/// because checking and unpacking showed nothing new. Each step now says what it is doing.
void main() {
  testWidgets(
    'Settings: after the download the card says Checking, then Unpacking, without Pause',
    (t) async {
      size(t, const Size(600, 2600));
      final s = Settings();
      final sc = SettingsController(s, () async {});
      addTearDown(sc.dispose);
      final fake = SteppedModels();
      final m = VoiceModelsController(fake, sc);
      addTearDown(m.dispose);
      await t.pumpWidget(
        host(SettingsPage(controller: sc, pick: () async => null, models: m)),
      );
      await t.pump();
      final big = fake.specs.last;
      final dl = find.byKey(Key('set-model-download-${big.id}'));
      await t.ensureVisible(dl);
      await t.tap(dl);
      await t.pump();
      final phase = find.byKey(Key('set-model-phase-${big.id}'));
      final pause = find.byKey(Key('set-model-pause-${big.id}'));
      expect(t.widget<Text>(phase).data, contains('Downloading… 100%'));
      expect(pause, findsOneWidget);

      fake.next();
      await t.pump();
      await t.pump();
      expect(t.widget<Text>(phase).data, contains('Checking the file… 47%'));
      expect(pause, findsNothing);

      fake.next();
      await t.pump();
      await t.pump();
      expect(t.widget<Text>(phase).data, contains('Unpacking… 29%'));
      expect(find.textContaining('Keep VoiceFlow open'), findsOneWidget);
      expect(pause, findsNothing);

      fake.next();
      await t.pumpAndSettle();
      expect(phase, findsNothing);
      expect(
        m.activeId,
        big.id,
      ); // downloaded from Settings: used straight away
      expect(find.text('In use'), findsOneWidget);
    },
  );
}
