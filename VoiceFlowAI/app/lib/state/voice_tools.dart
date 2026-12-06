import 'voice_models_controller.dart';
import 'voice_setup_controller.dart';

/// What the screens need for speech models and the voice setup, built once in main.
class VoiceTools {
  VoiceTools({
    required this.models,
    required this.newSetup,
    required this.deleteRecordings,
  });
  final VoiceModelsController models;

  /// A fresh setup for each visit to the voice setup screen.
  final VoiceSetupController Function() newSetup;
  final Future<void> Function() deleteRecordings;
}
