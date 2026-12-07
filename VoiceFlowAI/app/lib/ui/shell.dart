import 'package:material_ui/material_ui.dart';
import 'package:voiceflow_core/voiceflow_core.dart' show HistoryStore;

import '../l10n/app_localizations.dart';
import '../state/app_controller.dart';
import '../state/dictation_service.dart';
import '../state/pack_store.dart';
import '../state/polish_holder.dart';
import '../state/settings_controller.dart';
import '../state/voice_tools.dart';
import 'dictionary_page.dart';
import 'settings_page.dart';
import 'voice_setup_page.dart';
import 'history_page.dart';
import 'home_page.dart';
import 'packs_page.dart';
import 'style_page.dart';

/// Left-navigation shell (spec §9.3 main window).
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.controller,
    this.service,
    this.packStore,
    this.pickPackFile,
    this.settingsController,
    this.polish,
    this.pickSettingsFile,
    this.history,
    this.voice,
    this.openVoiceSetupOnStart = false,
  });
  final AppController controller;
  final DictationService? service;
  final PackStore? packStore;
  final PackFilePicker? pickPackFile;
  final SettingsController? settingsController;
  final PolishHolder? polish;
  final SettingsFilePicker? pickSettingsFile;
  final HistoryStore? history;
  final VoiceTools? voice;

  /// Set when the person chose "Tune to my voice" at the end of first-run setup.
  final bool openVoiceSetupOnStart;
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    if (widget.openVoiceSetupOnStart && widget.voice != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _voiceSetup();
      });
    }
  }

  VoidCallback? get _voiceSetupOrNull =>
      widget.voice == null ? null : _voiceSetup;
  void _voiceSetup() => openVoiceSetup(context, widget.voice!);

  bool get _narrow => MediaQuery.sizeOf(context).width < 600;

  /// Desktop: the Dictionary destination. Phone: its own screen (not in the bottom bar).
  void _openDictionary() {
    if (!_narrow) {
      setState(() => _index = 2);
      return;
    }
    final t = AppLocalizations.of(context);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(t.navDictionary)),
          body: DictionaryPage(
            settings: widget.settingsController!,
            onVoiceSetup: _voiceSetupOrNull,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final items = <(IconData, String)>[
      (Icons.home_outlined, t.navHome),
      (Icons.tune, t.navStyle),
      (Icons.menu_book_outlined, t.navDictionary),
      (Icons.extension_outlined, t.navPacks),
      (Icons.history, t.navHistory),
      (Icons.settings_outlined, t.navSettings),
    ];
    final pages = <Widget>[
      HomePage(
        controller: widget.controller,
        service: widget.service,
        packStore: widget.packStore,
        settings: widget.settingsController,
        onVoiceSetup: _voiceSetupOrNull,
        history: widget.history,
      ),
      StylePage(
        controller: widget.controller,
        settings: widget.settingsController,
      ),
      for (var i = 2; i < items.length; i++)
        if (i == 5 && widget.settingsController != null)
          SettingsPage(
            controller: widget.settingsController!,
            polish: widget.polish,
            pick: widget.pickSettingsFile ?? pickSettingsFile,
            models: widget.voice?.models,
            onVoiceSetup: _voiceSetupOrNull,
            onDeleteVoiceRecordings: widget.voice?.deleteRecordings,
            onDictionary: _openDictionary,
          )
        else if (i == 4 && widget.history != null)
          HistoryPage(
            store: widget.history!,
            controller: widget.controller,
            settings: widget.settingsController,
          )
        else if (i == 2 && widget.settingsController != null)
          DictionaryPage(
            settings: widget.settingsController!,
            onVoiceSetup: _voiceSetupOrNull,
          )
        else if (i == 3 && widget.packStore != null)
          PacksPage(
            store: widget.packStore!,
            pick: widget.pickPackFile ?? pickPackFile,
          )
        else
          _Later(title: items[i].$2),
    ];
    if (_narrow) {
      // Phones: five pages fit the bottom bar (the navigation rule allows 3 to 5). Dictionary
      // opens from Settings > Voice and accuracy, two taps away.
      const shown = [0, 1, 3, 4, 5];
      return Scaffold(
        body: SafeArea(child: pages[shown.contains(_index) ? _index : 0]),
        bottomNavigationBar: NavigationBar(
          selectedIndex: shown.contains(_index) ? shown.indexOf(_index) : 0,
          onDestinationSelected: (i) => setState(() => _index = shown[i]),
          destinations: [
            for (final i in shown)
              NavigationDestination(
                icon: Icon(items[i].$1),
                label: items[i].$2,
              ),
          ],
        ),
      );
    }
    return Scaffold(
      body: Row(
        children: [
          SafeArea(
            child: NavigationRail(
              extended: MediaQuery.sizeOf(context).width >= 900,
              selectedIndex: _index,
              onDestinationSelected: (i) => setState(() => _index = i),
              labelType: MediaQuery.sizeOf(context).width >= 900
                  ? NavigationRailLabelType.none
                  : NavigationRailLabelType.all,
              destinations: [
                for (final it in items)
                  NavigationRailDestination(
                    icon: Icon(it.$1),
                    label: Text(it.$2),
                  ),
              ],
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(child: pages[_index]),
        ],
      ),
    );
  }
}

class _Later extends StatelessWidget {
  const _Later({required this.title});
  final String title;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(AppLocalizations.of(context).comingLater),
      ],
    ),
  );
}
