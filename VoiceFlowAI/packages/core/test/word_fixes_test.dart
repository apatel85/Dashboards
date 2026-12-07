import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:voiceflow_core/voiceflow_core.dart';
import 'helpers.dart';

/// 0.9.6: word fixes that look at the sentence, sound-alike matching for the person's terms,
/// cloud fixes for words that do not fit (checked on the device), Undo, and Clean flow.
class SpyPolish implements PolishEngine {
  SpyPolish(this.fn);
  final String Function(String content) fn;
  String system = '';
  @override
  String get name => 'spy';
  @override
  bool get isAvailable => true;
  @override
  bool get leavesDevice => true;
  @override
  Future<String> complete(String s, String t,
      {int maxTokens = 1024,
      Duration timeout = const Duration(seconds: 3)}) async {
    system = s;
    return fn(t);
  }
}

String draftOf(String content) =>
    RegExp(r'<draft>([\s\S]*)</draft>').firstMatch(content)!.group(1)!;

void main() {
  group('sounds alike', () {
    test('split or misspelled terms share a key', () {
      expect(soundKey('get hub'), soundKey('GitHub'));
      expect(soundKey('cloud'), soundKey('Claude'));
      expect(soundKey('supa base'), soundKey('Supabase'));
      expect(soundsAlike('van', 'wan'), isTrue); // v and w, often swapped
      expect(soundsAlike('Shopify', 'Supabase'), isFalse);
    });
    test('a short code said letter by letter, or keeping its start', () {
      expect(looselyAlike('PSY', 'PS5'), isTrue);
      expect(looselyAlike('cloud', 'Gemini'), isFalse);
    });
  });

  group('WordFixer on the phone', () {
    test('a fix for a common word only applies in its own context', () {
      final f = WordFixer(corrections: {
        'cloud': 'Claude'
      }, cues: {
        'claude': ['summarize', 'email']
      });
      final (yes, changes) = f.apply('ask cloud to summarize this email');
      expect(yes, 'ask Claude to summarize this email');
      expect(changes, [const WordChange('cloud', 'Claude', 'fix')]);
      final (no, none) = f.apply('the cloud looks dark today');
      expect(no, 'the cloud looks dark today');
      expect(none, isEmpty);
    });

    test('an older fix saved without its sentence still applies', () {
      final f = WordFixer(corrections: {'tax': 'text'});
      expect(f.apply('send the tax now').$1, 'send the text now');
    });

    test('a fix for an unusual word applies anywhere (PSY -> PS5)', () {
      final f = WordFixer(corrections: {
        'psy': 'PS5'
      }, cues: {
        'ps5': ['deal']
      });
      expect(f.apply('any news on the PSY restock').$1,
          'any news on the PS5 restock');
    });

    test('a term heard split in two is joined back', () {
      final f = WordFixer(terms: ['ChatGPT', 'Supabase', 'Claude']);
      final (s, c) = f.apply('ask chat gpt and check supa base');
      expect(s, 'ask ChatGPT and check Supabase');
      expect(c.map((x) => x.source), ['term', 'term']);
      // a short sound across two everyday words is left alone
      expect(f.apply('please call Ed tomorrow').$1, 'please call Ed tomorrow');
    });

    test('one heard word that sounds like a term needs the term\'s context',
        () {
      final f = WordFixer(terms: [
        'Supabase'
      ], cues: {
        'supabase': ['function']
      });
      expect(f.apply('the superbase function failed').$1,
          'the Supabase function failed');
      expect(f.apply('a superbase camp in the hills').$1,
          'a superbase camp in the hills');
    });

    test('a saved fix never makes "the text" or "tax to" into a term', () {
      final f = WordFixer(corrections: {'psy': 'PS5'}, terms: ['text']);
      expect(
          f.apply('I paid my tax to the IRS').$1, 'I paid my tax to the IRS');
      expect(f.apply('read the text now').$1, 'read the text now');
    });

    test('a change undone in History is never made again', () {
      final f = WordFixer(corrections: {'psy': 'PS5'}, blocked: ['psy→ps5']);
      final (s, c) = f.apply('find a deal for PSY');
      expect(s, 'find a deal for PSY');
      expect(c, isEmpty);
    });

    test('learned context comes from the words around the fix', () {
      expect(
          contextCues(
              'I want to find a deal for PS5 today', 'PS5', everydayWords),
          containsAll(['deal', 'find']));
    });
  });

  group('cloud fixes, checked on the device', () {
    final v = PolishValidator(lang: loadLang());

    test('a word that does not fit becomes a sound-alike code (PSY -> PS5)',
        () {
      const sent = 'Find me the best deal out there for PSY.';
      const reply = 'Find me the best deal out there for PS5.';
      expect(v.validate(sent, reply, profileId: 'business', transcript: sent),
          isNull);
      expect(soundAlikeChanges(sent, reply),
          [const WordChange('PSY', 'PS5', 'cloud')]);
    });

    test('a swap to a name that does not sound alike is rejected', () {
      const sent = 'Ask cloud to summarize the email for the team.';
      expect(
          v.validate(sent, 'Ask Gemini to summarize the email for the team.',
              profileId: 'business', transcript: sent),
          'not a sound-alike');
    });

    test('a change the person undid is rejected', () {
      const sent = 'Find me the best deal out there for PSY.';
      expect(
          v.validate(sent, 'Find me the best deal out there for PS5.',
              profileId: 'business', transcript: sent, blocked: ['psy→ps5']),
          'blocked');
    });

    test('the prompt carries the mishearings and the undone changes', () {
      final p = buildPolishPrompt(loadProfile('business'),
          glossary: ['PS5'], misheard: {'psy': 'PS5'}, blocked: ['tax→text']);
      expect(p, contains('OFTEN MISHEARD (heard -> meant): psy -> PS5'));
      expect(p, contains('NEVER CHANGE (heard -> wrong guess): tax -> text'));
      expect(p, contains('does not fit the sentence'));
    });

    test('the prompt stays under the server limit with many fixes', () {
      final many = {for (var i = 0; i < 40; i++) 'heard$i': 'Meant$i'};
      for (final id in ['casual', 'business', 'ai_prompting']) {
        final p = buildPolishPrompt(loadProfile(id),
            glossary: [for (var i = 0; i < 20; i++) 'Term$i'],
            misheard: many,
            blocked: many.keys.map((k) => '$k→x').toList(),
            cleanFlow: true);
        expect(p.length, lessThan(4000), reason: id);
      }
    });

    test('the dictation keeps what the cloud fixed for History', () async {
      final spy = SpyPolish((c) => draftOf(c).replaceAll('PSY', 'PS5'));
      final h = HistoryStore(MemoryHistoryStorage());
      final r = await DictationPipeline(
              loadLang(),
              FakeStt('please find me the best deal out there for PSY'),
              FakeSink(),
              polish: PolishChain([spy]),
              history: h)
          .run(speechPcm(), DictationOptions(loadProfile('business')));
      expect(r.polishUsed, isTrue);
      expect(r.finalText, contains('PS5'));
      expect(spy.system, contains('does not fit the sentence'));
      expect(h.items.single.changes, [const WordChange('PSY', 'PS5', 'cloud')]);
    });

    test('phone fixes are kept with the history entry too', () async {
      final h = HistoryStore(MemoryHistoryStorage());
      await DictationPipeline(loadLang(),
              FakeStt('ask cloud to summarize this email'), FakeSink(),
              history: h)
          .run(
              Uint8List.fromList(speechPcm()),
              DictationOptions(loadProfile('casual'), corrections: {
                'cloud': 'Claude'
              }, fixCues: {
                'claude': ['summarize']
              }));
      expect(h.items.single.text, contains('Claude'));
      expect(
          h.items.single.changes, [const WordChange('cloud', 'Claude', 'fix')]);
      expect(historyReport(h.items), contains('CHANGED: cloud -> Claude'));
    });
  });

  group('Clean flow', () {
    final v = PolishValidator(lang: loadLang());
    const said =
        'so I want to grab dinner on Friday, actually first we need to book the hotel, '
        'and yeah dinner on Friday at seven with Sam, and the hotel should be near the beach';
    const clean =
        'First, we need to book the hotel near the beach. Then dinner on Friday at seven with Sam.';

    test('a reordered casual message passes only with Clean flow on', () {
      expect(v.validate(said, clean, profileId: 'casual', transcript: said),
          'drift');
      expect(
          v.validate(said, clean,
              profileId: 'casual', transcript: said, cleanFlow: true),
          isNull);
    });

    test('Clean flow still rejects new facts and dropped content', () {
      expect(
          v.validate(
              said, '$clean Also invite Priya and her husband to brunch.',
              profileId: 'casual', transcript: said, cleanFlow: true),
          isNotNull);
      expect(
          v.validate(said, 'Book the hotel.',
              profileId: 'casual', transcript: said, cleanFlow: true),
          'drift');
    });

    test('the prompt asks for a clear order only when Clean flow is on', () {
      final on = buildPolishPrompt(loadProfile('casual'), cleanFlow: true);
      final off = buildPolishPrompt(loadProfile('casual'));
      expect(on, contains('Put the ideas in a clear order'));
      expect(on, isNot(contains('Keep the speaker\'s words, word order')));
      expect(off, isNot(contains('Put the ideas in a clear order')));
    });

    test('Casual stays offline unless Clean flow is on', () async {
      // The draft already has "7", and a reply must keep the number as written.
      final spy = SpyPolish((c) => clean.replaceAll('seven', '7'));
      final chain = PolishChain([spy]);
      final off = await DictationPipeline(loadLang(), FakeStt(said), FakeSink(),
              polish: chain)
          .run(speechPcm(), DictationOptions(loadProfile('casual')));
      expect(off.polishUsed, isFalse);
      final on = await DictationPipeline(loadLang(), FakeStt(said), FakeSink(),
              polish: chain)
          .run(speechPcm(),
              DictationOptions(loadProfile('casual'), cleanFlow: true));
      expect(on.polishUsed, isTrue);
      expect(on.finalText, contains('First, we need to book the hotel'));
    });
  });

  test('settings keep cues, undone changes and Clean flow', () {
    final s = Settings()
      ..fixCues = {
        'ps5': ['deal']
      }
      ..fixBlocks = ['tax→text']
      ..cleanFlow = true;
    final back = Settings.fromJson(s.toJson());
    expect(back.fixCues, {
      'ps5': ['deal']
    });
    expect(back.fixBlocks, ['tax→text']);
    expect(back.cleanFlow, isTrue);
  });
}
