/// Strict readers for Firestore menu docs. Each one throws on a bad value, so
/// the caller can leave the whole doc out.
library;

import '../../domain/entities/menu_item.dart';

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

/// A list of maps, or an empty list when the key is absent.
List<Map<String, dynamic>> readOptionalList(
  Map<String, dynamic> json,
  String key,
) {
  final value = json[key] as List<dynamic>?;
  if (value == null) return const [];
  return [for (final entry in value) Map<String, dynamic>.from(entry as Map)];
}

/// A [SizeKey] by its name (`small` `medium` `large`). An unknown name throws
/// [FormatException], a missing or non-string value throws [TypeError].
SizeKey readSizeKey(Map<String, dynamic> json, String key) {
  final value = json[key] as String;
  for (final sizeKey in SizeKey.values) {
    if (sizeKey.name == value) return sizeKey;
  }
  throw FormatException('Unknown size key', value);
}

/// Throws [FormatException] when a value repeats.
void requireUnique(Iterable<Object> values, String label) {
  final seen = <Object>{};
  for (final value in values) {
    if (!seen.add(value)) throw FormatException('Duplicate $label', value);
  }
}
