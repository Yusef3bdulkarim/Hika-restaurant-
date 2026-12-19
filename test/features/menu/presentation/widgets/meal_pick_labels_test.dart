import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/presentation/widgets/meal_pick_labels.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));

  group('sizeName', () {
    for (final (size, name) in [
      (SizeKey.small, 'صغير'),
      (SizeKey.medium, 'متوسط'),
      (SizeKey.large, 'كبير'),
    ]) {
      test('should return $name when the size is ${size.name}', () {
        // Arrange + Act + Assert
        expect(sizeName(l10n, size), name);
      });
    }
  });
}
