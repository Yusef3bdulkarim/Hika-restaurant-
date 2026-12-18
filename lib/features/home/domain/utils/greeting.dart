enum Greeting { morning, evening }

/// Morning from 5:00 to 11:59, else evening (H10).
Greeting greetingAt(DateTime now) =>
    now.hour >= 5 && now.hour < 12 ? Greeting.morning : Greeting.evening;

/// First words that are only half a name («عبد الله», `Abu Bakr`).
const _halfNames = {'عبد', 'أبو', 'ابو', 'abd', 'abdel', 'abdul', 'abu'};

/// «ال» written as its own word (`Abd El Rahman`).
const _articles = {'el', 'al'};

/// The first name in [name]. When its first word is only half a name, the next
/// word is kept too, and the one after it when that is an article. [name] is
/// not blank.
String firstName(String name) {
  final words = name.trim().split(RegExp(r'\s+'));
  if (!_halfNames.contains(words.first.toLowerCase())) return words.first;
  final hasArticle =
      words.length > 1 && _articles.contains(words[1].toLowerCase());
  return words.take(hasArticle ? 3 : 2).join(' ');
}
