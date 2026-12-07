import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:voiceflow_core/voiceflow_core.dart';

import 'settings_controller.dart';

/// What the voice setup needs from the device (faked in tests).
abstract class VoiceSetupPort {
  /// Starts the microphone: 16 kHz mono PCM16 chunks until [stopRecording].
  Stream<Uint8List> record();
  Future<void> stopRecording();

  /// Text the speech model hears in [pcm]; [modelId] null = the model dictation uses now.
  Future<String> transcribe(Uint8List pcm, {String? modelId});

  /// Recordings stay on this device, in the app's own folder, until deleted.
  Future<void> save(int index, Uint8List pcm);
  Future<Map<int, Uint8List>> saved();
  Future<void> deleteAll();
}

/// Keeps the setup's recordings as WAV files in the app's private folder.
class DeviceVoiceSetupPort implements VoiceSetupPort {
  DeviceVoiceSetupPort({
    required this.dir,
    required this.mic,
    required this.transcribeWith,
  });
  final Directory dir;
  final AudioSource mic;
  final Future<String> Function(Uint8List pcm, String? modelId) transcribeWith;

  @override
  Stream<Uint8List> record() => mic.start();
  @override
  Future<void> stopRecording() => mic.stop();
  @override
  Future<String> transcribe(Uint8List pcm, {String? modelId}) =>
      transcribeWith(pcm, modelId);

  File _file(int i) => File('${dir.path}/sentence_${i + 1}.wav');

  @override
  Future<void> save(int index, Uint8List pcm) async {
    await dir.create(recursive: true);
    await _file(index).writeAsBytes(encodeWav(pcm), flush: true);
  }

  @override
  Future<Map<int, Uint8List>> saved() async {
    final out = <int, Uint8List>{};
    for (var i = 0; i < voiceSetupSentences.length; i++) {
      final f = _file(i);
      if (f.existsSync()) {
        try {
          out[i] = parseWav(await f.readAsBytes()).bytes;
        } catch (_) {}
      }
    }
    return out;
  }

  @override
  Future<void> deleteAll() async {
    if (dir.existsSync()) await dir.delete(recursive: true);
  }
}

enum VoiceSetupStage { intro, reading, result, comparing }

/// The optional 2 to 3 minute voice setup: read short sentences, see how well the app hears you,
/// keep the word fixes you want, and try the more accurate model on the same recordings.
class VoiceSetupController extends ChangeNotifier {
  VoiceSetupController({
    required this.port,
    required this.settings,
    this.biggerModelId,
    this.biggerInstalled,
    this.maxSeconds = 15,
  });

  final VoiceSetupPort port;
  final SettingsController settings;

  /// The optional more accurate model, if the app has one, and whether it is downloaded.
  final String? biggerModelId;
  final bool Function()? biggerInstalled;

  /// Each sentence stops recording by itself after this long.
  final int maxSeconds;

  VoiceSetupStage stage = VoiceSetupStage.intro;
  bool consent = false;
  int index = 0;
  bool recording = false, transcribing = false;
  String? error;

  /// What the model wrote for each sentence read (by sentence number).
  final Map<int, String> heard = {};

  VoiceSetupResult? result;

  /// Accuracy with the standard model and with the bigger one, after a comparison.
  double? standardAccuracy, biggerAccuracy;
  bool switchedToBigger = false;

  final Set<VoiceFix> keepFixes = {};
  final Set<String> keepTerms = {};
  bool saved = false;

  final _chunks = BytesBuilder(copy: false);
  StreamSubscription<Uint8List>? _sub;
  Timer? _limit;

  List<String> get sentences => voiceSetupSentences;
  int get total => sentences.length;
  String get sentence => sentences[index];
  bool get canFinish => heard.length >= voiceSetupMinimum;
  bool get canCompare =>
      biggerModelId != null && settings.settings.speechModelId != biggerModelId;

  void setConsent(bool v) {
    consent = v;
    notifyListeners();
  }

  void start() {
    if (!consent) return;
    stage = VoiceSetupStage.reading;
    notifyListeners();
  }

  Future<void> toggleRecord() => recording ? stopAndTranscribe() : _record();

  Future<void> _record() async {
    if (transcribing || stage != VoiceSetupStage.reading) return;
    error = null;
    _chunks.clear();
    recording = true;
    notifyListeners(); // the button changes at once; the mic starts behind it
    _sub = port.record().listen(
      _chunks.add,
      onError: (Object _) {
        error = 'mic';
        recording = false;
        _limit?.cancel();
        notifyListeners();
      },
    );
    _limit = Timer(Duration(seconds: maxSeconds), () {
      if (recording) unawaited(stopAndTranscribe());
    });
  }

  Future<void> stopAndTranscribe() async {
    if (!recording) return;
    _limit?.cancel();
    recording = false;
    transcribing = true;
    notifyListeners();
    await port.stopRecording();
    await _sub?.cancel();
    _sub = null;
    final pcm = _chunks.takeBytes();
    try {
      // Under half a second is a tap, not a reading: ask again.
      if (pcm.length < 16000) {
        error = 'short';
        return;
      }
      final text = await port.transcribe(pcm);
      heard[index] = text;
      await port.save(index, pcm);
      if (index < total - 1) {
        index++;
      } else {
        await finish();
      }
    } catch (_) {
      error = 'model';
    } finally {
      transcribing = false;
      notifyListeners();
    }
  }

  /// Leaves this sentence unread and moves on.
  void skipSentence() {
    if (recording || transcribing) return;
    if (index < total - 1) {
      index++;
      notifyListeners();
    } else if (canFinish) {
      unawaited(finish());
    }
  }

  List<(String, String)> _pairs(Map<int, String> h) => [
    for (final e in h.entries) (sentences[e.key], e.value),
  ];

  Future<void> finish() async {
    if (recording) await stopAndTranscribe();
    if (!canFinish) return;
    _setResult(scoreVoiceSetup(_pairs(heard)));
    stage = VoiceSetupStage.result;
    notifyListeners();
  }

  void _setResult(VoiceSetupResult r) {
    result = r;
    keepFixes
      ..clear()
      ..addAll(r.fixes.where((f) => f.safe));
    keepTerms
      ..clear()
      ..addAll(r.terms);
  }

  void toggleFix(VoiceFix f) {
    keepFixes.contains(f) ? keepFixes.remove(f) : keepFixes.add(f);
    notifyListeners();
  }

  void toggleTerm(String t) {
    keepTerms.contains(t) ? keepTerms.remove(t) : keepTerms.add(t);
    notifyListeners();
  }

  /// Re-reads the saved recordings with the more accurate model and switches to it only if it
  /// heard you better. Needs that model downloaded first.
  Future<void> compareWithBigger() async {
    final id = biggerModelId;
    if (id == null || !(biggerInstalled?.call() ?? false) || result == null) {
      return;
    }
    stage = VoiceSetupStage.comparing;
    error = null;
    notifyListeners();
    try {
      final recordings = await port.saved();
      final h = <int, String>{};
      for (final e in recordings.entries) {
        h[e.key] = await port.transcribe(e.value, modelId: id);
      }
      final standard = result!;
      final bigger = scoreVoiceSetup(_pairs(h));
      standardAccuracy = standard.accuracy;
      biggerAccuracy = bigger.accuracy;
      if (h.length >= voiceSetupMinimum &&
          bigger.accuracy > standard.accuracy) {
        await settings.setSpeechModel(id);
        switchedToBigger = true;
        // Fixes are about what the model in use gets wrong: take the bigger model's list.
        _setResult(bigger);
      }
    } catch (_) {
      error = 'model';
    }
    stage = VoiceSetupStage.result;
    notifyListeners();
  }

  Future<void> save() async {
    final r = result;
    if (r == null) return;
    await settings.finishVoiceSetup(
      accuracy: r.accuracy,
      corrections: {for (final f in keepFixes) f.heard: f.expected},
      cues: {for (final f in keepFixes) f.heard: f.cues},
      words: keepTerms.toList(),
    );
    saved = true;
    notifyListeners();
  }

  Future<void> deleteRecordings() => port.deleteAll();

  /// Leaving mid-way: stop the mic, keep nothing that was not saved.
  Future<void> cancel() async {
    _limit?.cancel();
    if (recording) {
      recording = false;
      await port.stopRecording();
      await _sub?.cancel();
    }
  }

  @override
  void dispose() {
    _limit?.cancel();
    _sub?.cancel();
    super.dispose();
  }
}
