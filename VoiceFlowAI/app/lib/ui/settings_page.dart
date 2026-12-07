import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voiceflow_core/voiceflow_core.dart' show ModelPhase, ModelSpec;

import '../l10n/app_localizations.dart';
import '../state/polish_config.dart';
import '../state/polish_holder.dart';
import '../state/settings_controller.dart';
import '../state/voice_models_controller.dart';
import 'legal_page.dart';

/// Reads one settings file chosen by the user: (file name, text), or null if cancelled.
typedef SettingsFilePicker = Future<(String, String)?> Function();

Future<(String, String)?> pickSettingsFile() async {
  const group = XTypeGroup(label: 'Settings', extensions: ['json']);
  final f = await openFile(acceptedTypeGroups: const [group]);
  if (f == null) return null;
  return (f.name, utf8.decode(await f.readAsBytes(), allowMalformed: true));
}

/// Settings (spec §9.3): cloud polish with consent, privacy statement, backup and restore, about.
class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.controller,
    this.polish,
    this.pick = pickSettingsFile,
    this.copyToClipboard = _copy,
    this.models,
    this.onVoiceSetup,
    this.onDeleteVoiceRecordings,
    this.onDictionary,
  });
  final SettingsController controller;
  final PolishHolder? polish;

  /// Speech models (Voice and accuracy card). Null hides the model rows.
  final VoiceModelsController? models;

  /// Opens the quick voice setup. Null hides the button.
  final VoidCallback? onVoiceSetup;
  final Future<void> Function()? onDeleteVoiceRecordings;

  /// Opens the Dictionary page (phones, where it is not in the bottom bar).
  final VoidCallback? onDictionary;
  final SettingsFilePicker pick;
  final Future<void> Function(String) copyToClipboard;

  static Future<void> _copy(String s) =>
      Clipboard.setData(ClipboardData(text: s));

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  String? _testResult;
  bool _testing = false;
  late final _url = TextEditingController(
    text: widget.controller.settings.ollamaUrl,
  );
  late final _model = TextEditingController(
    text: widget.controller.settings.ollamaModel,
  );

  @override
  void dispose() {
    _url.dispose();
    _model.dispose();
    super.dispose();
  }

  Future<void> _toggleCloud(bool on) async {
    final c = widget.controller;
    if (!on) return c.setCloudPolish(false, consent: false);
    final local = c.settings.cloudPreset == 'ollama';
    if (local) {
      return c.setCloudPolish(
        true,
        consent: false,
      ); // text stays on this computer
    }
    final t = AppLocalizations.of(context);
    final agreed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: const Key('consent-dialog'),
        title: Text(t.setConsentTitle),
        content: Text(t.setConsentBody),
        actions: [
          TextButton(
            key: const Key('consent-cancel'),
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(t.setCancel),
          ),
          FilledButton(
            key: const Key('consent-agree'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(t.setConsentAgree),
          ),
        ],
      ),
    );
    if (agreed == true) await c.setCloudPolish(true, consent: true);
  }

  Future<void> _test() async {
    setState(() {
      _testing = true;
      _testResult = null;
    });
    final r = await widget.polish?.test() ?? 'Polish is off.';
    if (!mounted) return;
    setState(() {
      _testing = false;
      _testResult = r;
    });
  }

  Future<void> _import() async {
    final t = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final picked = await widget.pick();
    if (picked == null || !mounted) return;
    final errors = await widget.controller.importJson(picked.$2);
    if (!mounted) return;
    if (errors.isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(t.setImported)));
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: const Key('import-refused'),
        title: Text(t.setImportRefused),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [for (final e in errors) Text('• $e')],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t.packsOk),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final c = widget.controller;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final s = c.settings;
        final counts =
            widget.polish?.chain?.todayCounts.values.fold<int>(
              0,
              (a, b) => a + b,
            ) ??
            0;
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(t.setTitle, style: text.headlineSmall),
            const SizedBox(height: 16),
            _card(context, t.setGeneralTitle, [
              SwitchListTile(
                key: const Key('set-sounds'),
                contentPadding: EdgeInsets.zero,
                title: Text(t.setSounds),
                value: s.soundsOn,
                onChanged: c.setSounds,
              ),
            ]),
            _voiceCard(context, t),
            _card(context, t.setCloudTitle, [
              Text(t.setCloudBody),
              const SizedBox(height: 8),
              DropdownButton<String>(
                key: const Key('set-preset'),
                isExpanded: true,
                value: s.cloudPreset == 'ollama' ? 'ollama' : 'proxy',
                items: [
                  DropdownMenuItem(
                    value: 'proxy',
                    child: Text(t.setPresetProxy),
                  ),
                  DropdownMenuItem(
                    value: 'ollama',
                    child: Text(t.setPresetOllama),
                  ),
                ],
                onChanged: (v) => v == null ? null : c.setPreset(v),
              ),
              if (s.cloudPreset == 'ollama') ...[
                const SizedBox(height: 8),
                TextField(
                  key: const Key('set-ollama-url'),
                  controller: _url,
                  decoration: InputDecoration(labelText: t.setOllamaUrl),
                  onChanged: (v) => c.setOllama(url: v),
                ),
                TextField(
                  key: const Key('set-ollama-model'),
                  controller: _model,
                  decoration: InputDecoration(labelText: t.setOllamaModel),
                  onChanged: (v) => c.setOllama(model: v),
                ),
              ],
              SwitchListTile(
                key: const Key('set-cloud'),
                contentPadding: EdgeInsets.zero,
                title: Text(t.setCloudSwitch),
                value: s.cloudPolish,
                onChanged: _toggleCloud,
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  t.setCloudPrivacyNote,
                  key: const Key('set-cloud-privacy'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              if (s.cloudPolish) ...[
                SwitchListTile(
                  key: const Key('set-mask'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(t.setMaskSwitch),
                  subtitle: Text(t.setMaskNote),
                  value: s.maskCloud,
                  onChanged: c.setMaskCloud,
                ),
                SwitchListTile(
                  key: const Key('set-clean-flow'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(t.setCleanFlow),
                  subtitle: Text(t.setCleanFlowNote),
                  value: s.cleanFlow,
                  onChanged: c.setCleanFlow,
                ),
                Wrap(
                  spacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OutlinedButton(
                      key: const Key('set-test'),
                      onPressed: _testing ? null : _test,
                      child: Text(_testing ? t.setTesting : t.setTest),
                    ),
                    Text(t.setTodayCount(counts)),
                  ],
                ),
                if (_testResult != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      _testResult!,
                      key: const Key('set-test-result'),
                    ),
                  ),
              ],
            ]),
            _card(context, t.setAiTitle, [
              Text(t.setAiBody),
              const SizedBox(height: 8),
              Text(
                t.setPromptFormat,
                style: Theme.of(context).textTheme.labelMedium,
              ),
              DropdownButton<String>(
                key: const Key('set-prompt-format'),
                isExpanded: true,
                value:
                    const {
                      'auto',
                      'labels',
                      'xml',
                      'markdown',
                    }.contains(s.promptFormat)
                    ? s.promptFormat
                    : 'auto',
                items: [
                  DropdownMenuItem(
                    value: 'auto',
                    child: Text(
                      t.setFormatAuto,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'labels',
                    child: Text(t.setFormatLabels),
                  ),
                  DropdownMenuItem(value: 'xml', child: Text(t.setFormatXml)),
                  DropdownMenuItem(
                    value: 'markdown',
                    child: Text(t.setFormatMarkdown),
                  ),
                ],
                onChanged: (v) => v == null ? null : c.setPromptFormat(v),
              ),
              const SizedBox(height: 8),
              Text(
                t.setAiLength,
                style: Theme.of(context).textTheme.labelMedium,
              ),
              DropdownButton<String>(
                key: const Key('set-ai-length'),
                isExpanded: true,
                value: s.aiLength == 'as_said' ? 'as_said' : 'concise_first',
                items: [
                  DropdownMenuItem(
                    value: 'concise_first',
                    child: Text(
                      t.setLengthConcise,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'as_said',
                    child: Text(t.setLengthAsSaid),
                  ),
                ],
                onChanged: (v) => v == null ? null : c.setAiLength(v),
              ),
            ]),
            _card(context, t.setPrivacyTitle, [
              Text(t.setPrivacyBody),
              TextButton(
                key: const Key('set-privacy-notice'),
                onPressed: () => openLegal(context, LegalDoc.privacy),
                child: Text(t.legalPrivacy),
              ),
            ]),
            _card(context, t.setBackupTitle, [
              Text(t.setBackupBody),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton(
                    key: const Key('set-export'),
                    onPressed: () async {
                      final m = ScaffoldMessenger.of(context);
                      await widget.copyToClipboard(c.exportJson());
                      m.showSnackBar(SnackBar(content: Text(t.setExported)));
                    },
                    child: Text(t.setExport),
                  ),
                  OutlinedButton(
                    key: const Key('set-import'),
                    onPressed: _import,
                    child: Text(t.setImport),
                  ),
                ],
              ),
            ]),
            _card(context, t.setAboutTitle, [
              Text(t.setVersion(kAppVersion), key: const Key('set-version')),
              Wrap(
                spacing: 4,
                children: [
                  for (final d in LegalDoc.values)
                    TextButton(
                      key: Key('set-legal-${d.name}'),
                      onPressed: () => openLegal(context, d),
                      child: Text(legalTitle(t, d)),
                    ),
                ],
              ),
              TextButton(
                onPressed: () => showLicensePage(
                  context: context,
                  applicationName: t.appName,
                  applicationVersion: kAppVersion,
                ),
                child: Text(t.setLicenses),
              ),
            ]),
          ],
        );
      },
    );
  }

  Widget _voiceCard(BuildContext context, AppLocalizations t) {
    final s = widget.controller.settings;
    final m = widget.models;
    final acc = s.voiceSetupAccuracy;
    return ListenableBuilder(
      listenable: m ?? widget.controller,
      builder: (context, _) => _card(context, t.setVoiceTitle, [
        Text(t.setVoiceBody),
        const SizedBox(height: 8),
        Text(
          s.voiceSetupDone && acc != null
              ? t.setVoiceScore((acc * 100).round())
              : t.setVoiceNotDone,
          key: const Key('set-voice-score'),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (widget.onVoiceSetup != null)
              FilledButton.tonal(
                key: const Key('set-voice-setup'),
                onPressed: widget.onVoiceSetup,
                child: Text(s.voiceSetupDone ? t.setVoiceRedo : t.vsOpen),
              ),
            if (widget.onDictionary != null)
              OutlinedButton(
                key: const Key('set-dictionary'),
                onPressed: widget.onDictionary,
                child: Text(t.navDictionary),
              ),
            if (widget.onDeleteVoiceRecordings != null && s.voiceSetupDone)
              TextButton(
                key: const Key('set-voice-delete'),
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  await widget.onDeleteVoiceRecordings!();
                  messenger.showSnackBar(
                    SnackBar(content: Text(t.vsRecordingsDeleted)),
                  );
                },
                child: Text(t.vsDeleteRecordings),
              ),
          ],
        ),
        if (m != null) ...[
          const SizedBox(height: 16),
          Text(t.setModelTitle, style: Theme.of(context).textTheme.labelLarge),
          for (final spec in m.specs) _modelRow(context, t, m, spec),
        ],
      ]),
    );
  }

  Widget _modelRow(
    BuildContext context,
    AppLocalizations t,
    VoiceModelsController m,
    ModelSpec spec,
  ) {
    final active = m.activeId == spec.id;
    final installed = m.installed(spec);
    final busy = m.downloadingId == spec.id;
    final small = Theme.of(context).textTheme.bodySmall;
    return Padding(
      key: Key('set-model-${spec.id}'),
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                active ? Icons.radio_button_checked : Icons.radio_button_off,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  spec.label.isEmpty ? spec.id : spec.label,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              if (active) Text(t.setModelInUse, style: small),
            ],
          ),
          if (spec.note.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 28),
              child: Text(spec.note, style: small),
            ),
          Padding(
            padding: const EdgeInsets.only(left: 20),
            child: Wrap(
              spacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (busy) ...[
                  SizedBox(
                    width: 160,
                    child: LinearProgressIndicator(
                      key: Key('set-model-progress-${spec.id}'),
                      value: m.percent > 0 ? m.percent / 100 : null,
                    ),
                  ),
                  Text(switch (m.phase) {
                    ModelPhase.verifying =>
                      ' ${t.setModelChecking(m.percent)}  ',
                    ModelPhase.extracting ||
                    ModelPhase.done => ' ${t.setModelUnpacking(m.percent)}  ',
                    _ => ' ${t.onbDownloading(m.percent)}  ',
                  }, key: Key('set-model-phase-${spec.id}')),
                  if (m.canPause)
                    TextButton(
                      key: Key('set-model-pause-${spec.id}'),
                      onPressed: m.cancel,
                      child: Text(t.onbPause),
                    ),
                ] else if (!installed)
                  TextButton(
                    key: Key('set-model-download-${spec.id}'),
                    onPressed: m.downloadingId == null
                        ? () => m.download(spec, useWhenDone: true)
                        : null,
                    child: Text(t.setModelDownload(spec.sizeMb)),
                  )
                else if (!active)
                  TextButton(
                    key: Key('set-model-use-${spec.id}'),
                    onPressed: () => m.use(spec),
                    child: Text(t.setModelUse),
                  ),
                if (installed && !m.isStandard(spec) && !busy)
                  TextButton(
                    key: Key('set-model-remove-${spec.id}'),
                    onPressed: () => _confirmRemove(context, t, m, spec),
                    child: Text(t.setModelRemove),
                  ),
              ],
            ),
          ),
          if (busy && m.phase == ModelPhase.extracting)
            Padding(
              padding: const EdgeInsets.only(left: 28, top: 4),
              child: Text(t.setModelUnpackingNote, style: small),
            ),
          if (m.errorFor == spec.id)
            Padding(
              padding: const EdgeInsets.only(left: 28),
              child: Text(
                m.error == 'integrity' ? t.onbModelIntegrity : t.onbModelFailed,
                style: small,
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _confirmRemove(
    BuildContext context,
    AppLocalizations t,
    VoiceModelsController m,
    ModelSpec spec,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.setModelRemoveTitle),
        content: Text(t.setModelRemoveBody(spec.sizeMb)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(t.setCancel),
          ),
          FilledButton(
            key: const Key('set-model-remove-confirm'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(t.setModelRemove),
          ),
        ],
      ),
    );
    if (ok == true) await m.remove(spec);
  }

  Widget _card(BuildContext context, String title, List<Widget> children) =>
      Card(
        margin: const EdgeInsets.only(bottom: 16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              ...children,
            ],
          ),
        ),
      );
}
