import 'package:flutter/foundation.dart';
import 'package:voiceflow_core/voiceflow_core.dart';

import 'settings_controller.dart';
import 'speech_models.dart';

/// Settings > Voice and accuracy: which speech model dictates, and downloading or removing the
/// optional bigger one. One download at a time.
class VoiceModelsController extends ChangeNotifier {
  VoiceModelsController(this.models, this.settings);

  final SpeechModelsPort models;
  final SettingsController settings;

  /// The model being downloaded, and how far the current step has got (0..100). Null when idle.
  String? downloadingId;
  int percent = 0;

  /// "downloading", "verifying" or "extracting" while busy.
  ModelPhase? phase;

  /// A plain message after a failed download (shown under the model), else null.
  String? errorFor, error;
  CancelToken? _cancel;

  List<ModelSpec> get specs => models.specs;
  bool installed(ModelSpec s) => models.installed(s);
  bool isStandard(ModelSpec s) => s.id == models.standardId;

  /// The model dictation uses now (the chosen one if installed, else the standard one).
  String get activeId {
    final chosen = settings.settings.speechModelId;
    final c = specs.where((s) => s.id == chosen).firstOrNull;
    return c != null && installed(c) ? c.id : models.standardId;
  }

  ModelSpec? get bigger => specs.where((s) => !isStandard(s)).firstOrNull;

  Future<void> download(ModelSpec s, {bool useWhenDone = false}) async {
    if (downloadingId != null || installed(s)) return;
    downloadingId = s.id;
    percent = 0;
    phase = ModelPhase.downloading;
    errorFor = error = null;
    _cancel = CancelToken();
    notifyListeners();
    try {
      await models.install(
        s,
        cancel: _cancel,
        onProgress: (p, done, total) {
          if (p != phase) percent = 0; // each step counts from 0 again
          phase = p;
          if (p != ModelPhase.done && total > 0) {
            percent = (done * 100 ~/ total).clamp(0, 100);
          }
          notifyListeners();
        },
      );
      if (useWhenDone) await settings.setSpeechModel(s.id);
    } on ModelCancelled {
      // paused: the partial file stays, so Download picks up where it stopped
    } on ModelIntegrityException {
      errorFor = s.id;
      error = 'integrity';
    } catch (_) {
      errorFor = s.id;
      error = 'network';
    } finally {
      downloadingId = null;
      phase = null;
      notifyListeners();
    }
  }

  /// Pause works only while bytes are downloading; checking and unpacking run to the end.
  bool get canPause => phase == ModelPhase.downloading;

  void cancel() => _cancel?.cancelled = true;

  Future<void> use(ModelSpec s) async {
    if (!installed(s)) return;
    await settings.setSpeechModel(isStandard(s) ? '' : s.id);
    notifyListeners();
  }

  /// Removes an optional model; dictation goes back to the standard one.
  Future<void> remove(ModelSpec s) async {
    if (isStandard(s)) return;
    if (settings.settings.speechModelId == s.id) {
      await settings.setSpeechModel('');
    }
    await models.delete(s);
    notifyListeners();
  }
}
