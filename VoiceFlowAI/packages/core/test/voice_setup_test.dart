import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:voiceflow_core/voiceflow_core.dart';

void main() {
  group('voice setup scoring', () {
    test('a perfect read scores 100% and suggests nothing', () {
      final r = scoreVoiceSetup([
        for (final s in voiceSetupSentences.take(5)) (s, s),
      ]);
      expect(r.accuracy, 1.0);
      expect(r.fixes, isEmpty);
      expect(r.suggestBiggerModel, isFalse);
    });

    test('a misheard product name becomes a ticked fix and a dictionary term',
        () {
      final r = scoreVoiceSetup([
        (
          'The Supabase function failed, so check the logs on GitHub.',
          'The super base function failed, so check the logs on GitHub.',
        ),
      ]);
      expect(r.fixes, [const VoiceFix('super base', 'Supabase', safe: true)]);
      expect(r.fixes.single.safe, isTrue);
      expect(r.terms, ['Supabase']);
      expect(r.wordErrors, 2);
    });

    test('a fix that would rewrite everyday words starts unticked', () {
      final r = scoreVoiceSetup([
        (
          'We have very few vans available this weekend, so book one early.',
          'We have very few fans available this weekend, so book one early.',
        ),
      ]);
      expect(r.fixes.single.heard, 'fans');
      expect(r.fixes.single.expected, 'vans');
      // "fans" is not in the everyday list, so it is offered ticked; "fan" alone would not be.
      final r2 = scoreVoiceSetup([
        (
          'Turn this voice note into a clear prompt.',
          'Turn this voice note into a clear prompt.'
        ),
        (
          'Ask Claude to summarize this email.',
          'Ask cloud to summarize this email.'
        ),
      ]);
      expect(r2.fixes.single, const VoiceFix('cloud', 'Claude', safe: false));
      expect(r2.fixes.single.safe, isFalse);
      expect(r2.terms, ['Claude']);
    });

    test('numbers in words and digits count as the same', () {
      final r = scoreVoiceSetup([
        (
          'Please schedule the review meeting for Thursday at three thirty.',
          'Please schedule the review meeting for Thursday at 3 30.',
        ),
        (
          'Our sales grew twelve percent in the second quarter.',
          'Our sales grew 12% in the second quarter.',
        ),
      ]);
      expect(r.accuracy, 1.0);
      expect(r.fixes, isEmpty);
    });

    test('a weak read past the minimum suggests the bigger model', () {
      final pairs = [
        for (final s in voiceSetupSentences.take(5))
          (s, s.split(' ').take(s.split(' ').length ~/ 2).join(' ')),
      ];
      final r = scoreVoiceSetup(pairs);
      expect(r.accuracy, lessThan(0.9));
      expect(r.suggestBiggerModel, isTrue);
      // Too few sentences: no suggestion yet.
      expect(
          scoreVoiceSetup(pairs.take(2).toList()).suggestBiggerModel, isFalse);
    });

    test('the sentences take about two to three minutes to read', () {
      final words =
          voiceSetupSentences.fold<int>(0, (n, s) => n + s.split(' ').length);
      // ~130 words a minute read aloud plus a pause per sentence.
      final minutes = words / 130 + voiceSetupSentences.length * 3 / 60;
      expect(minutes, inInclusiveRange(2.0, 3.5));
    });
  });

  group('model catalog', () {
    ModelSpec spec(String id) => ModelSpec(
          id: id,
          lang: 'en',
          url: 'https://example.invalid/$id.tar.bz2',
          sha256: '0' * 64,
          sizeMb: 1,
          license: 'MIT',
          files: [
            '$id-encoder.int8.onnx',
            '$id-decoder.int8.onnx',
            '$id-tokens.txt'
          ],
        );
    final cat = ModelCatalog([spec('base'), spec('small')]);

    test('uses the chosen model only when it is installed', () {
      expect(cat.pick('small', (s) => true).id, 'small');
      expect(cat.pick('small', (s) => s.id == 'base').id, 'base');
      expect(cat.pick('', (s) => true).id, 'base');
      expect(cat.pick('gone', (s) => true).id, 'base');
    });

    test('finds the Whisper files by role', () {
      expect(cat.standard.sttFiles, {
        'encoder': 'base-encoder.int8.onnx',
        'decoder': 'base-decoder.int8.onnx',
        'tokens': 'base-tokens.txt',
      });
    });
  });

  test('encodeWav round-trips through parseWav', () {
    final pcm = Uint8List.fromList(List.generate(3200, (i) => i % 251));
    final back = parseWav(encodeWav(pcm));
    expect(back.sampleRate, 16000);
    expect(back.bytes, pcm);
  });
}
