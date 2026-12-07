import 'package:test/test.dart';
import 'package:voiceflow_core/voiceflow_core.dart';
import 'helpers.dart';

/// 0.9.3: the Fix button. The person corrects one dictation; the app learns word fixes from the
/// change and checks each one against the rest of the history before it goes live.
void main() {
  final f = RuleFormatter(loadLang());
  final ai = loadProfile('ai_prompting');
  const raw4 = 'Find me the best available deal out there for PSY';

  HistoryEntry entry(String raw, {String? text, int minute = 0}) =>
      HistoryEntry(DateTime(2026, 12, 6, 10, minute), text ?? raw, 'casual',
          raw: raw);

  test('history #4: fixing PSY to PS5 learns "psy -> PS5", switched on', () {
    final typed = f.format(raw4, ai);
    expect(typed, contains('PSY'));
    final fixes = learnFromFix(
        raw: raw4,
        typed: typed,
        corrected: typed.replaceAll('PSY', 'PS5'),
        others: [entry('Schedule the review meeting for Thursday.')]);
    expect(fixes, hasLength(1));
    expect(fixes.single.heard, 'psy');
    expect(fixes.single.expected, 'PS5');
    expect(fixes.single.othersChanged, 0);
    expect(fixes.single.startOn, isTrue);
  });

  test(
      'the learned fix, once saved, makes the next "for PSY" dictation type PS5',
      () async {
    final typed = f.format(raw4, ai);
    final fix = learnFromFix(
            raw: raw4, typed: typed, corrected: typed.replaceAll('PSY', 'PS5'))
        .single;
    final sink = FakeSink();
    final r = await DictationPipeline(
            loadLang(), FakeStt('Find a cheap controller for PSY.'), sink)
        .run(speechPcm(),
            DictationOptions(ai, corrections: {fix.heard: fix.expected}));
    expect(r.status, DictationStatus.ok);
    expect(sink.inserted.join(), contains('PS5'));
    expect(sink.inserted.join(), isNot(contains('PSY')));
  });

  test('a fix that would change other past dictations waits for approval', () {
    final others = [
      entry('The PSY sale ends Friday.', minute: 1),
      entry('Order two PSY controllers.', minute: 2),
      entry('Call the bank.', minute: 3),
    ];
    final fix = learnFromFix(
            raw: raw4,
            typed: raw4,
            corrected: raw4.replaceAll('PSY', 'PS5'),
            others: others)
        .single;
    expect(fix.othersChanged, 2);
    expect(fix.startOn, isFalse);
    expect(fix.examples.first.before, contains('PSY sale'));
    expect(fix.examples.first.after, contains('PS5 sale'));
  });

  test('0.9.6: an everyday word is tied to its sentence, so it can start on',
      () {
    const raw = 'Send the tax to Priya';
    final fix =
        learnFromFix(raw: raw, typed: raw, corrected: 'Send the text to Priya')
            .single;
    expect(fix.heard, 'tax');
    expect(fix.everyday, isTrue);
    expect(fix.cues, ['priya']);
    expect(fix.startOn, isTrue);
  });

  test('an everyday word with no sentence words to tie it to starts off', () {
    const raw = 'send the tax';
    final fix =
        learnFromFix(raw: raw, typed: raw, corrected: 'send the text').single;
    expect(fix.everyday, isTrue);
    expect(fix.cues, isEmpty);
    expect(fix.startOn, isFalse);
  });

  test('0.9.6: an everyday fix only counts other dictations in its context',
      () {
    final now = DateTime(2026, 12, 7);
    final others = [
      HistoryEntry(now, 'x', 'casual', raw: 'I paid my tax to the IRS'),
      HistoryEntry(now, 'x', 'casual', raw: 'Forward the tax to Priya today'),
    ];
    final fix = learnFromFix(
            raw: 'Send the tax to Priya',
            typed: 'Send the tax to Priya',
            corrected: 'Send the text to Priya',
            others: others)
        .single;
    expect(fix.othersChanged, 1);
    expect(fix.examples.single.after, contains('text to Priya'));
  });

  test("a change to the app's formatting is not a hearing mistake", () {
    // The words the person changed are not in what the speech model heard.
    final fixes = learnFromFix(
        raw: 'create a guide for onboarding',
        typed: 'Task: Create a guide for onboarding.',
        corrected: 'Goal: Create a guide for onboarding.');
    expect(fixes, isEmpty);
  });

  test('a rewritten sentence teaches nothing; an unchanged one teaches nothing',
      () {
    expect(
        learnFromFix(
            raw: raw4,
            typed: raw4,
            corrected: 'Please look up console prices this week instead'),
        isEmpty);
    expect(learnFromFix(raw: raw4, typed: raw4, corrected: raw4), isEmpty);
  });

  test('a fix that is already saved is not offered again', () {
    expect(
        learnFromFix(
            raw: raw4,
            typed: raw4,
            corrected: raw4.replaceAll('PSY', 'PS5'),
            existing: {'psy': 'PS5'}),
        isEmpty);
  });

  test('two-word fixes keep the corrected spelling', () {
    const raw = 'Push the change to get hub today';
    final fix = learnFromFix(
            raw: raw, typed: raw, corrected: 'Push the change to GitHub today')
        .single;
    expect(fix.heard, 'get hub');
    expect(fix.expected, 'GitHub');
  });
}
