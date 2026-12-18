import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/features/cart/domain/utils/line_details.dart';
import 'package:hika_app/features/cart/presentation/line_choices_text.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';

LineDetails _details({
  SizeKey? size,
  List<({String name, int count})> flavors = const [],
  List<String> addons = const [],
  List<({String name, SizeKey? size})> picks = const [],
}) => (
  imageUrl: null,
  size: size,
  flavors: flavors,
  addons: addons,
  picks: picks,
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));

  group('lineChoicesText', () {
    test('should join the size and the add-ons when the item has both', () {
      // Arrange
      final details = _details(size: SizeKey.medium, addons: ['بطاطس بالجبن']);

      // Act
      final text = lineChoicesText(l10n, details);

      // Assert
      expect(text, 'متوسط وبطاطس بالجبن');
    });

    test('should write the count of each flavor when the item has flavors', () {
      // Arrange
      final details = _details(
        flavors: [(name: 'رانش', count: 2), (name: 'باربكيو', count: 1)],
      );

      // Act
      final text = lineChoicesText(l10n, details);

      // Assert
      expect(text, 'رانش 2 وباربكيو 1');
    });

    test('should put the size then the flavors then the add-ons when the item '
        'has them all', () {
      // Arrange
      final details = _details(
        size: SizeKey.large,
        flavors: [(name: 'رانش', count: 2)],
        addons: ['جبنة', 'زيتون'],
      );

      // Act
      final text = lineChoicesText(l10n, details);

      // Assert
      expect(text, 'كبير ورانش 2 وجبنة وزيتون');
    });

    test('should join the picks with their sizes when the line is a meal', () {
      // Arrange
      final details = _details(
        picks: [
          (name: 'بيتزا سجق', size: SizeKey.medium),
          (name: 'باكيت بطاطس', size: null),
          (name: 'صوص شيدر', size: null),
        ],
      );

      // Act
      final text = lineChoicesText(l10n, details);

      // Assert
      expect(text, 'بيتزا سجق متوسط وباكيت بطاطس وصوص شيدر');
    });

    test('should be null when there are no choices', () {
      // Act
      final text = lineChoicesText(l10n, _details());

      // Assert
      expect(text, isNull);
    });
  });
}
