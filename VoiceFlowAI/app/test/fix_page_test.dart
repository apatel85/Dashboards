import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voiceflow_app/ui/history_page.dart';
import 'package:voiceflow_app/ui/home_page.dart';
import 'package:voiceflow_app/state/app_controller.dart';
import 'package:voiceflow_app/state/settings_controller.dart';
import 'package:voiceflow_core/voiceflow_core.dart';

import 'helpers.dart';

/// 0.9.3: the Fix button on History and Home. The owner's history #4: "PSY" should be "PS5".
void main() {
  late HistoryStore store;
  late Settings s;
  late SettingsController sc;
  const raw4 = 'Find me the best available deal out there for PSY';
  const typed4 = 'Find me the best available deal out there for PSY.';

  setUp(() {
    store = HistoryStore(MemoryHistoryStorage());
    s = Settings();
    sc = SettingsController(s, () async {});
  });

  Future<AppController> mountHistory(WidgetTester t) async {
    size(t, const Size(900, 3000));
    final c = await makeController(t);
    addTearDown(sc.dispose);
    await t.pumpWidget(
      host(HistoryPage(store: store, controller: c, settings: sc)),
    );
    await t.pumpAndSettle();
    return c;
  }

  Future<void> correct(WidgetTester t, String text) async {
    await t.enterText(find.byKey(const Key('fix-text')), text);
    await t.tap(find.byKey(const Key('fix-next')));
    await t.pumpAndSettle();
  }

  testWidgets(
    'History #4: Fix, change PSY to PS5, save: the word fix is kept',
    (t) async {
      await store.add(typed4, 'ai_prompting', raw: raw4);
      final c = await mountHistory(t);
      final e = store.items.single;
      await t.tap(
        find.byKey(Key('history-fix-${e.at.microsecondsSinceEpoch}')),
      );
      await t.pumpAndSettle();
      expect(
        find.text(typed4),
        findsOneWidget,
      ); // the field starts with what was typed
      await correct(t, typed4.replaceAll('PSY', 'PS5'));
      expect(find.text('“psy” → PS5'), findsOneWidget);
      expect(find.text('Changes no other saved dictation.'), findsOneWidget);
      final tile = t.widget<CheckboxListTile>(
        find.byKey(const Key('fix-rule-psy')),
      );
      expect(tile.value, isTrue);
      await t.tap(find.byKey(const Key('fix-save')));
      await t.pumpAndSettle();
      expect(s.corrections, {'psy': 'PS5'});
      expect(find.text('1 word fix saved'), findsOneWidget);
      // and the next dictation uses it
      expect(
        PostProcessor(c.assets.lang)
            .fixHeard('A cheap controller for PSY', corrections: s.corrections),
        'A cheap controller for PS5',
      );
    },
  );

  testWidgets(
    'a fix that would change other dictations starts unticked and shows them',
    (t) async {
      await store.add(
        'The PSY sale ends Friday.',
        'casual',
        raw: 'the PSY sale ends friday',
      );
      await store.add(typed4, 'ai_prompting', raw: raw4);
      await mountHistory(t);
      final e = store.items.first; // newest
      expect(e.raw, raw4);
      await t.tap(
        find.byKey(Key('history-fix-${e.at.microsecondsSinceEpoch}')),
      );
      await t.pumpAndSettle();
      await correct(t, typed4.replaceAll('PSY', 'PS5'));
      expect(
        find.text('Would also change 1 other saved dictation:'),
        findsOneWidget,
      );
      expect(find.textContaining('PS5 sale'), findsOneWidget);
      expect(
        t.widget<CheckboxListTile>(find.byKey(const Key('fix-rule-psy'))).value,
        isFalse,
      );
      // nothing ticked: saving keeps nothing
      await t.tap(find.byKey(const Key('fix-save')));
      await t.pumpAndSettle();
      expect(s.corrections, isEmpty);
      // approving it on a second try saves it
      await t.tap(
        find.byKey(Key('history-fix-${e.at.microsecondsSinceEpoch}')),
      );
      await t.pumpAndSettle();
      await correct(t, typed4.replaceAll('PSY', 'PS5'));
      await t.tap(find.byKey(const Key('fix-rule-psy')));
      await t.pump();
      await t.tap(find.byKey(const Key('fix-save')));
      await t.pumpAndSettle();
      expect(s.corrections, {'psy': 'PS5'});
    },
  );

  testWidgets('a rewrite teaches nothing and says why', (t) async {
    await store.add(typed4, 'ai_prompting', raw: raw4);
    await mountHistory(t);
    final e = store.items.single;
    await t.tap(find.byKey(Key('history-fix-${e.at.microsecondsSinceEpoch}')));
    await t.pumpAndSettle();
    await correct(t, 'Please compare console prices this week.');
    expect(find.byKey(const Key('fix-none')), findsOneWidget);
    expect(find.byKey(const Key('fix-save')), findsNothing);
  });

  testWidgets('no Fix button without settings', (t) async {
    size(t, const Size(900, 3000));
    final c = await makeController(t);
    await store.add(typed4, 'ai_prompting', raw: raw4);
    await t.pumpWidget(host(HistoryPage(store: store, controller: c)));
    await t.pumpAndSettle();
    expect(find.textContaining('history-fix'), findsNothing);
    expect(find.text('Fix'), findsNothing);
  });

  testWidgets('Home: "Fix last dictation" opens the newest saved dictation', (
    t,
  ) async {
    size(t, const Size(900, 3000));
    final c = await makeController(t);
    addTearDown(sc.dispose);
    await store.add('Older one.', 'casual', raw: 'older one');
    await store.add(typed4, 'ai_prompting', raw: raw4);
    await t.pumpWidget(
      host(HomePage(controller: c, settings: sc, history: store)),
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('home-fix-last')));
    await t.pumpAndSettle();
    expect(find.text(typed4), findsOneWidget);
    await correct(t, typed4.replaceAll('PSY', 'PS5'));
    await t.tap(find.byKey(const Key('fix-save')));
    await t.pumpAndSettle();
    expect(s.corrections, {'psy': 'PS5'});
  });

  testWidgets('Home: with nothing saved it says how to start', (t) async {
    size(t, const Size(900, 3000));
    final c = await makeController(t);
    addTearDown(sc.dispose);
    await t.pumpWidget(
      host(HomePage(controller: c, settings: sc, history: store)),
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('home-fix-last')));
    await t.pumpAndSettle();
    expect(
      find.textContaining('No saved dictation to fix yet'),
      findsOneWidget,
    );
  });

  testWidgets('Fix page fits a small phone with large text', (t) async {
    size(t, const Size(320, 480));
    final c = await makeController(t);
    addTearDown(sc.dispose);
    await store.add(typed4, 'ai_prompting', raw: raw4);
    await t.pumpWidget(
      host(
        HistoryPage(store: store, controller: c, settings: sc),
        textScale: 1.3,
      ),
    );
    await t.pumpAndSettle();
    final e = store.items.single;
    final fix = find.byKey(Key('history-fix-${e.at.microsecondsSinceEpoch}'));
    await t.scrollUntilVisible(
      fix,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await t.ensureVisible(fix);
    await t.pumpAndSettle();
    await t.tap(fix, warnIfMissed: true);
    await t.pumpAndSettle();
    await t.enterText(
      find.byKey(const Key('fix-text')),
      typed4.replaceAll('PSY', 'PS5'),
    );
    await t.ensureVisible(find.byKey(const Key('fix-next')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('fix-next')));
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const Key('fix-save')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('fix-save')));
    await t.pumpAndSettle();
    expect(s.corrections, {'psy': 'PS5'});
    expect(t.takeException(), isNull);
  });
}
