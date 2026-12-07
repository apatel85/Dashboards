import 'package:material_ui/material_ui.dart';
import 'package:voiceflow_core/voiceflow_core.dart' show everydayWords;

import '../l10n/app_localizations.dart';
import '../state/settings_controller.dart';

/// Your words (names and terms to spell your way) and word fixes ("when it hears X, write Y").
/// The voice setup fills both; this page lets you see and change them.
class DictionaryPage extends StatefulWidget {
  const DictionaryPage({super.key, required this.settings, this.onVoiceSetup});
  final SettingsController settings;

  /// Opens the voice setup (shown in the empty state).
  final VoidCallback? onVoiceSetup;

  @override
  State<DictionaryPage> createState() => _DictionaryPageState();
}

class _DictionaryPageState extends State<DictionaryPage> {
  final _word = TextEditingController();
  final _heard = TextEditingController();
  final _write = TextEditingController();

  @override
  void dispose() {
    _word.dispose();
    _heard.dispose();
    _write.dispose();
    super.dispose();
  }

  void _undoable(String message, VoidCallback undo) {
    final t = AppLocalizations.of(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: SnackBarAction(label: t.undo, onPressed: undo),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final c = widget.settings;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final words = c.settings.dictionary;
        final fixes = c.settings.corrections.entries.toList()
          ..sort((a, b) => a.key.compareTo(b.key));
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(t.navDictionary, style: text.headlineSmall),
            const SizedBox(height: 4),
            Text(t.dictIntro),
            if (words.isEmpty &&
                fixes.isEmpty &&
                widget.onVoiceSetup != null) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.dictEmpty),
                      const SizedBox(height: 8),
                      FilledButton.tonal(
                        key: const Key('dict-voice-setup'),
                        onPressed: widget.onVoiceSetup,
                        child: Text(t.vsOpen),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),
            Text(t.dictWordsTitle, style: text.titleMedium),
            Text(t.dictWordsBody, style: text.bodySmall),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('dict-word'),
                    controller: _word,
                    decoration: InputDecoration(labelText: t.dictWordLabel),
                    onSubmitted: (_) => _addWord(),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  key: const Key('dict-add-word'),
                  onPressed: _addWord,
                  child: Text(t.dictAdd),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (words.isEmpty)
              Text(t.dictNoWords, style: text.bodySmall)
            else
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final w in words)
                    InputChip(
                      key: Key('dict-chip-$w'),
                      label: Text(w),
                      onDeleted: () async {
                        await c.removeWord(w);
                        _undoable(t.dictRemoved(w), () => c.addWord(w));
                      },
                      deleteButtonTooltipMessage: t.dictRemove,
                    ),
                ],
              ),
            const SizedBox(height: 32),
            Text(t.dictFixesTitle, style: text.titleMedium),
            Text(t.dictFixesBody, style: text.bodySmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 200,
                  child: TextField(
                    key: const Key('dict-heard'),
                    controller: _heard,
                    decoration: InputDecoration(labelText: t.dictHeardLabel),
                  ),
                ),
                SizedBox(
                  width: 200,
                  child: TextField(
                    key: const Key('dict-write'),
                    controller: _write,
                    decoration: InputDecoration(labelText: t.dictWriteLabel),
                    onSubmitted: (_) => _addFix(),
                  ),
                ),
                FilledButton(
                  key: const Key('dict-add-fix'),
                  onPressed: _addFix,
                  child: Text(t.dictAdd),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (fixes.isEmpty)
              Text(t.dictNoFixes, style: text.bodySmall)
            else
              for (final e in fixes)
                ListTile(
                  key: Key('dict-fix-${e.key}'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(t.vsFixLine(e.key, e.value)),
                  subtitle: _contextLine(t, e.key, e.value),
                  trailing: IconButton(
                    tooltip: t.dictRemove,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      final cues =
                          c.settings.fixCues[e.value.toLowerCase()] ?? const [];
                      await c.removeCorrection(e.key);
                      _undoable(
                        t.dictRemoved(e.key),
                        () => c.setCorrection(e.key, e.value, cues: cues),
                      );
                    },
                  ),
                ),
            if (c.settings.fixBlocks.isNotEmpty) ...[
              const SizedBox(height: 32),
              Text(t.dictUndoneTitle, style: text.titleMedium),
              Text(t.dictUndoneBody, style: text.bodySmall),
              for (final b in c.settings.fixBlocks)
                ListTile(
                  key: Key('dict-undone-$b'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(b.replaceAll('→', ' → ')),
                  trailing: TextButton(
                    onPressed: () => c.unblockChange(b),
                    child: Text(t.dictAllowAgain),
                  ),
                ),
            ],
          ],
        );
      },
    );
  }

  /// For a fix of common words: the words it needs nearby before it applies.
  Widget? _contextLine(AppLocalizations t, String heard, String expected) {
    final common = heard.split(' ').every(everydayWords.contains);
    final cues = widget.settings.settings.fixCues[expected.toLowerCase()];
    if (!common || cues == null || cues.isEmpty) return null;
    return Text(t.dictFixContext(cues.take(4).join(', ')));
  }

  Future<void> _addWord() async {
    final w = _word.text.trim();
    if (w.isEmpty) return;
    await widget.settings.addWord(w);
    _word.clear();
  }

  Future<void> _addFix() async {
    if (_heard.text.trim().isEmpty || _write.text.trim().isEmpty) return;
    await widget.settings.setCorrection(_heard.text, _write.text);
    _heard.clear();
    _write.clear();
  }
}
