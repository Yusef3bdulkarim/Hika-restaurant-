import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_collapsed_bar.dart';

const _name = 'بيتزا مارجريتا';

const _trailingKey = Key('trailing');

void main() {
  group('ItemCollapsedBar', () {
    testWidgets('should show trailing after the name when trailing is given', (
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
              name: _name,
              imageUrl: null,
              trailing: SizedBox.square(key: _trailingKey, dimension: 48),
            ),
          ),
        ),
      );

      // Assert: right to left, so the end is on the left.
      expect(find.byKey(_trailingKey), findsOneWidget);
      expect(
        tester.getTopRight(find.byKey(_trailingKey)).dx,
        lessThanOrEqualTo(tester.getTopLeft(find.text(_name)).dx),
      );
    });
  });
}
