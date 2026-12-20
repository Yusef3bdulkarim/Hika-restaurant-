/// A match in a text: from [start] up to, not including, [end].
typedef MatchRange = ({int start, int end});

/// A search-ready form of a text. [toOriginal] has one index per char of
/// [text], the char it came from in the original, plus one last entry: the
/// end of the original's last kept char, its marks included.
typedef NormalizedText = ({String text, List<int> toOriginal});

/// Where a name matches every query word: [ranges] in the original name,
/// sorted and merged, and [startsWord] when a query word starts a name word
/// (S3: these names come first).
typedef WordMatch = ({List<MatchRange> ranges, bool startsWord});

/// The search form of [input] (V10): trimmed, inner spaces collapsed to one,
/// tashkeel and tatweel dropped, أ إ آ ٱ → ا, ة → ه, ى → ي, Latin lower case.
NormalizedText normalizeSearch(String input) {
  final text = StringBuffer();
  final toOriginal = <int>[];
  int? spaceAt;
  var end = 0;
  for (var i = 0; i < input.length; i++) {
    final unit = input.codeUnitAt(i);
    if (_isSpace(unit)) {
      spaceAt ??= i;
      continue;
    }
    if (_isDropped(unit)) {
      if (spaceAt == null && toOriginal.isNotEmpty) end = i + 1;
      continue;
    }
    if (spaceAt != null && toOriginal.isNotEmpty) {
      text.writeCharCode(_space);
      toOriginal.add(spaceAt);
    }
    spaceAt = null;
    for (final out in _fold(unit)) {
      text.writeCharCode(out);
      toOriginal.add(i);
    }
    end = i + 1;
  }
  toOriginal.add(end);
  return (text: text.toString(), toOriginal: toOriginal);
}

/// Matches [words] in [original], or null when a word is missing (S2: every
/// word, any order). [words] are normalized, not empty and hold no space,
/// as split from [normalizeSearch]. Every place a word appears is a range.
WordMatch? matchWords(String original, List<String> words) {
  final normalized = normalizeSearch(original);
  final text = normalized.text;
  final found = <MatchRange>[];
  var startsWord = false;
  for (final word in words) {
    var at = text.indexOf(word);
    if (at < 0) return null;
    while (at >= 0) {
      found.add((start: at, end: at + word.length));
      if (at == 0 || text.codeUnitAt(at - 1) == _space) startsWord = true;
      at = text.indexOf(word, at + 1);
    }
  }
  final map = normalized.toOriginal;
  return (
    ranges: [
      for (final range in _merge(found))
        (start: map[range.start], end: map[range.end]),
    ],
    startsWord: startsWord,
  );
}

List<MatchRange> _merge(List<MatchRange> ranges) {
  final sorted = [...ranges]..sort((a, b) => a.start.compareTo(b.start));
  final merged = <MatchRange>[];
  for (final range in sorted) {
    if (merged.isNotEmpty && range.start <= merged.last.end) {
      final last = merged.removeLast();
      merged.add((
        start: last.start,
        end: range.end > last.end ? range.end : last.end,
      ));
    } else {
      merged.add(range);
    }
  }
  return merged;
}

const _space = 0x20;

/// Whitespace as [String.trim] sees it.
bool _isSpace(int unit) =>
    unit == _space || String.fromCharCode(unit).trim().isEmpty;

/// Tashkeel (harakat, tanween, shadda, sukun, Quranic marks, dagger alef)
/// and tatweel.
bool _isDropped(int unit) =>
    (unit >= 0x0610 && unit <= 0x061A) ||
    (unit >= 0x064B && unit <= 0x065F) ||
    unit == 0x0670 ||
    unit == 0x0640;

List<int> _fold(int unit) => switch (unit) {
  0x0622 || 0x0623 || 0x0625 || 0x0671 => const [0x0627],
  0x0629 => const [0x0647],
  0x0649 => const [0x064A],
  _ => String.fromCharCode(unit).toLowerCase().codeUnits,
};
