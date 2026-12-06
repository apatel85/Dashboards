/// Quick voice setup (optional, about 2 to 3 minutes): the person reads short sentences, the app
/// transcribes each one on the device, and this file scores the result and suggests word fixes.
///
/// What it is and is not: it measures how well the current speech model hears THIS voice and
/// learns spellings for words it gets wrong. It does not retrain the model (that needs a server
/// and is a later, separate, opt-in step).
library;

/// Sentences chosen to cover sounds that accents often change (v/w, th, r/l, z, short vowels),
/// the owner's everyday terms (Shopify, Supabase, Claude, ChatGPT, GitHub) and common request
/// shapes. Written for this app. Numbers are kept to plain words the scorer can normalise.
const voiceSetupSentences = <String>[
  'Please schedule the review meeting for Thursday at three thirty.',
  'We have very few vans available this weekend, so book one early.',
  'I think the third theme works better than the other two.',
  "Open the Shopify dashboard and check yesterday's top products.",
  'Ask Claude to summarize this email in three bullet points.',
  'The Supabase function failed, so check the logs on GitHub.',
  'Our cricket bats ship from New Jersey and Atlanta.',
  'Write a short reply thanking the customer for the quick delivery.',
  'Rural roads are really rough after the rain.',
  'Could you move my dentist appointment to next Tuesday morning?',
  'Compare the price, the quality, and the warranty of both options.',
  'The zebra crossing near the zoo stays closed until June.',
  'Turn this voice note into a clear prompt for ChatGPT.',
  'Our sales grew twelve percent in the second quarter.',
  "Don't add a login screen, just keep the app simple.",
  'Whether the weather is warm or wet, we will walk at seven.',
  'Fix the bug where the pricing page shows the wrong currency.',
  'Thank you for your patience while we process your refund.',
  'Research the best options and give me a comparison table.',
  'Remind me to renew the warehouse insurance before the deadline.',
];

/// Fewest sentences that give a score worth showing.
const voiceSetupMinimum = 5;

/// One word fix the setup proposes: when the model writes [heard], type [expected].
class VoiceFix {
  const VoiceFix(this.heard, this.expected, {required this.safe});
  final String heard, expected;

  /// Safe to switch on by default: the heard words are not everyday words that would be
  /// changed in other sentences ("tax" -> "text" would break real talk about tax).
  final bool safe;

  @override
  bool operator ==(Object other) =>
      other is VoiceFix && other.heard == heard && other.expected == expected;
  @override
  int get hashCode => Object.hash(heard, expected);
  @override
  String toString() => '$heard -> $expected${safe ? '' : ' (check)'}';
}

class VoiceSetupResult {
  const VoiceSetupResult({
    required this.sentences,
    required this.wordErrors,
    required this.referenceWords,
    required this.fixes,
    required this.terms,
  });

  /// Sentences scored.
  final int sentences;
  final int wordErrors, referenceWords;

  /// Word accuracy 0..1 (1 - word error rate), floored at 0.
  double get accuracy => referenceWords == 0
      ? 0
      : (1 - wordErrors / referenceWords).clamp(0.0, 1.0).toDouble();

  /// Suggested heard -> expected fixes (the person picks which to keep).
  final List<VoiceFix> fixes;

  /// Names and terms from the sentences the model misspelled: worth adding to the dictionary.
  final List<String> terms;

  /// Whether a bigger model is worth offering. 90% word accuracy is a judgement line, not a
  /// standard: below it, about one word in ten is wrong in every dictation.
  bool get suggestBiggerModel =>
      sentences >= voiceSetupMinimum && accuracy < 0.9;
}

/// Lower-case words with punctuation dropped and simple numbers in words made digits, so
/// "three thirty" and "3:30", "twelve percent" and "12%" count as the same.
List<String> voiceWords(String s) {
  const nums = {
    'zero': '0',
    'one': '1',
    'two': '2',
    'three': '3',
    'four': '4',
    'five': '5',
    'six': '6',
    'seven': '7',
    'eight': '8',
    'nine': '9',
    'ten': '10',
    'eleven': '11',
    'twelve': '12',
    'thirteen': '13',
    'fourteen': '14',
    'fifteen': '15',
    'sixteen': '16',
    'seventeen': '17',
    'eighteen': '18',
    'nineteen': '19',
    'twenty': '20',
    'thirty': '30',
    'forty': '40',
    'fifty': '50',
  };
  final t = s
      .toLowerCase()
      .replaceAll(RegExp('[‘’]'), "'")
      .replaceAll('%', ' percent')
      .replaceAll(RegExp(r"[^a-z0-9'\s]"), ' ')
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty && w != "'")
      .map((w) => nums[w] ?? w)
      .toList();
  return t;
}

/// Everyday words a fix must never rewrite on its own (a short list on purpose: it only decides
/// which suggestions start ticked; the person still chooses).
final _everyday = ('a an the and or but so to of in on at for by with from up out as is are was were be been '
        'it this that these those i you we they he she me my our your their do did does have has '
        'had will would can could should not no yes all any some one two three four five more '
        'most very few just than then there here what when where which who how why if about after '
        'before over under into tax text want went won cloud loud said sad bat bad bet bed van '
        'fan ban man men fix six sales sails week weak weather whether wet vet west vest wine '
        'vine rule rural road load rain lane right light write rice lice zoo sue see sea sheet '
        'seat tree free think sink tink theme team third tired thank tank other udder top tap '
        'shop ship sheep check chick logs locks bug big bag pay page ')
    .trim()
    .split(' ')
    .toSet();

/// Scores read sentences against what the model wrote and proposes fixes.
VoiceSetupResult scoreVoiceSetup(List<(String reference, String heard)> pairs) {
  var errors = 0, refWords = 0;
  final fixes = <VoiceFix>{};
  final terms = <String>{};
  for (final (ref, heard) in pairs) {
    final r = voiceWords(ref), h = voiceWords(heard);
    refWords += r.length;
    final ops = _align(r, h);
    errors += ops.where((o) => o.$1 != _Op.match).length;
    // Runs of mismatches between matches become candidate fixes.
    var i = 0;
    while (i < ops.length) {
      if (ops[i].$1 == _Op.match) {
        i++;
        continue;
      }
      final rs = <String>[], hs = <String>[];
      while (i < ops.length && ops[i].$1 != _Op.match) {
        if (ops[i].$2 != null) rs.add(ops[i].$2!);
        if (ops[i].$3 != null) hs.add(ops[i].$3!);
        i++;
      }
      if (rs.isEmpty || hs.isEmpty || rs.length > 3 || hs.length > 3) continue;
      // Number formats ("3:30" vs "three thirty") are not word fixes.
      if (rs.any((w) => RegExp(r'^\d+$').hasMatch(w))) continue;
      final heardText = hs.join(' '), expected = _cased(ref, rs);
      if (heardText == expected.toLowerCase()) continue;
      final everydayOnly = hs.every(_everyday.contains);
      fixes.add(
          VoiceFix(heardText, expected, safe: !everydayOnly && hs.length <= 3));
      // A capitalised word in the sentence that was missed is a name or term.
      for (final w in expected.split(' ')) {
        if (w.isNotEmpty &&
            w[0] == w[0].toUpperCase() &&
            w[0] != w[0].toLowerCase()) {
          terms.add(w);
        }
      }
    }
  }
  // Sentence-initial capitals are not names: drop terms that are everyday words.
  terms.removeWhere((t) => _everyday.contains(t.toLowerCase()));
  return VoiceSetupResult(
    sentences: pairs.length,
    wordErrors: errors,
    referenceWords: refWords,
    fixes: fixes.toList(),
    terms: terms.toList(),
  );
}

/// The words [rs] as the sentence spells them ("chatgpt" -> "ChatGPT", "supabase" -> "Supabase").
String _cased(String sentence, List<String> rs) {
  final original = sentence
      .replaceAll(RegExp('[‘’]'), "'")
      .split(RegExp(r"[^A-Za-z0-9']+"))
      .where((w) => w.isNotEmpty)
      .toList();
  String pick(String lower) {
    final hit = original.where((w) => w.toLowerCase() == lower).toList();
    if (hit.isEmpty) return lower;
    // keep a capital only for words that are capitalised away from the sentence start
    final mid =
        hit.where((w) => w != original.first || w == w.toLowerCase()).toList();
    if (mid.isNotEmpty) return mid.first;
    final w = hit.first;
    return w.length > 1 && w.substring(1) != w.substring(1).toLowerCase()
        ? w
        : lower;
  }

  return rs.map(pick).join(' ');
}

enum _Op { match, sub, del, ins }

/// Word alignment (Levenshtein with a backtrace): (op, reference word, heard word).
List<(_Op, String?, String?)> _align(List<String> r, List<String> h) {
  final n = r.length, m = h.length;
  final d = List.generate(n + 1, (i) => List<int>.filled(m + 1, 0));
  for (var i = 0; i <= n; i++) {
    d[i][0] = i;
  }
  for (var j = 0; j <= m; j++) {
    d[0][j] = j;
  }
  for (var i = 1; i <= n; i++) {
    for (var j = 1; j <= m; j++) {
      final c = r[i - 1] == h[j - 1] ? 0 : 1;
      var best = d[i - 1][j - 1] + c;
      if (d[i - 1][j] + 1 < best) best = d[i - 1][j] + 1;
      if (d[i][j - 1] + 1 < best) best = d[i][j - 1] + 1;
      d[i][j] = best;
    }
  }
  final out = <(_Op, String?, String?)>[];
  var i = n, j = m;
  while (i > 0 || j > 0) {
    if (i > 0 &&
        j > 0 &&
        d[i][j] == d[i - 1][j - 1] + (r[i - 1] == h[j - 1] ? 0 : 1)) {
      out.add((r[i - 1] == h[j - 1] ? _Op.match : _Op.sub, r[i - 1], h[j - 1]));
      i--;
      j--;
    } else if (i > 0 && d[i][j] == d[i - 1][j] + 1) {
      out.add((_Op.del, r[i - 1], null));
      i--;
    } else {
      out.add((_Op.ins, null, h[j - 1]));
      j--;
    }
  }
  return out.reversed.toList();
}
