import 'package:test/test.dart';
import 'package:voiceflow_core/voiceflow_core.dart';
import 'helpers.dart';

/// 0.9.0 prompt-mode rules: clause splitting, requirements, the rewrite text slot and route
/// templates. Rules only: nothing is added that the speaker did not say, except the empty slot.
void main() {
  final f = RuleFormatter(loadLang());
  final p = loadProfile('ai_prompting');
  String fmt(String s, [String format = 'lines']) =>
      f.format(s, p, promptStyle: PromptStyle(format: format));

  test('a rewrite request gets a slot for the text in every layout', () {
    const s =
        'we should rewrite this message to my landlord so it sounds polite, they were upset about the noise last weekend and I want to say sorry';
    expect(fmt(s), contains('Text: [paste the message here]'));
    expect(fmt(s), startsWith('Task: Rewrite this message'));
    expect(fmt(s, 'xml'), contains('<text>[paste the message here]</text>'));
    expect(fmt(s, 'markdown'), contains('### Text\n[paste the message here]'));
    expect(f.lastRoute, 'REWRITE');
  });

  test(
      'properties of the thing asked for become requirements, "I don\'t want" becomes avoid',
      () {
    final o = fmt(
        'build a small script that renames my photos by date and it should work on Windows and I don\'t want any extra installs, just keep it fast');
    expect(o, contains('Requirements: Work on Windows; Keep it fast.'));
    expect(o, contains('Avoid: extra installs'));
  });

  test(
      '"let me know" goes to Output and an idea put as a question stays background',
      () {
    final o = fmt(
        'review the onboarding flow of my app and find where people drop off. My thought is, what if we cut the sign up step? Let me know what you think about that.');
    expect(o, contains('Output: Let me know what you think about that.'));
    expect(o,
        contains('Context: My thought is, what if we cut the sign up step?'));
  });

  test('a short general question still stays one plain line', () {
    expect(fmt('what is the capital of Australia'), isNot(contains('Task:')));
  });

  test('a wh-word keeps an embedded clause in its sentence', () {
    final o =
        f.format('tell me which bats are good and what level they\'re for', p);
    expect(o, isNot(contains('level. They')));
  });
}
