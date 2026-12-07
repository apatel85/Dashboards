import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voiceflow_app/ui/dictionary_page.dart';
import 'package:voiceflow_app/ui/history_page.dart';
import 'package:voiceflow_app/state/settings_controller.dart';
import 'package:voiceflow_core/voiceflow_core.dart';

import 'helpers.dart';

/// 0.9.6: History shows each word the app changed, and Undo stops that change for good.
void main() {
  late HistoryStore store;
  late Settings s;
  late SettingsController sc;

  setUp(() {
    store = HistoryStore(MemoryHistoryStorage());
    s = Settings();
    sc = SettingsController(s, () async {});
  });

  Future<void> mountHistory(WidgetTester t) async {
    size(t, const Size(900, 3000));
    final c = await makeController(t);
    addTearDown(sc.dispose);
    await t.pumpWidget(
      host(HistoryPage(store: store, controller: c, settings: sc)),
    );
    await t.pumpAndSettle();
  }

  testWidgets('a cloud fix shows with Undo, and Undo blocks it', (t) async {
    await store.add(
      'Find me the best deal out there for PS5.',
      'business',
      raw: 'find me the best deal out there for PSY',
      polished: true,
      changes: const [WordChange('PSY', 'PS5', 'cloud')],
    );
    await mountHistory(t);
    final e = store.items.single;
    expect(find.text('Changed'), findsOneWidget);
    expect(find.text('PSY → PS5 (cloud polish)'), findsOneWidget);
    final undo = find.byKey(
      Key('history-undo-${e.at.microsecondsSinceEpoch}-0'),
    );
    await t.tap(undo);
    await t.pumpAndSettle();
    expect(s.fixBlocks, ['psy→ps5']);
    expect(
      find.textContaining("won't change \"PSY\" to \"PS5\" again"),
      findsOneWidget,
    );
    expect(find.text('Undone'), findsOneWidget);
    expect(t.widget<TextButton>(undo).onPressed, isNull);
    // and the next dictation does not make it
    expect(
      WordFixer(
        corrections: {'psy': 'PS5'},
        blocked: s.fixBlocks,
      ).apply('a deal for PSY').$1,
      'a deal for PSY',
    );
  });

  testWidgets('undoing a saved fix also removes that fix', (t) async {
    s.corrections = {'cloud': 'Claude'};
    s.fixCues = {
      'claude': ['summarize'],
    };
    await store.add(
      'Ask Claude to summarize this.',
      'casual',
      raw: 'ask cloud to summarize this',
      changes: const [WordChange('cloud', 'Claude', 'fix')],
    );
    await mountHistory(t);
    expect(find.text('cloud → Claude (your fix)'), findsOneWidget);
    final e = store.items.single;
    await t.tap(
      find.byKey(Key('history-undo-${e.at.microsecondsSinceEpoch}-0')),
    );
    await t.pumpAndSettle();
    expect(s.corrections, isEmpty);
    expect(s.fixBlocks, ['cloud→claude']);
  });

  testWidgets('the Dictionary lists undone changes and can allow them again', (
    t,
  ) async {
    size(t, const Size(900, 2400));
    s.corrections = {'tax': 'text'};
    s.fixCues = {
      'text': ['priya', 'message'],
    };
    s.fixBlocks = ['psy→ps5'];
    addTearDown(sc.dispose);
    await t.pumpWidget(host(DictionaryPage(settings: sc)));
    await t.pumpAndSettle();
    expect(find.text('Only in sentences with: priya, message'), findsOneWidget);
    expect(find.text('Changes you undid'), findsOneWidget);
    expect(find.text('psy → ps5'), findsOneWidget);
    await t.tap(find.text('Allow again'));
    await t.pumpAndSettle();
    expect(s.fixBlocks, isEmpty);
    expect(find.text('Changes you undid'), findsNothing);
  });

  test('saving a fix keeps its sentence words and lifts an undo', () async {
    s.fixBlocks = ['psy→ps5'];
    await sc.setCorrection('PSY', 'PS5', cues: ['deal', 'find']);
    expect(s.corrections, {'psy': 'PS5'});
    expect(s.fixCues, {
      'ps5': ['deal', 'find'],
    });
    expect(s.fixBlocks, isEmpty);
    await sc.removeCorrection('psy');
    expect(s.fixCues, isEmpty);
  });
}
