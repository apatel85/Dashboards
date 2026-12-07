/// Learning from a correction: the person fixes the text of one dictation, and this file works
/// out which word fixes that teaches ("PSY" should be "PS5") and checks each one against the
/// rest of the saved history before it goes live.
///
/// What it is and is not: a fix is a find-and-replace on what the speech model hears, saved on
/// the device. The speech model itself never changes.
library;

import 'history_store.dart';
import 'voice_setup.dart';
import 'word_fixes.dart';

/// One past dictation a fix would also change, shown so the person can judge it.
class FixExample {
  const FixExample(this.before, this.after);

  /// A short piece of what the speech model heard, and the same piece with the fix applied.
  final String before, after;
}

/// A word fix learned from a correction, with what it would do to the other saved dictations.
class LearnedFix {
  const LearnedFix({
    required this.heard,
    required this.expected,
    required this.everyday,
    required this.othersChanged,
    required this.examples,
    this.cues = const [],
  });

  /// Words from the corrected sentence. A fix for common words only applies when one of them is
  /// nearby.
  final List<String> cues;

  /// When the speech model writes [heard], type [expected].
  final String heard, expected;

  /// The heard words are common words, so the fix could change real speech elsewhere.
  final bool everyday;

  /// How many other saved dictations the fix would also change.
  final int othersChanged;

  /// Up to three of those, before and after.
  final List<FixExample> examples;

  /// Starts switched on when it touches no other dictation and, for an everyday word, is tied to
  /// the words of its own sentence; otherwise it waits for the person to approve it.
  bool get startOn => othersChanged == 0 && (!everyday || cues.isNotEmpty);
}

/// Word fixes taught by changing [typed] (what the app typed) to [corrected], kept only where the
/// wrong words really are in [raw] (what the speech model heard), so a fix to the app's own
/// formatting is not mistaken for a hearing mistake. Each fix is replayed on [others] (the rest
/// of the history). Fixes already saved in [existing] are left out.
List<LearnedFix> learnFromFix({
  required String raw,
  required String typed,
  required String corrected,
  Iterable<HistoryEntry> others = const [],
  Map<String, String> existing = const {},
}) {
  if (corrected.trim().isEmpty || corrected.trim() == typed.trim()) return [];
  final base = raw.trim().isEmpty ? typed : raw;
  final found = scoreVoiceSetup([(corrected, typed)]).fixes;
  final out = <LearnedFix>[];
  for (final f in found) {
    final heard = f.heard.toLowerCase();
    if (existing[heard]?.toLowerCase() == f.expected.toLowerCase()) continue;
    final re = fixPattern(heard);
    if (!re.hasMatch(base)) continue;
    final cues = contextCues(corrected, f.expected, everydayWords);
    // Replayed the way the app will apply it: with the sentence's words for an everyday word.
    final fixer =
        WordFixer(corrections: {heard: f.expected}, cues: {f.expected: cues});
    var count = 0;
    final examples = <FixExample>[];
    for (final e in others) {
      final text = e.raw.trim().isEmpty ? e.text : e.raw;
      final m = re.firstMatch(text);
      if (m == null) continue;
      if (fixer.apply(text).$2.isEmpty) continue;
      count++;
      if (examples.length < 3) {
        examples.add(_example(text, m, f.expected));
      }
    }
    out.add(LearnedFix(
      heard: heard,
      expected: f.expected,
      everyday: !f.safe,
      othersChanged: count,
      examples: examples,
      cues: cues,
    ));
  }
  return out;
}

/// The match rule the app uses when it applies a saved fix (whole words, any case).
RegExp fixPattern(String heard) =>
    RegExp('\\b${RegExp.escape(heard)}\\b', caseSensitive: false);

FixExample _example(String text, RegExpMatch m, String expected) {
  const pad = 30;
  final start = (m.start - pad).clamp(0, text.length);
  final end = (m.end + pad).clamp(0, text.length);
  final lead = start > 0 ? '…' : '', tail = end < text.length ? '…' : '';
  final before = text.substring(start, end);
  final after =
      text.substring(start, m.start) + expected + text.substring(m.end, end);
  return FixExample('$lead$before$tail', '$lead$after$tail');
}
