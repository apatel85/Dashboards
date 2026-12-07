import 'package:flutter/foundation.dart';
import 'package:voiceflow_core/voiceflow_core.dart';

/// The Settings page's brain. Mutates the one shared [Settings] object (so every part of the app
/// sees changes at once) and saves after each change.
class SettingsController extends ChangeNotifier {
  SettingsController(
    this.settings,
    this.save, {
    this.onImported,
    this.onPerAppChanged,
  });

  final Settings settings;
  final Future<void> Function() save;

  /// Called after an import so other parts (packs, profile) can re-read the settings.
  final VoidCallback? onImported;

  /// Called when the saved per-app styles changed, so a running dictation path re-reads them.
  final void Function(Map<String, String>)? onPerAppChanged;

  Future<void> _commit() async {
    notifyListeners();
    await save();
  }

  /// Turning polish on is the consent moment: the page asks first, then calls this with `true`.
  Future<void> setCloudPolish(bool on, {required bool consent}) async {
    settings.cloudPolish = on;
    settings.cloudConsent = on && consent;
    await _commit();
  }

  Future<void> setProfessionalTone(String tone) async {
    settings.professionalTone = tone == 'formal' ? 'formal' : 'neutral';
    await _commit();
  }

  Future<void> setHistoryEnabled(bool on) async {
    settings.historyEnabled = on;
    await _commit();
  }

  Future<void> setSpokenForms(bool on) async {
    settings.spokenForms = on;
    await _commit();
  }

  Future<void> setMaskCloud(bool on) async {
    settings.maskCloud = on;
    await _commit();
  }

  Future<void> setPreset(String preset) async {
    settings.cloudPreset = preset;
    // switching to a different kind of server is a new decision: ask again
    settings.cloudConsent = false;
    settings.cloudPolish = false;
    await _commit();
  }

  Future<void> setOllama({String? url, String? model}) async {
    if (url != null) settings.ollamaUrl = url;
    if (model != null) settings.ollamaModel = model;
    await _commit();
  }

  Future<void> setSounds(bool on) async {
    settings.soundsOn = on;
    await _commit();
  }

  Future<void> setPromptFormat(String v) async {
    settings.promptFormat = v;
    await _commit();
  }

  Future<void> setAiLength(String v) async {
    settings.aiLength = v;
    await _commit();
  }

  /// Your style for one app ([profileId] null = back to automatic). [appId] is the Android package
  /// or Windows program name.
  Future<void> setAppProfile(String appId, String? profileId) async {
    final k = appId.trim().toLowerCase();
    if (k.isEmpty) return;
    final m = Map<String, String>.of(settings.perAppProfiles);
    if (profileId == null) {
      m.remove(k);
    } else {
      m[k] = profileId;
    }
    settings.perAppProfiles = m;
    onPerAppChanged?.call(m);
    await _commit();
  }

  /// The speech model to dictate with (an id from assets/models.json; empty = standard).
  Future<void> setSpeechModel(String id) async {
    settings.speechModelId = id;
    await _commit();
  }

  /// Words and names the app should spell this way (the Dictionary page and the voice setup).
  Future<void> addWord(String word) async {
    final w = word.trim();
    if (w.isEmpty || w.length > 80) return;
    if (settings.dictionary.any((x) => x.toLowerCase() == w.toLowerCase())) {
      return;
    }
    settings.dictionary = [...settings.dictionary, w];
    await _commit();
  }

  Future<void> removeWord(String word) async {
    settings.dictionary = [
      for (final x in settings.dictionary)
        if (x != word) x,
    ];
    await _commit();
  }

  /// When the speech model writes [heard], use [expected] instead. [cues] are words from the
  /// sentence it was learned in: a fix for a common word only applies near one of them.
  Future<void> setCorrection(
    String heard,
    String expected, {
    List<String> cues = const [],
  }) async {
    final h = heard.trim().toLowerCase(), e = expected.trim();
    if (h.isEmpty || e.isEmpty || h == e.toLowerCase()) return;
    if (h.length > 80 || e.length > 80) return;
    settings.corrections = {...settings.corrections, h: e};
    _addCues(e, cues);
    // Saving a fix again means the person wants it: it is no longer undone.
    settings.fixBlocks = [
      for (final b in settings.fixBlocks)
        if (b != changeKey(h, e)) b,
    ];
    await _commit();
  }

  void _addCues(String expected, List<String> cues) {
    if (cues.isEmpty) return;
    final k = expected.toLowerCase();
    final all = {...?settings.fixCues[k], ...cues.map((c) => c.toLowerCase())};
    settings.fixCues = {...settings.fixCues, k: all.take(24).toList()};
  }

  Future<void> removeCorrection(String heard) async {
    final gone = settings.corrections[heard];
    settings.corrections = Map.of(settings.corrections)..remove(heard);
    if (gone != null &&
        !settings.corrections.values.any(
          (v) => v.toLowerCase() == gone.toLowerCase(),
        )) {
      settings.fixCues = Map.of(settings.fixCues)..remove(gone.toLowerCase());
    }
    await _commit();
  }

  /// The person undid a change in History: never make it again, and drop the saved fix that
  /// made it.
  Future<void> blockChange(String from, String to) async {
    final key = changeKey(from, to);
    if (!settings.fixBlocks.contains(key)) {
      settings.fixBlocks = [...settings.fixBlocks, key].take(200).toList();
    }
    final h = from.trim().toLowerCase();
    if (settings.corrections[h]?.toLowerCase() == to.trim().toLowerCase()) {
      settings.corrections = Map.of(settings.corrections)..remove(h);
    }
    await _commit();
  }

  /// Lets a change undone in History happen again.
  Future<void> unblockChange(String key) async {
    settings.fixBlocks = [
      for (final b in settings.fixBlocks)
        if (b != key) b,
    ];
    await _commit();
  }

  /// Cloud polish only: put rambling dictation in a clear order.
  Future<void> setCleanFlow(bool on) async {
    settings.cleanFlow = on;
    await _commit();
  }

  /// The voice setup finished: keep its score and the fixes and words the person ticked.
  Future<void> finishVoiceSetup({
    required double accuracy,
    Map<String, String> corrections = const {},
    Map<String, List<String>> cues = const {},
    List<String> words = const [],
  }) async {
    final m = Map.of(settings.corrections);
    for (final e in corrections.entries) {
      final h = e.key.trim().toLowerCase();
      if (h.isNotEmpty && h != e.value.toLowerCase()) {
        m[h] = e.value.trim();
        _addCues(e.value.trim(), cues[e.key] ?? const []);
      }
    }
    final dict = [...settings.dictionary];
    for (final w in words) {
      if (!dict.any((x) => x.toLowerCase() == w.toLowerCase())) dict.add(w);
    }
    settings
      ..corrections = m
      ..dictionary = dict
      ..voiceSetupDone = true
      ..voiceSetupAccuracy = accuracy;
    await _commit();
  }

  Future<void> dismissVoiceSetup() async {
    settings.voiceSetupDismissed = true;
    await _commit();
  }

  /// The person agreed to the terms and privacy notice of this [version].
  Future<void> acceptLegal(int version) async {
    settings.legalAcceptedVersion = version;
    await _commit();
  }

  /// JSON the person can keep. No keys and no history (there are none to leak).
  String exportJson() => settings.export();

  /// Applies an exported file. Returns the reasons it was refused (empty list = applied).
  Future<List<String>> importJson(String text) async {
    final r = SettingsImporter.importFrom(text, settings);
    if (!r.ok) return r.errors;
    final n = r.settings!;
    settings
      ..defaultProfileId = n.defaultProfileId
      ..perAppProfiles = n.perAppProfiles
      ..promptFormat = n.promptFormat
      ..aiLength = n.aiLength
      ..hotkey = n.hotkey
      ..language = n.language
      ..soundsOn = n.soundsOn
      ..historyEnabled = n.historyEnabled
      ..retentionDays = n.retentionDays
      ..activePacks = n.activePacks
      ..dictionary = n.dictionary
      ..corrections = n.corrections
      ..cloudPreset = n.cloudPreset
      ..ollamaUrl = n.ollamaUrl
      ..ollamaModel = n.ollamaModel;
    onPerAppChanged?.call(settings.perAppProfiles);
    await _commit();
    onImported?.call();
    return const [];
  }
}
