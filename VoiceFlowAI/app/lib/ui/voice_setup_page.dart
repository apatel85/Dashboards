import 'package:material_ui/material_ui.dart';
import 'package:voiceflow_core/voiceflow_core.dart' show ModelPhase;

import '../l10n/app_localizations.dart';
import '../state/voice_models_controller.dart';
import '../state/voice_setup_controller.dart';
import '../state/voice_tools.dart';
import 'legal_page.dart';

/// The optional quick voice setup: consent, read sentences, see the score, keep fixes.
class VoiceSetupPage extends StatefulWidget {
  const VoiceSetupPage({super.key, required this.controller, this.models});
  final VoiceSetupController controller;
  final VoiceModelsController? models;

  @override
  State<VoiceSetupPage> createState() => _VoiceSetupPageState();
}

class _VoiceSetupPageState extends State<VoiceSetupPage> {
  VoiceSetupController get c => widget.controller;

  @override
  void dispose() {
    c.cancel();
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(t.vsTitle)),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([c, ?widget.models]),
          builder: (context, _) => Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: switch (c.stage) {
                  VoiceSetupStage.intro => _intro(context, t),
                  VoiceSetupStage.reading => _reading(context, t),
                  VoiceSetupStage.comparing => _comparing(context, t),
                  VoiceSetupStage.result => _result(context, t),
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _intro(BuildContext context, AppLocalizations t) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(t.vsIntroTitle, style: text.headlineSmall),
        const SizedBox(height: 12),
        Text(t.vsIntroBody),
        const SizedBox(height: 12),
        Text(t.vsIntroPrivacy, key: const Key('vs-privacy')),
        TextButton(
          onPressed: () => openLegal(context, LegalDoc.privacy),
          child: Text(t.legalPrivacy),
        ),
        CheckboxListTile(
          key: const Key('vs-consent'),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: c.consent,
          onChanged: (v) => c.setConsent(v ?? false),
          title: Text(t.vsConsent),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton(
              key: const Key('vs-start'),
              onPressed: c.consent ? c.start : null,
              child: Text(t.vsStart),
            ),
            TextButton(
              key: const Key('vs-not-now'),
              onPressed: () => Navigator.of(context).maybePop(),
              child: Text(t.vsNotNow),
            ),
          ],
        ),
      ],
    );
  }

  Widget _reading(BuildContext context, AppLocalizations t) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final last = c.heard[c.index - 1];
    final error = switch (c.error) {
      'mic' => t.vsErrorMic,
      'short' => t.vsErrorShort,
      'model' => t.vsErrorModel,
      _ => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(t.vsProgress(c.index + 1, c.total), key: const Key('vs-progress')),
        const SizedBox(height: 8),
        LinearProgressIndicator(value: (c.index) / c.total),
        const SizedBox(height: 24),
        Text(t.vsReadThis, style: text.labelLarge),
        const SizedBox(height: 8),
        Text(
          c.sentence,
          key: const Key('vs-sentence'),
          style: text.headlineSmall,
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 56,
          child: FilledButton.icon(
            key: const Key('vs-record'),
            style: c.recording
                ? FilledButton.styleFrom(backgroundColor: scheme.error)
                : null,
            onPressed: c.transcribing ? null : c.toggleRecord,
            icon: Icon(c.recording ? Icons.stop : Icons.mic),
            label: Text(c.recording ? t.vsStop : t.vsRecord),
          ),
        ),
        const SizedBox(height: 12),
        if (c.recording) Text(t.vsListening),
        if (c.transcribing) ...[
          const LinearProgressIndicator(),
          const SizedBox(height: 4),
          Text(t.vsChecking),
        ],
        if (error != null)
          Text(
            error,
            key: const Key('vs-error'),
            style: TextStyle(color: scheme.error),
          ),
        if (last != null && !c.recording && !c.transcribing) ...[
          const SizedBox(height: 8),
          Text(
            t.vsLastHeard(last),
            key: const Key('vs-last-heard'),
            style: text.bodySmall,
          ),
        ],
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton(
              key: const Key('vs-skip'),
              onPressed: c.recording || c.transcribing ? null : c.skipSentence,
              child: Text(t.vsSkipSentence),
            ),
            TextButton(
              key: const Key('vs-finish'),
              onPressed: c.canFinish && !c.recording && !c.transcribing
                  ? c.finish
                  : null,
              child: Text(t.vsFinishNow(c.heard.length)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _comparing(BuildContext context, AppLocalizations t) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(t.vsComparing),
      const SizedBox(height: 12),
      const LinearProgressIndicator(),
    ],
  );

  Widget _result(BuildContext context, AppLocalizations t) {
    final text = Theme.of(context).textTheme;
    final r = c.result!;
    final pct = (r.accuracy * 100).round();
    final m = widget.models;
    final bigger = m?.bigger;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          t.vsResultTitle(pct),
          key: const Key('vs-score'),
          style: text.headlineSmall,
        ),
        const SizedBox(height: 8),
        Text(
          pct >= 95
              ? t.vsResultGreat
              : pct >= 90
              ? t.vsResultGood
              : t.vsResultLow,
        ),
        if (c.biggerAccuracy != null) ...[
          const SizedBox(height: 12),
          Text(
            c.switchedToBigger
                ? t.vsCompareSwitched(
                    (c.standardAccuracy! * 100).round(),
                    (c.biggerAccuracy! * 100).round(),
                  )
                : t.vsCompareKept(
                    (c.standardAccuracy! * 100).round(),
                    (c.biggerAccuracy! * 100).round(),
                  ),
            key: const Key('vs-compare-result'),
          ),
        ],
        if (bigger != null && c.canCompare && c.biggerAccuracy == null) ...[
          const SizedBox(height: 16),
          _biggerModel(context, t, m!, r.suggestBiggerModel),
        ],
        if (r.fixes.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(t.vsFixesTitle, style: text.titleMedium),
          Text(t.vsFixesBody, style: text.bodySmall),
          for (final f in r.fixes)
            CheckboxListTile(
              key: Key('vs-fix-${f.heard}'),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: c.keepFixes.contains(f),
              onChanged: (_) => c.toggleFix(f),
              title: Text(t.vsFixLine(f.heard, f.expected)),
              subtitle: f.safe ? null : Text(t.vsFixCheck),
            ),
        ],
        if (r.terms.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(t.vsTermsTitle, style: text.titleMedium),
          Wrap(
            spacing: 8,
            children: [
              for (final w in r.terms)
                FilterChip(
                  key: Key('vs-term-$w'),
                  label: Text(w),
                  selected: c.keepTerms.contains(w),
                  onSelected: (_) => c.toggleTerm(w),
                ),
            ],
          ),
        ],
        if (c.error == 'model') ...[
          const SizedBox(height: 8),
          Text(t.vsErrorModel),
        ],
        const SizedBox(height: 24),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton(
              key: const Key('vs-save'),
              onPressed: () async {
                final nav = Navigator.of(context);
                final messenger = ScaffoldMessenger.of(context);
                await c.save();
                messenger.showSnackBar(SnackBar(content: Text(t.vsSaved)));
                await nav.maybePop();
              },
              child: Text(t.vsSave),
            ),
            TextButton(
              key: const Key('vs-delete-recordings'),
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                await c.deleteRecordings();
                messenger.showSnackBar(
                  SnackBar(content: Text(t.vsRecordingsDeleted)),
                );
              },
              child: Text(t.vsDeleteRecordings),
            ),
          ],
        ),
      ],
    );
  }

  Widget _biggerModel(
    BuildContext context,
    AppLocalizations t,
    VoiceModelsController m,
    bool suggested,
  ) {
    final s = m.bigger!;
    final busy = m.downloadingId == s.id;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              suggested ? t.vsBiggerSuggested : t.vsBiggerOptional,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            Text(t.vsBiggerBody(s.sizeMb)),
            const SizedBox(height: 8),
            if (busy) ...[
              LinearProgressIndicator(
                value: m.percent > 0 ? m.percent / 100 : null,
              ),
              const SizedBox(height: 4),
              Text(switch (m.phase) {
                ModelPhase.verifying => t.setModelChecking(m.percent),
                ModelPhase.extracting ||
                ModelPhase.done => t.setModelUnpacking(m.percent),
                _ => t.onbDownloading(m.percent),
              }),
              if (m.phase == ModelPhase.extracting)
                Text(t.setModelUnpackingNote),
              if (m.canPause)
                TextButton(onPressed: m.cancel, child: Text(t.onbPause)),
            ] else if (!m.installed(s))
              FilledButton.tonal(
                key: const Key('vs-download-bigger'),
                onPressed: () => m.download(s),
                child: Text(t.vsDownloadBigger),
              )
            else
              FilledButton.tonal(
                key: const Key('vs-compare'),
                onPressed: c.compareWithBigger,
                child: Text(t.vsCompare),
              ),
            if (m.errorFor == s.id) Text(t.onbModelFailed),
          ],
        ),
      ),
    );
  }
}

/// Opens the voice setup as its own screen.
Future<void> openVoiceSetup(BuildContext context, VoiceTools tools) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            VoiceSetupPage(controller: tools.newSetup(), models: tools.models),
      ),
    );
