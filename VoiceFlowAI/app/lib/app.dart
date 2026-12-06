import 'package:flutter/foundation.dart' show ValueListenable, ValueNotifier;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:voiceflow_core/voiceflow_core.dart' show HistoryStore;

import 'l10n/app_localizations.dart';
import 'state/app_controller.dart';
import 'state/android_setup.dart';
import 'state/dictation_service.dart';
import 'state/pack_store.dart';
import 'state/polish_holder.dart';
import 'state/settings_controller.dart';
import 'state/onboarding_controller.dart';
import 'state/voice_tools.dart';
import 'theme.dart';
import 'ui/android_setup_page.dart';
import 'ui/legal_page.dart';
import 'ui/onboarding_page.dart';
import 'ui/shell.dart';

class VoiceFlowApp extends StatelessWidget {
  const VoiceFlowApp({
    super.key,
    required this.controller,
    this.service,
    this.onboarding,
    this.androidSetup,
    this.packStore,
    this.settingsController,
    this.polish,
    this.history,
    this.onboardingFinished,
    this.voice,
    this.tuneVoiceAfterSetup,
  });
  final AppController controller;
  final DictationService? service;

  /// Non-null on first run. The app shows it until [onboardingFinished] becomes true.
  final OnboardingController? onboarding;

  /// Android's equivalent first-run checklist (keyboard enable/select, mic, model).
  final AndroidSetupController? androidSetup;
  final PackStore? packStore;
  final SettingsController? settingsController;
  final PolishHolder? polish;
  final HistoryStore? history;
  final ValueListenable<bool>? onboardingFinished;
  final VoiceTools? voice;

  /// Set by "Tune to my voice" on the last setup step: the main window opens the voice setup.
  final ValueNotifier<bool>? tuneVoiceAfterSetup;

  @override
  Widget build(BuildContext context) => MaterialApp(
    onGenerateTitle: (c) => AppLocalizations.of(c).appName,
    debugShowCheckedModeBanner: false,
    theme: buildTheme(Brightness.light),
    darkTheme: buildTheme(Brightness.dark),
    themeMode: ThemeMode.system,
    localizationsDelegates: [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: _legalGate(
      ValueListenableBuilder<bool>(
        valueListenable: onboardingFinished ?? ValueNotifier(true),
        builder: (context, finished, _) {
          if (finished || (onboarding == null && androidSetup == null)) {
            return AppShell(
              controller: controller,
              service: service,
              packStore: packStore,
              settingsController: settingsController,
              polish: polish,
              history: history,
              voice: voice,
              openVoiceSetupOnStart: tuneVoiceAfterSetup?.value ?? false,
            );
          }
          return androidSetup != null
              ? AndroidSetupPage(controller: androidSetup!)
              : OnboardingPage(
                  controller: onboarding!,
                  app: controller,
                  service: service,
                  onTuneVoice: voice == null || tuneVoiceAfterSetup == null
                      ? null
                      : () {
                          tuneVoiceAfterSetup!.value = true;
                          onboarding!.finish();
                        },
                );
        },
      ),
    ),
  );

  /// The terms and privacy notice come first, once (and again when they change).
  Widget _legalGate(Widget child) {
    final s = settingsController;
    if (s == null) return child;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => s.settings.legalAcceptedVersion >= kLegalVersion
          ? child
          : LegalAcceptPage(onAccept: () => s.acceptLegal(kLegalVersion)),
    );
  }
}
