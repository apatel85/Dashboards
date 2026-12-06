import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

/// Bump when the terms or privacy notice change in a way people must agree to again.
const kLegalVersion = 1;

enum LegalDoc {
  terms('assets/legal/terms.md'),
  privacy('assets/legal/privacy.md'),
  disclaimers('assets/legal/disclaimers.md');

  const LegalDoc(this.asset);
  final String asset;
}

typedef LegalLoader = Future<String> Function(LegalDoc doc);
Future<String> loadLegalAsset(LegalDoc d) => rootBundle.loadString(d.asset);

String legalTitle(AppLocalizations t, LegalDoc d) => switch (d) {
  LegalDoc.terms => t.legalTerms,
  LegalDoc.privacy => t.legalPrivacy,
  LegalDoc.disclaimers => t.legalDisclaimers,
};

void openLegal(
  BuildContext context,
  LegalDoc doc, {
  LegalLoader load = loadLegalAsset,
}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => LegalDocPage(doc: doc, load: load),
  ),
);

/// One legal document, read from the app's assets (a small Markdown subset: #, ## and - lines).
class LegalDocPage extends StatelessWidget {
  const LegalDocPage({
    super.key,
    required this.doc,
    this.load = loadLegalAsset,
  });
  final LegalDoc doc;
  final LegalLoader load;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(legalTitle(t, doc))),
      body: FutureBuilder<String>(
        future: load(doc),
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text(t.legalLoadFailed));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return SelectionArea(
            child: ListView(
              key: Key('legal-${doc.name}'),
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: markdownBlocks(context, snap.data!),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Renders the subset the legal files use. The first "# " heading is skipped (the app bar has
/// the title).
List<Widget> markdownBlocks(BuildContext context, String md) {
  final text = Theme.of(context).textTheme;
  final out = <Widget>[];
  var skippedTitle = false;
  for (final raw in md.split('\n')) {
    final line = raw.trimRight();
    if (line.isEmpty) continue;
    if (line.startsWith('# ')) {
      if (!skippedTitle) {
        skippedTitle = true;
        continue;
      }
      out.add(_gap(Text(line.substring(2), style: text.titleLarge), 20));
    } else if (line.startsWith('## ')) {
      out.add(_gap(Text(line.substring(3), style: text.titleMedium), 20));
    } else if (line.startsWith('- ')) {
      out.add(
        Padding(
          padding: const EdgeInsets.only(top: 6, left: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('•  '),
              Expanded(child: Text(line.substring(2), style: text.bodyMedium)),
            ],
          ),
        ),
      );
    } else {
      out.add(_gap(Text(line, style: text.bodyMedium), 8));
    }
  }
  return out;
}

Widget _gap(Widget w, double top) => Padding(
  padding: EdgeInsets.only(top: top),
  child: w,
);

/// Shown once before the app can be used, and again when [kLegalVersion] goes up.
class LegalAcceptPage extends StatefulWidget {
  const LegalAcceptPage({
    super.key,
    required this.onAccept,
    this.load = loadLegalAsset,
  });
  final Future<void> Function() onAccept;
  final LegalLoader load;
  @override
  State<LegalAcceptPage> createState() => _LegalAcceptPageState();
}

class _LegalAcceptPageState extends State<LegalAcceptPage> {
  bool _agree = false, _saving = false;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    Widget link(LegalDoc d) => TextButton(
      key: Key('legal-open-${d.name}'),
      onPressed: () => openLegal(context, d, load: widget.load),
      child: Text(legalTitle(t, d)),
    );
    final agree = CheckboxListTile(
      key: const Key('legal-agree'),
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      value: _agree,
      onChanged: (v) => setState(() => _agree = v ?? false),
      title: Text(t.legalAgree),
    );
    final go = SizedBox(
      width: double.infinity,
      child: FilledButton(
        key: const Key('legal-continue'),
        onPressed: !_agree || _saving
            ? null
            : () async {
                setState(() => _saving = true);
                await widget.onAccept();
                if (mounted) setState(() => _saving = false);
              },
        child: Text(t.legalContinue),
      ),
    );
    // The agreement and Continue stay pinned at the bottom so they are always on screen,
    // even on a small phone or at large text sizes; only the summary scrolls.
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.legalAcceptTitle, style: text.headlineSmall),
                        const SizedBox(height: 12),
                        for (final p in [
                          t.legalPoint1,
                          t.legalPoint2,
                          t.legalPoint3,
                          t.legalPoint4,
                        ])
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('•  '),
                                Expanded(child: Text(p)),
                              ],
                            ),
                          ),
                        Wrap(
                          spacing: 4,
                          children: [
                            link(LegalDoc.terms),
                            link(LegalDoc.privacy),
                            link(LegalDoc.disclaimers),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [agree, const SizedBox(height: 8), go],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
