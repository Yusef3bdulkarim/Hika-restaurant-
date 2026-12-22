/// Strict readers for Firestore docs. Each one throws on a bad value, so the
/// caller can leave the whole doc out.
library;

/// A whole number. Firestore may give `130.0` for `130`: accepted. A fraction
/// (`130.5`) throws [FormatException], a missing or non-number value throws
/// [TypeError].
int readInt(Map<String, dynamic> json, String key) {
  final value = json[key] as num;
  if (value is int) return value;
  final asDouble = value.toDouble();
  if (!asDouble.isFinite || asDouble != asDouble.truncateToDouble()) {
    throw FormatException('Not a whole number: $key', value);
  }
  return asDouble.toInt();
}

/// A string with some non-space text, else [FormatException].
String readNonEmptyString(Map<String, dynamic> json, String key) {
  final value = json[key] as String;
  if (value.trim().isEmpty) {
    throw FormatException('Empty $key');
  }
  return value;
}

/// [json] as a `Map<String, dynamic>`. The callable plugin gives nested maps
/// as `Map<Object?, Object?>`; anything that is not a map throws [TypeError].
Map<String, dynamic> asJsonMap(Object? json) =>
    Map<String, dynamic>.from(json as Map<Object?, Object?>);

/// The value of a field that can be null but must be there. A missing key
/// throws [FormatException].
Object? readPresent(Map<String, dynamic> json, String key) {
  if (!json.containsKey(key)) throw FormatException('Missing $key');
  return json[key];
}

/// A whole number that can be null but must be there: null when the key holds
/// null, else as [readInt]. A missing key throws [FormatException].
int? readNullableInt(Map<String, dynamic> json, String key) =>
    readPresent(json, key) == null ? null : readInt(json, key);

/// The value of [values] whose name is [json], else [FormatException] naming
/// [what].
T readNamed<T extends Enum>(List<T> values, Object? json, String what) {
  for (final value in values) {
    if (value.name == json) return value;
  }
  throw FormatException('Unknown $what', json);
}
