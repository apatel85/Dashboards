import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:voiceflow_core/voiceflow_core.dart';

import 'app.dart';
import 'audio/mic.dart';
import 'engines/sherpa_stt.dart';
import 'platform/windows/hotkey_gestures.dart';
import 'platform/windows/hotkey_manager.dart';
import 'platform/windows/insertion.dart';
import 'platform/windows/keyboard_hook.dart';
import 'platform/windows/pill_window.dart';
import 'platform/windows/windows_os.dart';
import 'state/dictation_state.dart';
import 'platform/desktop_shell.dart';
import 'state/android_setup.dart';
import 'state/app_controller.dart';
import 'state/per_app_profiles.dart';
import 'platform/windows/system_integration.dart';
import 'state/assets_loader.dart';
import 'state/dictation_service.dart';
import 'state/onboarding_controller.dart';
import 'state/pack_store.dart';
import 'state/polish_holder.dart';
import 'state/settings_controller.dart';
import 'state/history_file.dart';
import 'state/settings_store.dart';
import 'state/speech_models.dart';
import 'state/voice_models_controller.dart';
import 'state/voice_setup_controller.dart';
import 'state/voice_tools.dart';

// Keeps the keyboard's headless entrypoint (imeMain) in the compiled program;
// without this import, release builds omit the library and the IME engine
// fails with "library 'package:voiceflow_app/ime_main.dart' not found".
// ignore: unused_import
import 'ime_main.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  final support = await getApplicationSupportDirectory();
  final store = SettingsStore(support);
  final settings = await store.load();
  final assets = await AppAssets.load();
  final packStore = await PackStore.load(
    assets,
    settings,
    () => store.save(settings),
    userDir: Directory('${support.path}/packs'),
  );
  final speechModels = await SpeechModels.load(support);
  final models = speechModels.standard;
  if (Platform.isWindows &&
      SingleInstance.acquire(r'Local\VoiceFlowAI-SingleInstance') == null) {
    exit(0); // another VoiceFlow is already running in this session
  }
  final polish = PolishHolder(settings);
  final history = HistoryStore(
    FileHistoryStorage(File('${support.path}/history.json')),
    enabled: settings.historyEnabled,
  );
  await history.load();
  final controller = AppController(assets);
  final settingsController = SettingsController(
    settings,
    () => store.save(settings),
    onImported: () => packStore.syncFromSettings(),
    onPerAppChanged: (m) => controller.perApp?.replaceAll(m),
  );
  if (Platform.isWindows) {
    controller.foregroundApp = foregroundAppId;
    controller.perApp = PerAppProfiles(
      settings.perAppProfiles,
      onChanged: (m) {
        settings.perAppProfiles = m;
        unawaited(store.save(settings));
      },
    );
  }

  final engine = SherpaSttEngine();
  final mic = MicAudioSource(deviceId: settings.micDeviceId);
  // Shared by every dictation path, so both must be safe to call at any time. Uses the model
  // chosen in Settings (reloading if it changed), else the standard one.
  Future<void> loadEngine() => ensureModelLoaded(
    speechModels,
    settings.speechModelId,
    () => engine.loaded,
    () => engine.loadedId,
    engine.load,
  );

  Future<void> unloadEngine() async {
    final s = controller.state;
    if (s == DictationUiState.listening ||
        s == DictationUiState.processing ||
        s == DictationUiState.polishing) {
      return; // someone is using it
    }
    await engine.unload();
  }

  // Settings > Voice and accuracy, and the optional voice setup.
  final voiceModels = VoiceModelsController(speechModels, settingsController);
  final voiceSetupDir = Directory('${support.path}/voice_setup');
  VoiceSetupController newVoiceSetup() {
    final bigger = speechModels.catalog.specs.skip(1).firstOrNull;
    return VoiceSetupController(
      settings: settingsController,
      biggerModelId: bigger?.id,
      biggerInstalled: bigger == null
          ? null
          : () => speechModels.installed(bigger),
      port: DeviceVoiceSetupPort(
        dir: voiceSetupDir,
        mic: MicAudioSource(deviceId: settings.micDeviceId),
        transcribeWith: (pcm, modelId) async {
          await ensureModelLoaded(
            speechModels,
            modelId ?? settings.speechModelId,
            () => engine.loaded,
            () => engine.loadedId,
            engine.load,
          );
          return (await engine.transcribe(pcm)).text;
        },
      ),
    );
  }

  final voice = VoiceTools(
    models: voiceModels,
    newSetup: newVoiceSetup,
    deleteRecordings: () async {
      if (voiceSetupDir.existsSync()) {
        await voiceSetupDir.delete(recursive: true);
      }
    },
  );
  final tuneVoiceAfterSetup = ValueNotifier<bool>(false);

  DictationService makeService(TextSink sink) => DictationService(
    controller: controller,
    audio: mic,
    pipeline: DictationPipeline(
      assets.lang,
      engine,
      sink,
      polishProvider: () => polish.chain,
      history: history,
    ),
    options: () => DictationOptions(
      resolveProfessional(
        controller.profile,
        settings.professionalTone,
        (id) => assets.profiles.where((p) => p.id == id).firstOrNull,
      ),
      packs: packStore.active, // the packs you turned on, in priority order
      dictionary: settings.dictionary,
      corrections: settings.corrections,
      fixCues: settings.fixCues,
      fixBlocks: settings.fixBlocks,
      cleanFlow: settings.cleanFlow && settings.cloudActive,
      maskCloud: settings.maskCloud,
      appId: controller.foregroundApp?.call(),
      spokenForms: settings.spokenForms,
      profileById: (id) => assets.profiles.where((p) => p.id == id).firstOrNull,
      promptStyle: PromptStyle.resolve(
        promptFormat: settings.promptFormat,
        aiLength: settings.aiLength,
        appId: controller.foregroundApp?.call(),
      ),
    ),
    modelReady: () => speechModels.readyFor(settings.speechModelId),
    loadEngine: loadEngine,
    unloadEngine: unloadEngine,
  );

  // In-app Record button: copy-mode (always works, no focus tricks).
  final service = makeService(ClipboardSink());

  if (Platform.isWindows) {
    // Global hotkey dictation: types into whatever app has focus.
    final sink = WindowsTextSink(WindowsOs());
    final hotkeyService = makeService(sink);
    final manager = HotkeyManager(
      gestures: HotkeyGestures(
        onStart: () => unawaited(hotkeyService.start()),
        onStop: () => unawaited(hotkeyService.stop()),
        onCancel: () => unawaited(hotkeyService.cancel()),
      ),
      onUndo: () => unawaited(sink.undoLast()),
      onCycleProfile: controller.cycleProfile,
    );
    KeyboardHook(manager).install();
    PillWindow(controller).create();
  }

  OnboardingController? onboarding;
  AndroidSetupController? androidSetup;
  // On Android the keyboard is the product: show the checklist until it is set up.
  final needsSetup = Platform.isAndroid
      ? !settings.onboardingDone || !models.installed
      : !settings.onboardingDone;
  final finished = ValueNotifier<bool>(!needsSetup);
  if (Platform.isAndroid && needsSetup) {
    androidSetup = AndroidSetupController(
      platform: ChannelSetupPlatform(),
      mic: RecordMicProbe(),
      installer: ManagerInstaller(models),
      onFinished: () async {
        settings.onboardingDone = true;
        await store.save(settings);
        finished.value = true;
      },
    );
  } else if (needsSetup) {
    onboarding = OnboardingController(
      mic: RecordMicProbe(),
      installer: ManagerInstaller(models),
      initialDeviceId: settings.micDeviceId,
      onFinished: () async {
        settings
          ..onboardingDone = true
          ..micDeviceId = onboarding?.deviceId;
        mic.deviceId = settings.micDeviceId;
        await store.save(settings);
        finished.value = true;
      },
    );
  }

  // `--background` is what start-at-login passes: start hidden in the tray.
  await DesktopShell.init(
    controller,
    startHidden: args.contains('--background'),
  ); // no-op off Windows
  runApp(
    VoiceFlowApp(
      controller: controller,
      service: service,
      onboarding: onboarding,
      androidSetup: androidSetup,
      packStore: packStore,
      settingsController: settingsController,
      voice: voice,
      tuneVoiceAfterSetup: tuneVoiceAfterSetup,
      polish: polish,
      history: history,
      onboardingFinished: finished,
    ),
  );
}
