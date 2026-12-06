import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:voiceflow_core/voiceflow_core.dart';

/// What the Settings card and the voice setup need from the speech models (faked in tests).
abstract class SpeechModelsPort {
  List<ModelSpec> get specs;
  String get standardId;
  bool installed(ModelSpec s);
  Future<void> install(
    ModelSpec s, {
    ModelProgress? onProgress,
    CancelToken? cancel,
  });
  Future<void> delete(ModelSpec s);
}

/// The speech models the app can use: the standard one setup installs, and optional bigger ones
/// the person can download from Settings (or that the voice setup suggests).
class SpeechModels implements SpeechModelsPort {
  SpeechModels(this.catalog, this.root)
    : _managers = {for (final s in catalog.specs) s.id: ModelManager(s, root)};

  static Future<SpeechModels> load(Directory supportDir) async => SpeechModels(
    ModelCatalog.fromJson(
      jsonDecode(await rootBundle.loadString('assets/models.json')) as List,
    ),
    Directory('${supportDir.path}/models'),
  );

  final ModelCatalog catalog;
  final Directory root;
  final Map<String, ModelManager> _managers;

  ModelManager manager(ModelSpec s) => _managers[s.id]!;

  @override
  List<ModelSpec> get specs => catalog.specs;

  @override
  String get standardId => catalog.standard.id;

  @override
  Future<void> install(
    ModelSpec s, {
    ModelProgress? onProgress,
    CancelToken? cancel,
  }) => manager(s).ensureInstalled(onProgress: onProgress, cancel: cancel);

  /// The model installed during setup (dictation needs at least this one).
  ModelManager get standard => manager(catalog.standard);

  @override
  bool installed(ModelSpec s) => manager(s).installed;

  /// The model to dictate with: the one chosen in Settings if it is installed, else the standard.
  ModelSpec active(String chosenId) => catalog.pick(chosenId, installed);

  /// True when the model dictation would use is on the device.
  bool readyFor(String chosenId) => installed(active(chosenId));

  SttModelConfig configFor(ModelSpec s) =>
      SttModelConfig(s.id, manager(s).dir.path, files: s.sttFiles);

  /// Removes an optional model's files (never the standard one).
  @override
  Future<void> delete(ModelSpec s) async {
    if (s.id == catalog.standard.id) return;
    final d = manager(s).dir;
    if (d.existsSync()) await d.delete(recursive: true);
  }
}

/// Loads [engine] with the chosen model, reloading when the choice has changed since it loaded.
Future<void> ensureModelLoaded(
  SpeechModels models,
  String chosenId,
  bool Function() loaded,
  String? Function() loadedId,
  Future<void> Function(SttModelConfig) load,
) async {
  final spec = models.active(chosenId);
  if (loaded() && loadedId() == spec.id) return;
  await load(models.configFor(spec));
}
