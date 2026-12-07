import 'package:test/test.dart';
import 'package:voiceflow_core/voiceflow_core.dart';
import 'helpers.dart';

/// 0.9.3: the owner's own history report from 0.9.2 (Dec 6, 2026), each entry as he dictated it.
void main() {
  final f = RuleFormatter(loadLang());
  final ai = loadProfile('ai_prompting');
  final casual = loadProfile('casual');

  test('#5 "create a guide" is a writing request with its requirement', () {
    final o = f.format(
        "Let's try to do some AI prompting. What I want to do is create a guide that will help me convert and be token efficient. So it should do a transition live and give me the output that is more efficient.",
        ai,
        promptStyle: const PromptStyle(format: 'lines'));
    expect(f.lastRoute, 'WRITE');
    expect(
        o,
        'Task: Create a guide that will help me convert and be token efficient.\n'
        'Requirements: Do a transition live and give me the output that is more efficient.');
  });

  test(
      'a spoken "goal is" stays the Goal; "what I want to achieve" without a verb too',
      () {
    final o = f.format(
        'What I want to achieve is a faster checkout for returning customers.',
        ai);
    expect(o, startsWith('Goal: a faster checkout'));
  });

  test('#3 a pause mid-dictation stays a pause, not a full stop', () {
    expect(
        f.format(
            'Does it get... So for example, I made a change. Does that correction get reported somewhere?',
            casual),
        'Does it get... So for example, I made a change. Does that correction get reported somewhere?');
    expect(f.format('Does it get… So I made a change.', casual),
        'Does it get... So I made a change.');
  });

  group('#1 and #2: noise and filler alone type nothing', () {
    for (final s in [
      '[ZO',
      '(coughs)',
      'Okay so...',
      'um',
      'Uh, so.',
      'So...'
    ]) {
      test('"$s" is noise', () => expect(TranscriptNoise.isNoise(s), isTrue));
    }
    for (final s in [
      'Okay.',
      'Yes',
      'Right.',
      'So I think we should go.',
      '[link] goes here now'
    ]) {
      test('"$s" is kept', () => expect(TranscriptNoise.isNoise(s), isFalse));
    }
    test('the pipeline types nothing for "[ZO"', () async {
      final sink = FakeSink();
      final r = await DictationPipeline(
              loadLang(), FakeStt('[ZO', speechSeconds: 2.5), sink)
          .run(speechPcm(), DictationOptions(ai));
      expect(r.status, DictationStatus.noSpeech);
      expect(sink.inserted, isEmpty);
    });
  });

  test('#4 a saved word fix turns "PSY" into "PS5"', () {
    final pp = PostProcessor(loadLang());
    expect(
        pp.fixHeard('Find me the best available deal out there for PSY',
            corrections: {'psy': 'PS5'}),
        'Find me the best available deal out there for PS5');
  });
}
