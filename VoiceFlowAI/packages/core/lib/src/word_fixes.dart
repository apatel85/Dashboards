/// Word fixes that look at the sentence: the person's saved fixes and terms are applied where the
/// words around them say they belong, and a heard word that sounds like one of the person's terms
/// becomes that term. Common words are never swapped everywhere: a fix for a common word ("cloud"
/// -> "Claude") needs a word from the sentence it was learned in nearby ("ask", "summarize").
///
/// Every change is reported as a [WordChange], so History can show it and the person can stop it.
library;

/// One word the app changed, and who changed it.
class WordChange {
  const WordChange(this.from, this.to, this.source);

  /// What the speech model heard, and what was typed instead.
  final String from, to;

  /// `fix` (a saved fix), `term` (sounds like a dictionary term) or `cloud` (cloud polish).
  final String source;

  /// The key a blocked change is stored under ("psy→ps5").
  String get key => changeKey(from, to);

  Map<String, dynamic> toJson() => {'from': from, 'to': to, 'by': source};
  factory WordChange.fromJson(Map<String, dynamic> j) => WordChange(
      j['from'] as String? ?? '',
      j['to'] as String? ?? '',
      j['by'] as String? ?? 'fix');

  @override
  bool operator ==(Object other) =>
      other is WordChange &&
      other.from == from &&
      other.to == to &&
      other.source == source;
  @override
  int get hashCode => Object.hash(from, to, source);
  @override
  String toString() => '$from → $to ($source)';
}

String changeKey(String from, String to) =>
    '${from.trim().toLowerCase()}→${to.trim().toLowerCase()}';

const _digitWords = [
  'zero',
  'one',
  'two',
  'three',
  'four',
  'five',
  'six',
  'seven',
  'eight',
  'nine'
];

/// A rough "sounds like" key: spelling that sounds the same gives the same key ("get hub" and
/// "GitHub" are both `gtb`, "cloud" and "Claude" both `kld`). Vowels after the first letter are
/// dropped, and v and w count as one sound, which accents often swap.
String soundKey(String s) {
  var w = s.toLowerCase().replaceAllMapped(
      RegExp(r'\d'), (m) => _digitWords[int.parse(m.group(0)!)]);
  w = w.replaceAll(RegExp('[^a-z]'), '');
  if (w.isEmpty) return '';
  w = w
      .replaceFirst(RegExp('^kn'), 'n')
      .replaceFirst(RegExp('^wr'), 'r')
      .replaceFirst(RegExp('^wh'), 'w')
      .replaceAll('ph', 'f')
      .replaceAll('ck', 'k')
      .replaceAll('sch', 'sk')
      .replaceAll('sh', 'x')
      .replaceAll('ch', 'x')
      .replaceAll('th', 't')
      .replaceAll('dh', 'd')
      .replaceAll('gh', 'g')
      .replaceAll('dg', 'j')
      .replaceAll('qu', 'kw')
      .replaceAll('q', 'k')
      .replaceAll('x', 'ks')
      .replaceAll('z', 's')
      .replaceAll(RegExp('c(?=[eiy])'), 's')
      .replaceAll('c', 'k')
      .replaceAll('v', 'w');
  final first = 'aeiouy'.contains(w[0]) ? 'a' : w[0];
  final rest = w.substring(1).replaceAll(RegExp('[aeiouyh]'), '');
  final sb = StringBuffer(first);
  for (final ch in rest.split('')) {
    if (sb.toString().endsWith(ch)) continue;
    sb.write(ch);
  }
  // "ks" from x and a following s collapse too
  return sb.toString().replaceAll('kss', 'ks');
}

/// True when [a] and [b] sound alike: the same key, or one sound apart in keys of four or more.
bool soundsAlike(String a, String b) {
  final ka = soundKey(a), kb = soundKey(b);
  if (ka.length < 2 || kb.length < 2) return false;
  if (ka == kb) return ka.length >= 2;
  if (ka.length < 4 || kb.length < 4 || ka[0] != kb[0]) return false;
  return _edit(ka, kb) <= 1;
}

const _letterNames = {
  'a': 'ay', 'b': 'bee', 'c': 'see', 'd': 'dee', 'e': 'ee', 'f': 'ef',
  'g': 'jee', //
  'h': 'aych', 'i': 'eye', 'j': 'jay', 'k': 'kay', 'l': 'el', 'm': 'em',
  'n': 'en',
  'o': 'oh', 'p': 'pee', 'q': 'cue', 'r': 'ar', 's': 'ess', 't': 'tee',
  'u': 'you',
  'v': 'vee', 'w': 'doubleyou', 'x': 'ex', 'y': 'why', 'z': 'zee',
};

/// A short all-capitals word said letter by letter ("PS5" -> "pee ess five"); null otherwise.
String? _spelled(String w) {
  if (w.length > 5 || !RegExp(r'^[A-Z][A-Z0-9]+$').hasMatch(w)) return null;
  return [
    for (final ch in w.toLowerCase().split(''))
      _letterNames[ch] ??
          (int.tryParse(ch) != null ? _digitWords[int.parse(ch)] : ch)
  ].join(' ');
}

/// Looser than [soundsAlike], for checking a cloud fix: also counts a short code said letter by
/// letter ("AWS"), and a code that keeps the start of the heard word ("PSY" -> "PS5").
bool looselyAlike(String a, String b) {
  if (soundsAlike(a, b)) return true;
  final sa = _spelled(a), sb = _spelled(b);
  if ((sa != null || sb != null) && soundsAlike(sa ?? a, sb ?? b)) return true;
  final la = a.toLowerCase().replaceAll(RegExp('[^a-z0-9]'), '');
  final lb = b.toLowerCase().replaceAll(RegExp('[^a-z0-9]'), '');
  var p = 0;
  while (p < la.length && p < lb.length && la[p] == lb[p]) {
    p++;
  }
  return p >= 2 && (la.length - lb.length).abs() <= 2;
}

/// Reads as a code or name: letters with digits, or a capital inside the word.
bool _termy(String w) =>
    (RegExp(r'\d').hasMatch(w) && RegExp('[A-Za-z]').hasMatch(w)) ||
    (w.length > 1 && RegExp('[A-Z]').hasMatch(w.substring(1)));

final _wordRe = RegExp(r"[A-Za-z0-9][A-Za-z0-9']*");

/// Words near [target] in [sentence] that tell its topic: the "context" a fix is learned with.
/// Common words and the target's own words are left out; at most eight are kept.
List<String> contextCues(String sentence, String target, Set<String> common,
    {int window = 8}) {
  final words = [
    for (final m in _wordRe.allMatches(sentence)) m.group(0)!.toLowerCase()
  ];
  final t = [
    for (final m in _wordRe.allMatches(target)) m.group(0)!.toLowerCase()
  ];
  if (t.isEmpty) return const [];
  final out = <String>{};
  for (var i = 0; i + t.length <= words.length; i++) {
    var hit = true;
    for (var k = 0; k < t.length; k++) {
      if (words[i + k] != t[k]) {
        hit = false;
        break;
      }
    }
    if (!hit) continue;
    final lo = i - window < 0 ? 0 : i - window;
    final hi = i + t.length + window > words.length
        ? words.length
        : i + t.length + window;
    for (var k = lo; k < hi; k++) {
      final w = words[k];
      if (k >= i && k < i + t.length) continue;
      if (w.length < 3 || common.contains(w) || t.contains(w)) continue;
      if (RegExp(r'^\d+$').hasMatch(w)) continue;
      out.add(w);
    }
  }
  return out.take(8).toList();
}

bool _cueHit(String word, String cue) {
  final n = cue.length < 5 ? cue.length : 5;
  return word.length >= n && word.substring(0, n) == cue.substring(0, n);
}

/// Applies the person's word fixes with the sentence in mind.
class WordFixer {
  WordFixer({
    Map<String, String> corrections = const {},
    Map<String, List<String>> cues = const {},
    List<String> terms = const [],
    Iterable<String> blocked = const [],
    Set<String> common = const {},
    this.window = 8,
  })  : _corrections = (corrections.entries.toList()
          ..sort((a, b) => b.key.length.compareTo(a.key.length))),
        _cues = {
          for (final e in cues.entries)
            e.key.toLowerCase(): [for (final c in e.value) c.toLowerCase()]
        },
        _terms = [
          for (final t in {...terms, ...corrections.values})
            if (t.trim().isNotEmpty) t.trim()
        ],
        _blocked = {for (final b in blocked) b.toLowerCase()},
        _common = {...common, ...everydayWords};

  final List<MapEntry<String, String>> _corrections;
  final Map<String, List<String>> _cues;
  final List<String> _terms;
  final Set<String> _blocked;
  final Set<String> _common;
  final int window;

  bool _allCommon(String phrase) => [
        for (final m in _wordRe.allMatches(phrase)) m.group(0)!.toLowerCase()
      ].every(_common.contains);

  /// Whether one of the cues learned for [target] is within [window] words of the words at
  /// [start]..[end] (indexes into [words]).
  bool _inContext(List<String> words, int start, int end, String target) {
    final cues = _cues[target.toLowerCase()];
    if (cues == null || cues.isEmpty) return false;
    final lo = start - window < 0 ? 0 : start - window;
    final hi = end + window > words.length ? words.length : end + window;
    for (var k = lo; k < hi; k++) {
      if (k >= start && k < end) continue;
      if (cues.any((c) => _cueHit(words[k], c))) return true;
    }
    return false;
  }

  /// The fixed text and the changes made.
  (String, List<WordChange>) apply(String text) {
    var s = text;
    final changes = <WordChange>[];

    // 1. Saved fixes. A fix for common words only applies near a word from its own sentence; a
    //    saved fix with no sentence kept (older versions) still applies as before.
    for (final e in _corrections) {
      final heard = e.key, to = e.value;
      if (_blocked.contains(changeKey(heard, to))) continue;
      final re = RegExp('\\b${RegExp.escape(heard)}\\b', caseSensitive: false);
      if (!re.hasMatch(s)) continue;
      final needsContext =
          _allCommon(heard) && (_cues[to.toLowerCase()]?.isNotEmpty ?? false);
      final ms = re.allMatches(s).toList();
      final words = _wordsWithOffsets(s);
      for (final m in ms.reversed) {
        if (needsContext) {
          final (a, b) = _span(words, m.start, m.end);
          if (!_inContext([for (final w in words) w.$1], a, b, to)) continue;
        }
        changes.add(WordChange(m.group(0)!, to, 'fix'));
        s = s.replaceRange(m.start, m.end, to);
      }
    }

    // 2. Heard words that sound like one of the person's terms ("get hub" -> "GitHub"). One or
    //    two words at a time; a common word only changes in the term's own context.
    if (_terms.isNotEmpty) {
      final keyed = <(String, String)>[
        for (final t in _terms)
          if (soundKey(t).length >= 3) (t, soundKey(t))
      ];
      final words = _wordsWithOffsets(s);
      final lower = [for (final w in words) w.$1];
      final edits = <(int, int, String, String)>[];
      var i = 0;
      while (i < words.length) {
        var done = false;
        for (final n in const [2, 1]) {
          if (i + n > words.length) continue;
          final start = words[i].$2, end = words[i + n - 1].$3;
          final heard = s.substring(start, end);
          if (n == 2 && RegExp(r'[^A-Za-z0-9\s]').hasMatch(heard)) continue;
          final hk = soundKey(heard);
          if (hk.length < 3) continue;
          for (final (t, tk) in keyed) {
            if (heard.toLowerCase() == t.toLowerCase()) break;
            if (lower.sublist(i, i + n).join(' ') == t.toLowerCase()) break;
            final exact = hk == tk;
            final close = exact ||
                (hk.length >= 4 &&
                    tk.length >= 4 &&
                    hk[0] == tk[0] &&
                    _edit(hk, tk) <= 1);
            if (!close) continue;
            if (_blocked.contains(changeKey(heard, t))) continue;
            // One heard word only changes in the term's own context, because a real word can
            // sound like a term ("clawed", "Claude"). A term heard split in two ("get hub")
            // changes anywhere when it sounds exactly the same.
            // Both heard words must carry part of the sound, and neither may be a small
            // joining word, so "the text" or "tax to" never become "text".
            final parts = lower.sublist(i, i + n);
            final split = n == 2 &&
                !parts.any(_joiners.contains) &&
                parts.every((p) => soundKey(p) != tk);
            if (n == 2 && !split) continue;
            // Short sounds ("kld") turn up across everyday pairs ("call Ed"), so those need the
            // term's context too.
            final free = split && exact && tk.length >= 4;
            if (!free && !_inContext(lower, i, i + n, t)) continue;
            // A word that is already one of the person's terms stays.
            if (_terms.any((x) => x.toLowerCase() == heard.toLowerCase())) {
              continue;
            }
            edits.add((start, end, heard, t));
            i += n;
            done = true;
            break;
          }
          if (done) break;
        }
        if (!done) i++;
      }
      for (final e in edits.reversed) {
        changes.add(WordChange(e.$3, e.$4, 'term'));
        s = s.replaceRange(e.$1, e.$2, e.$4);
      }
    }
    return (s, changes.reversed.toList());
  }

  static List<(String, int, int)> _wordsWithOffsets(String s) => [
        for (final m in _wordRe.allMatches(s))
          (m.group(0)!.toLowerCase(), m.start, m.end)
      ];

  static (int, int) _span(List<(String, int, int)> words, int start, int end) {
    var a = words.length, b = 0;
    for (var k = 0; k < words.length; k++) {
      if (words[k].$3 > start && words[k].$2 < end) {
        if (k < a) a = k;
        b = k + 1;
      }
    }
    return (a, b < a ? a : b);
  }
}

/// Short swaps between [before] and [after]: one or two words replaced by one or two others,
/// found by lining up their words.
List<(String, String)> soundAlikeChangesAll(String before, String after) {
  final a = [for (final m in _wordRe.allMatches(before)) m.group(0)!];
  final b = [for (final m in _wordRe.allMatches(after)) m.group(0)!];
  final ops = _alignWords(a, b);
  final out = <(String, String)>[];
  var i = 0;
  while (i < ops.length) {
    if (ops[i].$1) {
      i++;
      continue;
    }
    final from = <String>[], to = <String>[];
    while (i < ops.length && !ops[i].$1) {
      if (ops[i].$2 != null) from.add(ops[i].$2!);
      if (ops[i].$3 != null) to.add(ops[i].$3!);
      i++;
    }
    if (from.isEmpty || to.isEmpty || from.length > 2 || to.length > 2) {
      continue;
    }
    final f = from.join(' '), t = to.join(' ');
    if (f.toLowerCase() == t.toLowerCase()) continue;
    out.add((f, t));
  }
  return out;
}

/// Words a cloud reply changed into a sound-alike word ("PSY" -> "PS5"). Rewording that does not
/// sound alike is not reported.
List<WordChange> soundAlikeChanges(String before, String after) => [
      for (final (f, t) in soundAlikeChangesAll(before, after))
        if (soundsAlike(f, t) || (_termy(t) && looselyAlike(f, t)))
          WordChange(f, t, 'cloud')
    ];

/// (same word?, word in a, word in b), case ignored.
List<(bool, String?, String?)> _alignWords(List<String> a, List<String> b) {
  final n = a.length, m = b.length;
  final d = List.generate(n + 1, (i) => List<int>.filled(m + 1, 0));
  for (var i = 0; i <= n; i++) {
    d[i][0] = i;
  }
  for (var j = 0; j <= m; j++) {
    d[0][j] = j;
  }
  bool eq(int i, int j) => a[i].toLowerCase() == b[j].toLowerCase();
  for (var i = 1; i <= n; i++) {
    for (var j = 1; j <= m; j++) {
      var best = d[i - 1][j - 1] + (eq(i - 1, j - 1) ? 0 : 1);
      if (d[i - 1][j] + 1 < best) best = d[i - 1][j] + 1;
      if (d[i][j - 1] + 1 < best) best = d[i][j - 1] + 1;
      d[i][j] = best;
    }
  }
  final out = <(bool, String?, String?)>[];
  var i = n, j = m;
  while (i > 0 || j > 0) {
    if (i > 0 &&
        j > 0 &&
        d[i][j] == d[i - 1][j - 1] + (eq(i - 1, j - 1) ? 0 : 1)) {
      out.add((eq(i - 1, j - 1), a[i - 1], b[j - 1]));
      i--;
      j--;
    } else if (i > 0 && d[i][j] == d[i - 1][j] + 1) {
      out.add((false, a[i - 1], null));
      i--;
    } else {
      out.add((false, null, b[j - 1]));
      j--;
    }
  }
  return out.reversed.toList();
}

int _edit(String a, String b) {
  if (a == b) return 0;
  var prev = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final cur = <int>[i];
    for (var j = 1; j <= b.length; j++) {
      final c = a[i - 1] == b[j - 1] ? 0 : 1;
      cur.add([prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + c]
          .reduce((x, y) => x < y ? x : y));
    }
    prev = cur;
  }
  return prev.last;
}

const _joiners = {
  'a', 'an', 'the', 'to', 'of', 'and', 'or', 'in', 'on', 'at', 'for', 'is',
  'it', //
  'as', 'by', 'be', 'so', 'if', 'my', 'me', 'we', 'i', 'you', 'up', 'do', 'no',
};

/// Everyday words a fix must never rewrite without context. Shared with the voice setup and the
/// Fix page.
final everydayWords = ('a an the and or but so to of in on at for by with from up out as is are was were be been '
        'it this that these those i you we they he she me my our your their do did does have has '
        'had will would can could should not no yes all any some one two three four five more '
        'most very few just than then there here what when where which who how why if about after '
        'before over under into tax text want went won cloud loud said sad bat bad bet bed van '
        'fan ban man men fix six sales sails week weak weather whether wet vet west vest wine '
        'vine rule rural road load rain lane right light write rice lice zoo sue see sea sheet '
        'seat tree free think sink tink theme team third tired thank tank other udder top tap '
        'shop ship sheep check chick logs locks bug big bag pay page '
        'go got make made take took like look need new now off only our out own please put see '
        'send set show so some such sure tell time today use way well work')
    .trim()
    .split(' ')
    .toSet();
