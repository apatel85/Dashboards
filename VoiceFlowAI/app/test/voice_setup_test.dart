import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voiceflow_app/app.dart';
import 'package:voiceflow_app/state/settings_controller.dart';
import 'package:voiceflow_app/state/speech_models.dart';
import 'package:voiceflow_app/state/voice_models_controller.dart';
import 'package:voiceflow_app/state/voice_setup_controller.dart';
import 'package:voiceflow_app/ui/dictionary_page.dart';
import 'package:voiceflow_app/ui/legal_page.dart';
import 'package:voiceflow_app/ui/shell.dart';
import 'package:voiceflow_app/ui/voice_setup_page.dart';
import 'package:voiceflow_core/voiceflow_core.dart';

import 'helpers.dart';

/// A fake device: "records" one second of silence and "hears" whatever [heard] says for the
/// sentence being read (by default the sentence itself, with one product name misheard).
class FakePort implements VoiceSetupPort {
  FakePort({this.biggerHearsPerfectly = true});
  final bool biggerHearsPerfectly;
  final recordings = <int, Uint8List>{};
  final _stream = <StreamController<Uint8List>>[];
  int reading = 0;
  bool deleted = false;
  final transcribedWith = <String?>[];

  String _mishear(String s) => s
      .replaceAll('Supabase', 'super base')
      .replaceAll('Claude', 'cloud')
      .replaceAll('vans', 'fans');

  @override
  Stream<Uint8List> record() {
    final c = StreamController<Uint8List>();
    _stream.add(c);
    c.add(Uint8List(32000)); // one second
    return c.stream;
  }

  @override
  Future<void> stopRecording() async {
    for (final c in _stream) {
      await c.close();
    }
    _stream.clear();
  }

  @override
  Future<String> transcribe(Uint8List pcm, {String? modelId}) async {
    transcribedWith.add(modelId);
    final s = voiceSetupSentences[modelId == null ? reading : _next++];
    return modelId != null && biggerHearsPerfectly ? s : _mishear(s);
  }

  int _next = 0;

  @override
  Future<void> save(int index, Uint8List pcm) async {
    recordings[index] = pcm;
    reading = index + 1;
  }

  @override
  Future<Map<int, Uint8List>> saved() async {
    _next = 0;
    return recordings;
  }

  @override
  Future<void> deleteAll() async {
    deleted = true;
    recordings.clear();
  }
}

class FakeModels implements SpeechModelsPort {
  FakeModels({this.biggerInstalled = false});
  bool biggerInstalled;
  bool failNext = false;
  final deleted = <String>[];
  static ModelSpec spec(String id, String label) => ModelSpec(
    id: id,
    lang: 'en',
    url: 'https://example.invalid/$id',
    sha256: '0' * 64,
    sizeMb: id == 'big' ? 636 : 160,
    license: 'MIT',
    files: const ['e-encoder.onnx', 'd-decoder.onnx', 't-tokens.txt'],
    label: label,
    note: '$label note',
  );
  @override
  final specs = [spec('std', 'Standard'), spec('big', 'More accurate')];
  @override
  String get standardId => 'std';
  @override
  bool installed(ModelSpec s) => s.id == 'std' || biggerInstalled;
  @override
  Future<void> install(
    ModelSpec s, {
    ModelProgress? onProgress,
    CancelToken? cancel,
  }) async {
    onProgress?.call(ModelPhase.downloading, 50, 100);
    if (failNext) throw StateError('network');
    onProgress?.call(ModelPhase.extracting, 0, 1);
    biggerInstalled = true;
  }

  @override
  Future<void> delete(ModelSpec s) async {
    deleted.add(s.id);
    biggerInstalled = false;
  }
}

void main() {
  group('voice setup controller', () {
    late Settings settings;
    late SettingsController sc;
    setUp(() {
      settings = Settings();
      sc = SettingsController(settings, () async {});
    });

    Future<void> read(VoiceSetupController c, int n) async {
      for (var i = 0; i < n; i++) {
        await c.toggleRecord();
        await c.toggleRecord();
      }
    }

    test(
      'nothing records before consent; finishing needs 5 sentences',
      () async {
        final c = VoiceSetupController(port: FakePort(), settings: sc);
        c.start();
        expect(c.stage, VoiceSetupStage.intro);
        c.setConsent(true);
        c.start();
        expect(c.stage, VoiceSetupStage.reading);
        await read(c, 4);
        expect(c.canFinish, isFalse);
        await read(c, 1);
        expect(c.canFinish, isTrue);
        await c.finish();
        expect(c.stage, VoiceSetupStage.result);
      },
    );

    test(
      'score and fixes: safe fixes start ticked, everyday ones do not',
      () async {
        final port = FakePort();
        final c = VoiceSetupController(port: port, settings: sc);
        c
          ..setConsent(true)
          ..start();
        await read(
          c,
          6,
        ); // sentences 1-6: "vans", "Claude", "Supabase" are misheard
        await c.finish();
        final r = c.result!;
        expect(r.accuracy, lessThan(1));
        final byHeard = {for (final f in r.fixes) f.heard: f};
        expect(byHeard['super base']!.expected, 'Supabase');
        expect(c.keepFixes, contains(byHeard['super base']));
        expect(byHeard['cloud']!.safe, isFalse);
        expect(c.keepFixes, isNot(contains(byHeard['cloud'])));
        expect(
          port.recordings.length,
          6,
          reason: 'kept on the device for re-checking',
        );

        await c.save();
        expect(settings.voiceSetupDone, isTrue);
        expect(settings.voiceSetupAccuracy, r.accuracy);
        expect(settings.corrections['super base'], 'Supabase');
        expect(settings.corrections.containsKey('cloud'), isFalse);
        expect(settings.dictionary, containsAll(['Supabase']));
      },
    );

    test('a too-short tap asks again and does not move on', () async {
      final port = _ShortPort();
      final c = VoiceSetupController(port: port, settings: sc)
        ..setConsent(true)
        ..start();
      await c.toggleRecord();
      await c.toggleRecord();
      expect(c.error, 'short');
      expect(c.index, 0);
      expect(c.heard, isEmpty);
    });

    test('the bigger model is used only if it hears you better', () async {
      final models = FakeModels(biggerInstalled: true);
      final c = VoiceSetupController(
        port: FakePort(),
        settings: sc,
        biggerModelId: 'big',
        biggerInstalled: () => models.biggerInstalled,
      )..setConsent(true);
      c.start();
      await read(c, 6);
      await c.finish();
      await c.compareWithBigger();
      expect(c.biggerAccuracy, 1.0);
      expect(c.switchedToBigger, isTrue);
      expect(settings.speechModelId, 'big');
      expect(c.result!.fixes, isEmpty, reason: 'fixes follow the model in use');

      // And it stays on the standard model when the bigger one is no better.
      final s2 = Settings();
      final c2 = VoiceSetupController(
        port: FakePort(biggerHearsPerfectly: false),
        settings: SettingsController(s2, () async {}),
        biggerModelId: 'big',
        biggerInstalled: () => true,
      )..setConsent(true);
      c2.start();
      await read(c2, 6);
      await c2.finish();
      await c2.compareWithBigger();
      expect(c2.switchedToBigger, isFalse);
      expect(s2.speechModelId, '');
    });
  });

  group('speech models controller', () {
    test('download, use, and remove the optional model', () async {
      final s = Settings();
      final sc = SettingsController(s, () async {});
      final fake = FakeModels();
      final m = VoiceModelsController(fake, sc);
      expect(m.activeId, 'std');
      final big = m.bigger!;
      await m.download(big, useWhenDone: true);
      expect(fake.biggerInstalled, isTrue);
      expect(s.speechModelId, 'big');
      expect(m.activeId, 'big');
      await m.use(m.specs.first);
      expect(s.speechModelId, '');
      await m.use(big);
      await m.remove(big);
      expect(fake.deleted, ['big']);
      expect(s.speechModelId, '', reason: 'falls back to the standard model');
      expect(m.activeId, 'std');
    });

    test('a failed download says so and changes nothing', () async {
      final s = Settings();
      final fake = FakeModels()..failNext = true;
      final m = VoiceModelsController(fake, SettingsController(s, () async {}));
      await m.download(m.bigger!, useWhenDone: true);
      expect(m.errorFor, 'big');
      expect(m.downloadingId, isNull);
      expect(s.speechModelId, '');
    });

    test('a chosen model that is not installed falls back to standard', () {
      final s = Settings()..speechModelId = 'big';
      final m = VoiceModelsController(
        FakeModels(),
        SettingsController(s, () async {}),
      );
      expect(m.activeId, 'std');
    });
  });

  group('screens', () {
    testWidgets('voice setup: consent first, then read, then save', (t) async {
      size(t, const Size(700, 1400));
      final s = Settings();
      final sc = SettingsController(s, () async {});
      final c = VoiceSetupController(port: FakePort(), settings: sc);
      await t.pumpWidget(host(VoiceSetupPage(controller: c)));
      final start = find.byKey(const Key('vs-start'));
      expect(t.widget<FilledButton>(start).onPressed, isNull);
      expect(find.byKey(const Key('vs-privacy')), findsOneWidget);
      await t.tap(find.byKey(const Key('vs-consent')));
      await t.pump();
      await t.tap(start);
      await t.pump();
      expect(find.text('Sentence 1 of 20'), findsOneWidget);
      for (var i = 0; i < 5; i++) {
        await t.tap(find.byKey(const Key('vs-record')));
        await t.pump();
        expect(
          find.text('Stop'),
          findsOneWidget,
          reason: 'button answers at once',
        );
        // Stopping awaits the microphone stream closing, which needs real async.
        await t.runAsync(c.stopAndTranscribe);
        await t.pump();
        expect(c.index, i + 1);
      }
      expect(find.byKey(const Key('vs-last-heard')), findsOneWidget);
      await t.tap(find.byKey(const Key('vs-finish')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('vs-score')), findsOneWidget);
      await t.ensureVisible(find.byKey(const Key('vs-save')));
      await t.tap(find.byKey(const Key('vs-save')));
      await t.pumpAndSettle();
      expect(s.voiceSetupDone, isTrue);
    });

    testWidgets('dictionary: add and remove words and fixes, with undo', (
      t,
    ) async {
      size(t, const Size(800, 1200));
      final s = Settings();
      final sc = SettingsController(s, () async {});
      await t.pumpWidget(
        host(DictionaryPage(settings: sc, onVoiceSetup: () {})),
      );
      expect(find.byKey(const Key('dict-voice-setup')), findsOneWidget);
      await t.enterText(find.byKey(const Key('dict-word')), ' Supabase ');
      await t.tap(find.byKey(const Key('dict-add-word')));
      await t.pump();
      expect(s.dictionary, ['Supabase']);
      await t.enterText(find.byKey(const Key('dict-heard')), 'Super Base');
      await t.enterText(find.byKey(const Key('dict-write')), 'Supabase');
      await t.tap(find.byKey(const Key('dict-add-fix')));
      await t.pump();
      expect(s.corrections, {'super base': 'Supabase'});
      await t.tap(find.byTooltip('Remove').last);
      await t.pump();
      expect(s.corrections, isEmpty);
      await t.pumpAndSettle(); // the snackbar slides in
      await t.tap(find.text('Undo'));
      await t.pump();
      expect(s.corrections, {'super base': 'Supabase'});
    });

    testWidgets('legal: Continue waits for the box; the documents open', (
      t,
    ) async {
      size(t, const Size(700, 1200));
      var accepted = 0;
      await t.pumpWidget(
        host(
          LegalAcceptPage(
            onAccept: () async => accepted++,
            load: (d) async =>
                '# Title\n\nDRAFT ${d.name}\n\n## Section\n\n- point',
          ),
        ),
      );
      final go = find.byKey(const Key('legal-continue'));
      expect(t.widget<FilledButton>(go).onPressed, isNull);
      await t.tap(find.byKey(const Key('legal-open-privacy')));
      await t.pumpAndSettle();
      expect(find.text('DRAFT privacy'), findsOneWidget);
      expect(find.text('Section'), findsOneWidget);
      await t.pageBack();
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('legal-agree')));
      await t.pump();
      await t.tap(go);
      await t.pump();
      expect(accepted, 1);
    });

    testWidgets('legal: agree and Continue stay on screen on a small phone', (
      t,
    ) async {
      size(t, const Size(320, 480));
      t.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await t.pumpWidget(
        host(LegalAcceptPage(onAccept: () async {}, load: (d) async => '')),
      );
      await t.pumpAndSettle();
      // No scrolling: both controls are hit-testable as soon as the page opens.
      expect(
        find.byKey(const Key('legal-agree')).hitTestable(),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('legal-continue')).hitTestable(),
        findsOneWidget,
      );
      expect(t.takeException(), isNull);
    });

    testWidgets('the app asks for agreement once, then opens normally', (
      t,
    ) async {
      size(t, const Size(1000, 900));
      final c = await makeController(t);
      final s = Settings();
      final sc = SettingsController(s, () async {});
      await t.pumpWidget(VoiceFlowApp(controller: c, settingsController: sc));
      await t.pump();
      expect(find.byType(LegalAcceptPage), findsOneWidget);
      expect(find.byType(AppShell), findsNothing);
      await t.tap(find.byKey(const Key('legal-agree')));
      await t.pump();
      await t.tap(find.byKey(const Key('legal-continue')));
      await t.pumpAndSettle();
      expect(s.legalAcceptedVersion, kLegalVersion);
      expect(find.byType(AppShell), findsOneWidget);
    });

    testWidgets(
      'Dictionary is a real page on desktop, two taps away on a phone',
      (t) async {
        size(t, const Size(1000, 900));
        final c = await makeController(t);
        final sc = SettingsController(Settings(), () async {});
        await t.pumpWidget(
          host(AppShell(controller: c, settingsController: sc)),
        );
        await t.tap(find.text('Dictionary').first);
        await t.pumpAndSettle();
        expect(find.byType(DictionaryPage), findsOneWidget);
        expect(find.textContaining('Not built yet'), findsNothing);

        size(t, const Size(400, 900));
        await t.pumpWidget(
          host(AppShell(controller: c, settingsController: sc)),
        );
        await t.pumpAndSettle();
        await t.tap(find.text('Settings').last); // tap 1
        await t.pumpAndSettle();
        final open = find.byKey(const Key('set-dictionary'));
        await t.ensureVisible(open);
        await t.tap(open); // tap 2
        await t.pumpAndSettle();
        expect(find.byType(DictionaryPage), findsOneWidget);
      },
    );

    test(
      'the legal drafts ship with the app and say they are drafts',
      () async {
        TestWidgetsFlutterBinding.ensureInitialized();
        for (final d in LegalDoc.values) {
          final text = await loadLegalAsset(d);
          expect(text, contains('DRAFT for legal review'), reason: d.name);
          expect(
            text,
            isNot(contains('@')),
            reason: 'no real contact details in the public repo',
          );
        }
        expect(await loadLegalAsset(LegalDoc.privacy), contains('Gemini'));
      },
    );
  });
}

class _ShortPort extends FakePort {
  @override
  Stream<Uint8List> record() {
    final c = StreamController<Uint8List>()..add(Uint8List(100));
    _stream.add(c);
    return c.stream;
  }
}
