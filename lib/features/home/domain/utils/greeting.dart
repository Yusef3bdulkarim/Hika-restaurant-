enum Greeting { morning, evening }

/// Morning from 5:00 to 11:59, else evening (H10).
Greeting greetingAt(DateTime now) =>
    now.hour >= 5 && now.hour < 12 ? Greeting.morning : Greeting.evening;

/// First words that are only half a name («عبد الله», `Abu Bakr`).
const _halfNames = {'عبد', 'أبو', 'abd', 'abdel', 'abdul', 'abu'};

/// The first name in [name], with its second word when the first one is only
/// half a name. [name] is not blank.
String firstName(String name) {
  final words = name.trim().split(RegExp(r'\s+'));
  final isHalf = _halfNames.contains(words.first.toLowerCase());
  return words.take(isHalf ? 2 : 1).join(' ');
}
