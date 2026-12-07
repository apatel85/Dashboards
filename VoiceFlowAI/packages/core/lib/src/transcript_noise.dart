/// Transcripts that are not something the person meant to type: a cut-off sound tag from the
/// speech engine ("[ZO", "(coughs)") or filler alone ("Okay so...", "um"). The dictation then
/// types nothing, as for silence. A short real answer ("Okay.", "Yes") is kept.
class TranscriptNoise {
  static const _fillers = {
    'um', 'umm', 'uh', 'uhh', 'er', 'erm', 'hmm', 'hm', 'mm', 'ah', 'oh', //
    'so', 'like', 'well', 'okay', 'ok', 'alright', 'right', 'yeah', 'anyway',
  };

  /// Filler that never stands as an answer on its own (unlike "okay" or "right").
  static const _pure = {
    'um', 'umm', 'uh', 'uhh', 'er', 'erm', 'hmm', 'hm', 'mm', 'ah', //
    'so', 'like', 'well', 'anyway',
  };

  static bool isNoise(String raw) {
    final t = raw.trim();
    if (t.isEmpty) return true;
    final words = t
        .toLowerCase()
        .replaceAll(RegExp(r"[^a-z0-9'\s]"), ' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return true;
    // A sound tag the engine opened or wrote in brackets, with almost nothing else.
    if (RegExp(r'^[\[\(]').hasMatch(t) && words.length <= 2) return true;
    if (words.every(_fillers.contains)) {
      final trailing = RegExp(r'(?:\.{2,}|…)\s*$').hasMatch(t);
      return trailing || words.any(_pure.contains);
    }
    return false;
  }
}
