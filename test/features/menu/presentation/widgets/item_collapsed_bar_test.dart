import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_collapsed_bar.dart';

const _item = MenuItem(
  id: 'i1',
  categoryId: 'cat',
  name: 'بيتزا مارجريتا',
  price: 120,
  isBestSeller: false,
  isNew: false,
  soldOut: false,
);

const _trailingKey = Key('trailing');

void main() {
  group('ItemCollapsedBar', () {
    testWidgets('should show trailing at the end after the name', (
      tester,
    ) async {
      // Act
      await tester.pumpWidget(
        MaterialApp(
          theme: HikaTheme.light(),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(
            body: ItemCollapsedBar(
              item: _item,
              trailing: SizedBox.square(key: _trailingKey, dimension: 48),
            ),
          ),
        ),
      );

      // Assert: right to left, so the end is on the left.
      expect(find.byKey(_trailingKey), findsOneWidget);
      expect(
        tester.getTopRight(find.byKey(_trailingKey)).dx,
        lessThanOrEqualTo(tester.getTopLeft(find.text(_item.name)).dx),
      );
    });
  });
}
