import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_sold_out_block.dart';
import 'package:hika_app/features/menu/presentation/widgets/similar_item_card.dart';

MenuItem _item(String id, String name) => MenuItem(
  id: id,
  categoryId: 'pizza',
  name: name,
  price: 120,
  isBestSeller: false,
  isNew: false,
  soldOut: false,
);

final _similar = [
  _item('veg', 'بيتزا خضار'),
  _item('ranch', 'بيتزا رانش'),
  _item('chicken', 'بيتزا فراخ باربكيو حار جدا مع جبنة زيادة'),
];

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));
  final now = DateTime(2026, 12, 13, 12);

  /// The block in a 320 wide column, like the sheet.
  Future<void> pump(
    WidgetTester tester,
    List<MenuItem> similar, {
    ValueChanged<MenuItem>? onSimilarTap,
    double textScale = 1,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: 320,
            child: ItemSoldOutBlock(
              similar: similar,
              now: now,
              onSimilarTap: onSimilarTap ?? (_) {},
            ),
          ),
        ),
      ),
    ),
  );

  group('ItemSoldOutBlock', () {
    group('sold out line', () {
      testWidgets('should show the back tomorrow line', (tester) async {
        // Act
        await pump(tester, _similar);

        // Assert
        expect(find.text(l10n.itemSoldOutLine), findsOneWidget);
      });

      testWidgets('should read the line as a live region', (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, _similar);

        // Assert
        expect(
          tester.getSemantics(find.text(l10n.itemSoldOutLine)),
          isSemantics(label: l10n.itemSoldOutLine, isLiveRegion: true),
        );
        semantics.dispose();
      });

      testWidgets('should show the line when there are no similar items', (
        tester,
      ) async {
        // Act
        await pump(tester, const []);

        // Assert
        expect(find.text(l10n.itemSoldOutLine), findsOneWidget);
      });
    });

    group('similar items', () {
      testWidgets('should show one card per similar item', (tester) async {
        // Act
        await pump(tester, _similar);

        // Assert
        expect(find.byType(SimilarItemCard), findsNWidgets(3));
        expect(find.text(l10n.itemSimilarTitle), findsOneWidget);
      });

      testWidgets('should read the title as a header', (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, _similar);

        // Assert
        expect(
          tester.getSemantics(find.text(l10n.itemSimilarTitle)),
          isSemantics(label: l10n.itemSimilarTitle, isHeader: true),
        );
        semantics.dispose();
      });

      testWidgets('should keep a third of the row when there is one card', (
        tester,
      ) async {
        // Act
        await pump(tester, [_similar.first]);

        // Assert: 320 less 2 gaps of 10, over 3 slots.
        expect(find.byType(SimilarItemCard), findsOneWidget);
        expect(tester.getSize(find.byType(SimilarItemCard)).width, 100);
      });

      testWidgets('should show no title nor cards when there are none', (
        tester,
      ) async {
        // Act
        await pump(tester, const []);

        // Assert
        expect(find.text(l10n.itemSimilarTitle), findsNothing);
        expect(find.byType(SimilarItemCard), findsNothing);
      });

      testWidgets('should call onSimilarTap with the item of the tapped card', (
        tester,
      ) async {
        // Arrange
        MenuItem? tapped;
        await pump(tester, _similar, onSimilarTap: (item) => tapped = item);

        // Act
        await tester.tap(find.byType(SimilarItemCard).at(1));
        await tester.pumpAndSettle();

        // Assert
        expect(tapped, _similar[1]);
      });
    });

    testWidgets('should not overflow at font 1.3 at 320 wide', (tester) async {
      // Act
      await pump(tester, _similar, textScale: 1.3);

      // Assert
      expect(tester.takeException(), isNull);
    });
  });
}
