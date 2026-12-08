import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// App-text rule (CLAUDE.md): no tashkeel and no punctuation in Arabic UI text.
// Allowed: the currency `ج.م`, number / time formatting, email addresses and
// `{placeholders}`.
void main() {
  final arb = jsonDecode(
    File('lib/core/l10n/app_ar.arb').readAsStringSync(),
  ) as Map<String, dynamic>;

  // Message values only (`@key` entries are English metadata).
  final values = {
    for (final MapEntry(:key, :value) in arb.entries)
      if (!key.startsWith('@')) key: value as String,
  };

  String checked(String value) => value
      .replaceAll('ج.م', '')
      .replaceAll(RegExp(r'[^\s@]+@[^\s@]+\.[^\s@]+'), '')
      .replaceAll(RegExp(r'\{[^}]*\}'), '')
      .replaceAll(RegExp(r'\d[\d,.:]*\d'), '');

  group('app_ar.arb', () {
    test('should have no tashkeel when reading every value', () {
      final tashkeel = RegExp('[ً-ْٰ]');

      expect(
        values.entries.where((e) => tashkeel.hasMatch(checked(e.value))),
        isEmpty,
      );
    });

    test('should have no punctuation when reading every value', () {
      final punctuation = RegExp(r'[،؛؟!.:«»()\[\]·…;,?\-]');

      expect(
        values.entries.where((e) => punctuation.hasMatch(checked(e.value))),
        isEmpty,
      );
    });
  });
}
