/// How the search compares what was typed with what is stored — the same
/// rules as the website's (site/src/lib/search-match.ts), so the two find
/// the same things. Matched here, over rows already loaded, rather than by
/// the database's `ilike`: it has to read category names too, answer while
/// someone is still typing, and forgive the ways Hebrew is typed.
library;

/// Final letters count as their ordinary forms: "מוסך" finds "מוסכים".
const _finals = {'ך': 'כ', 'ם': 'מ', 'ן': 'נ', 'ף': 'פ', 'ץ': 'צ'};

/// Left out of both sides: spaces, so "נאי תאי" finds "נאיתאי"; geresh,
/// gershayim and quote marks, typed several ways; hyphens, the maqaf and the
/// rest of the punctuation.
final _ignored = RegExp(r'''[\s'"`´׳״‘’“”\-־–—_.,:;!?()\[\]{}|/\\%*+&]''');

String _foldChar(String c) {
  if (_ignored.hasMatch(c)) return '';
  final low = c.toLowerCase();
  return _finals[low] ?? low;
}

/// [text] as it is compared.
String fold(String? text) {
  final out = StringBuffer();
  for (final rune in (text ?? '').runes) {
    out.write(_foldChar(String.fromCharCode(rune)));
  }
  return out.toString();
}

/// Every business is in Modi'in, and people type it as they would to Google:
/// "אינסטלטור במודיעין", "plumber in modiin". Next to other words it narrows
/// nothing, and would lose the plumber whose name does not say where.
final _city = {'מודיעין', 'במודיעין', 'modiin', 'modin', 'modein'}.map(fold).toSet();
final _cityLink = {'in', 'ב'}.map(fold).toSet();

final _between = RegExp(r'[\s,()]+');

/// The words of a query, folded. Empty for a query with nothing to match.
List<String> queryWords(String query) {
  final all = query.split(_between).map(fold).where((w) => w.isNotEmpty).toList();
  if (!all.any(_city.contains)) return all;
  final rest = all.where((w) => !_city.contains(w) && !_cityLink.contains(w)).toList();
  return rest.isEmpty ? all : rest;
}

/// Whether there is enough typed to suggest from: two letters.
bool longEnough(String query) => fold(query).length >= 2;

/// The forms of a word tried against category names only, so that one finds
/// the other: "מסעדה" and "מסעדות", "plumbers" and "Plumber". Too short a
/// stem would match half the list, so each keeps a few letters.
List<String> _forms(String word) {
  final out = [word];
  void cut(String end, int keep) {
    if (word.endsWith(end) && word.length - end.length >= keep) {
      out.add(word.substring(0, word.length - end.length));
    }
  }

  cut(fold('ים'), 3);
  cut('ות', 3);
  cut('ה', 3);
  cut('es', 4);
  cut('s', 4);
  return out;
}

final _inName = RegExp(r'[\s\-־–—.,:;()|/]+');

/// The words of a name one by one, folded: what a match can begin.
List<String> nameWords(Iterable<String?> names) => [
  for (final n in names)
    for (final w in (n ?? '').split(_inName).map(fold))
      if (w.isNotEmpty) w,
];

/// "ה", "ו", "ב" and the other letters Hebrew writes onto a word's front.
final _prefixes = 'הובלמשכ'.split('').map(fold).toSet();

/// Whether [word] begins [token], with up to two such letters before it:
/// "שבת" begins "בשבת" and "והשבת", not "תושבת".
bool _begins(String token, String word) {
  if (token.startsWith(word)) return true;
  for (var n = 1; n <= 2 && token.length > n && _prefixes.contains(token[n - 1]); n++) {
    if (token.startsWith(word, n)) return true;
  }
  return false;
}

/// What one row is matched on. [names] is what it is called, and [words]
/// those names' own words; [cats] the categories it is filed under; [text]
/// everything else it is found by. Each entry is folded, and kept apart so
/// that a word cannot match across the end of one field and the start of the
/// next.
class SearchFields {
  final List<String> names;
  final List<String> words;
  final List<String> cats;
  final List<String> text;

  const SearchFields({this.names = const [], this.words = const [], this.cats = const [], this.text = const []});

  /// A row called [names], also found by [text] and filed under [cats]
  /// (already folded, see [categoryKey]).
  factory SearchFields.of(List<String?> names, {List<String?> text = const [], List<String> cats = const []}) {
    List<String> folded(List<String?> all) => all.map(fold).where((f) => f.isNotEmpty).toList();
    return SearchFields(names: folded(names), words: nameWords(names), cats: cats, text: folded(text));
  }
}

/// How well a row answers the words, lower being better, or null when it does
/// not: 0 a name starting with them, 1 all of them in the names, 2 all in the
/// names or categories, 3 only with the rest of its text — and half a step
/// worse where one is found only in the middle of a name's word. Every word
/// has to be found somewhere, in any order.
double? score(SearchFields fields, List<String> words) {
  if (words.isEmpty) return null;
  var worst = 1.0;
  var inside = 0.0;
  for (final w in words) {
    if (fields.names.any((n) => n.contains(w))) {
      if (fields.words.isNotEmpty && !fields.words.any((t) => _begins(t, w))) inside = 0.5;
      continue;
    }
    if (fields.cats.isNotEmpty && _forms(w).any((f) => fields.cats.any((c) => c.contains(f)))) {
      if (worst < 2) worst = 2;
      continue;
    }
    if (fields.text.any((t) => t.contains(w))) {
      worst = 3;
      continue;
    }
    return null;
  }
  final whole = words.join();
  return worst == 1 && fields.names.any((n) => n.startsWith(whole)) ? 0 : worst + inside;
}

final _cityEnding = RegExp(r'\s+(במודיעין|in modiin)$', caseSensitive: false);

/// A category name without the city most of them end with ("פיצה במודיעין",
/// "Dentists in Modiin"): matched with it, "מודיעין" would find nearly every
/// business through its category.
String categoryKey(String? name) => fold((name ?? '').trim().replaceAll(_cityEnding, ''));

/// Whether a category's names answer every word: 0 starting with the first,
/// 1 otherwise, null not at all.
int? categoryScore(List<String> names, List<String> words) {
  if (words.isEmpty) return null;
  final all = words.every((w) => _forms(w).any((f) => names.any((n) => n.contains(f))));
  if (!all) return null;
  return names.any((n) => _forms(words.first).any(n.startsWith)) ? 0 : 1;
}

/// [text] cut into the parts that matched the query and the parts that did
/// not, to mark what was typed within a name.
List<({String text, bool hit})> highlight(String text, String query) {
  // Each folded letter, and where it came from.
  final folded = StringBuffer();
  final at = <int>[];
  for (var i = 0; i < text.length; i++) {
    final f = _foldChar(text[i]);
    for (var k = 0; k < f.length; k++) {
      at.add(i);
    }
    folded.write(f);
  }
  final all = folded.toString();
  final marked = List<bool>.filled(text.length, false);
  for (final w in queryWords(query)) {
    final found = all.indexOf(w);
    if (found < 0) continue;
    for (var i = at[found]; i <= at[found + w.length - 1]; i++) {
      marked[i] = true;
    }
  }
  final out = <({String text, bool hit})>[];
  var from = 0;
  for (var i = 1; i <= text.length; i++) {
    if (i == text.length || marked[i] != marked[from]) {
      out.add((text: text.substring(from, i), hit: marked[from]));
      from = i;
    }
  }
  return out;
}
