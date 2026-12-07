import 'package:material_ui/material_ui.dart';
import 'package:voiceflow_core/voiceflow_core.dart';

import '../l10n/app_localizations.dart';
import '../state/settings_controller.dart';

/// Opens the Fix page for [entry] and returns how many word fixes were saved.
Future<int?> openFixPage(
  BuildContext context, {
  required HistoryEntry entry,
  required HistoryStore store,
  required SettingsController settings,
}) => Navigator.of(context).push<int>(
  MaterialPageRoute(
    builder: (_) => FixPage(entry: entry, store: store, settings: settings),
  ),
);

/// Fix one dictation: the person corrects the text, the app works out which wrong words that
/// teaches, replays each word fix on the rest of the history, and saves the ones they keep.
/// Fixes that would also change other dictations, or are common words, start unticked.
class FixPage extends StatefulWidget {
  const FixPage({
    super.key,
    required this.entry,
    required this.store,
    required this.settings,
  });
  final HistoryEntry entry;
  final HistoryStore store;
  final SettingsController settings;

  @override
  State<FixPage> createState() => _FixPageState();
}

class _FixPageState extends State<FixPage> {
  late final TextEditingController _text = TextEditingController(
    text: widget.entry.text,
  );
  List<LearnedFix>? _fixes;
  final Set<LearnedFix> _on = {};

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _next() {
    final e = widget.entry;
    final fixes = learnFromFix(
      raw: e.raw,
      typed: e.text,
      corrected: _text.text,
      others: widget.store.items.where((x) => x.at != e.at),
      existing: widget.settings.settings.corrections,
    );
    setState(() {
      _fixes = fixes;
      _on
        ..clear()
        ..addAll(fixes.where((f) => f.startOn));
    });
  }

  Future<void> _save() async {
    final keep = [
      for (final f in _fixes ?? const <LearnedFix>[])
        if (_on.contains(f)) f,
    ];
    for (final f in keep) {
      await widget.settings.setCorrection(f.heard, f.expected, cues: f.cues);
    }
    if (mounted) Navigator.of(context).pop(keep.length);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final fixes = _fixes;
    final raw = widget.entry.raw.trim();
    return Scaffold(
      appBar: AppBar(title: Text(t.fixTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            if (fixes == null) ...[
              Text(t.fixIntro),
              if (raw.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(t.fixHeard(raw), style: theme.textTheme.bodySmall),
              ],
              const SizedBox(height: 16),
              TextField(
                key: const Key('fix-text'),
                controller: _text,
                autofocus: true,
                minLines: 3,
                maxLines: 12,
                decoration: InputDecoration(
                  labelText: t.fixField,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  key: const Key('fix-next'),
                  onPressed: _next,
                  child: Text(t.fixNext),
                ),
              ),
            ] else ...[
              if (fixes.isEmpty)
                Text(t.fixNone, key: const Key('fix-none'))
              else ...[
                Text(t.fixReview, style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(t.fixReviewIntro),
                const SizedBox(height: 8),
                for (final f in fixes) _fixTile(t, theme, f),
              ],
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 12,
                runSpacing: 8,
                children: [
                  TextButton(
                    key: const Key('fix-back'),
                    onPressed: () => setState(() => _fixes = null),
                    child: Text(t.fixBack),
                  ),
                  if (fixes.isNotEmpty)
                    FilledButton(
                      key: const Key('fix-save'),
                      onPressed: _save,
                      child: Text(t.fixSave),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _fixTile(AppLocalizations t, ThemeData theme, LearnedFix f) {
    final notes = <Widget>[
      Text(f.othersChanged == 0 ? t.fixClean : t.fixOthers(f.othersChanged)),
      for (final x in f.examples)
        Padding(
          padding: const EdgeInsets.only(left: 8, top: 2),
          child: Text(
            '${x.before}\n→ ${x.after}',
            style: theme.textTheme.bodySmall,
          ),
        ),
      if (f.everyday)
        Text(f.cues.isEmpty ? t.fixEveryday : t.fixEverydayContext),
    ];
    return CheckboxListTile(
      key: Key('fix-rule-${f.heard}'),
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      value: _on.contains(f),
      onChanged: (v) => setState(() => v == true ? _on.add(f) : _on.remove(f)),
      title: Text(t.fixRule(f.heard, f.expected)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: notes,
      ),
    );
  }
}
