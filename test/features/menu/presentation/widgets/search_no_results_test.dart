import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_text_styles.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/core/widgets/hika_illustration.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/presentation/widgets/best_seller_card.dart';
import 'package:hika_app/features/menu/presentation/widgets/quick_add_button.dart';
import 'package:hika_app/features/menu/presentation/widgets/search_no_results.dart';

import '../../../../helpers/mock_cart_bloc.dart';

MenuItem _item(String id, String name) => MenuItem(
  id: id,
  categoryId: 'cat',
  name: name,
  price: 100,
  isBestSeller: true,
  isNew: false,
  soldOut: false,
);

const _sized = MenuItem(
  id: 'b2',
  categoryId: 'cat',
  name: 'بيتزا مشكل',
  sizes: [
    ItemSize(key: SizeKey.small, price: 100, soldOut: false),
    ItemSize(key: SizeKey.large, price: 140, soldOut: false),
  ],
  isBestSeller: true,
  isNew: false,
  soldOut: false,
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));
  const colors = HikaColors.light;
  const styles = HikaTextStyles.standard;
  final now = DateTime(2026, 12, 15, 13);

  const title = 'لم نجد برجر في القائمة';
  const message = 'جرب كلمة أخرى أو اختر من الأكثر طلبا';
  const showMenu = 'عرض القائمة كاملة';

  final simple = _item('b1', 'فطيرة سكر');
  final bestSellers = [simple, _sized];

  late List<MenuItem> cardTaps;
  late int menuTaps;

  setUp(() {
    cardTaps = [];
    menuTaps = 0;
  });

  Future<void> pump(
    WidgetTester tester, {
    String query = 'برجر',
    List<MenuItem> bestSellers = const [],
  }) => tester.pumpWidget(
    BlocProvider<CartBloc>.value(
      value: mockCartBloc(),
      child: MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SearchNoResults(
            query: query,
            bestSellers: bestSellers,
            now: now,
            onBestSellerTap: cardTaps.add,
            onShowMenu: () => menuTaps++,
          ),
        ),
      ),
    ),
  );

  void useScreen(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Finder card(String id) => find.byKey(ValueKey(id));
  Finder button() => find.byType(HikaButton);

  group('SearchNoResults', () {
    group('texts', () {
      testWidgets('should say what was not found as a centered h2 heading', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester);

        // Assert
        final text = tester.widget<Text>(find.text(title));
        expect(text.textAlign, TextAlign.center);
        expect(text.style, styles.h2.copyWith(color: colors.textPrimary));
        expect(
          tester.getSemantics(find.text(title)).flagsCollection.isHeader,
          isTrue,
        );
      });

      testWidgets('should show the hint centered in textSecondary', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester);

        // Assert
        final text = tester.widget<Text>(find.text(message));
        expect(text.textAlign, TextAlign.center);
        expect(text.style, styles.body.copyWith(color: colors.textSecondary));
      });

      testWidgets('should stack the 96 illustration, the title and the hint '
          'at the design gaps', (tester) async {
        // Arrange + Act
        await pump(tester);

        // Assert
        final art = tester.widget<HikaIllustration>(
          find.byType(HikaIllustration),
        );
        final artRect = tester.getRect(find.byType(HikaIllustration));
        final titleRect = tester.getRect(find.text(title));
        expect(art.illustration, HikaIllustrations.noSearchResults);
        expect((artRect.top, artRect.height), (32, 96));
        expect(titleRect.top - artRect.bottom, 16);
        expect(tester.getRect(find.text(message)).top - titleRect.bottom, 6);
      });

      testWidgets('should wrap a long query with no overflow when the screen '
          'is narrow', (tester) async {
        // Arrange
        useScreen(tester, const Size(320, 640));
        final query = 'برجر لحم ' * 8;

        // Act
        await pump(tester, query: query, bestSellers: bestSellers);

        // Assert
        final rect = tester.getRect(
          find.text(l10n.searchNoResultsTitle(query)),
        );
        expect(tester.takeException(), isNull);
        expect(rect.left, greaterThanOrEqualTo(24));
        expect(rect.right, lessThanOrEqualTo(320 - 24));
      });
    });

    group('best sellers', () {
      testWidgets('should show a card at this moment for each best seller in '
          'order', (tester) async {
        // Arrange + Act
        await pump(tester, bestSellers: bestSellers);

        // Assert
        final cards = tester.widgetList<BestSellerCard>(
          find.byType(BestSellerCard),
        );
        expect([for (final c in cards) c.item], bestSellers);
        expect([for (final c in cards) c.now], everyElement(now));
      });

      testWidgets('should put the cards 20 under the hint from the start '
          'margin and 12 apart', (tester) async {
        // Arrange + Act
        await pump(tester, bestSellers: bestSellers);

        // Assert
        final first = tester.getRect(card('b1'));
        final width = tester.getSize(find.byType(SearchNoResults)).width;
        // RTL: the first card is on the right.
        expect(first.right, width - 16);
        expect(first.top - tester.getRect(find.text(message)).bottom, 20);
        expect(first.left - tester.getRect(card('b2')).right, 12);
      });

      testWidgets('should scroll the cards sideways when they do not fit', (
        tester,
      ) async {
        // Arrange
        useScreen(tester, const Size(320, 800));
        await pump(
          tester,
          bestSellers: [for (var i = 0; i < 5; i++) _item('s$i', 'صنف $i')],
        );
        expect(tester.getRect(card('s4')).left, lessThan(0));

        // Act
        await tester.drag(card('s0'), const Offset(2000, 0));
        await tester.pumpAndSettle();

        // Assert
        expect(tester.getRect(card('s4')).left, 16);
      });

      testWidgets('should show no card when there are no best sellers', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester);

        // Assert
        expect(find.byType(BestSellerCard), findsNothing);
        expect(
          tester.getRect(button()).top -
              tester.getRect(find.text(message)).bottom,
          24,
        );
      });

      testWidgets('should call onBestSellerTap with the item when a card is '
          'tapped', (tester) async {
        // Arrange
        await pump(tester, bestSellers: bestSellers);

        // Act
        await tester.tap(card('b1'));

        // Assert
        expect(cardTaps, [simple]);
      });

      testWidgets('should call onBestSellerTap once when the plus of a sized '
          'card is tapped', (tester) async {
        // Arrange
        await pump(tester, bestSellers: bestSellers);

        // Act
        await tester.tap(
          find.bySemanticsLabel(l10n.menuChooseSize('بيتزا مشكل')),
        );

        // Assert
        expect(cardTaps, [_sized]);
      });

      testWidgets('should give only the simple card the quick add', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, bestSellers: bestSellers);

        // Assert
        final quickAdd = tester.widget<QuickAddButton>(
          find.byType(QuickAddButton),
        );
        expect((quickAdd.item, quickAdd.now), (simple, now));
      });
    });

    group('full menu button', () {
      testWidgets('should be 52 high between the margins, 24 under the cards', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, bestSellers: bestSellers);

        // Assert
        final rect = tester.getRect(button());
        final width = tester.getSize(find.byType(SearchNoResults)).width;
        // The row is as tall as its tallest card.
        final cardsBottom = [
          for (final id in ['b1', 'b2']) tester.getRect(card(id)).bottom,
        ].reduce((a, b) => a > b ? a : b);
        expect(rect.height, 52);
        expect((rect.left, rect.right), (16, width - 16));
        expect(rect.top - cardsBottom, 24);
      });

      testWidgets('should call onShowMenu once when it is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester, bestSellers: bestSellers);

        // Act
        await tester.tap(find.text(showMenu));

        // Assert
        expect(menuTaps, 1);
        expect(cardTaps, isEmpty);
      });

      testWidgets('should end 16 over the bottom when a short screen is '
          'scrolled to the end', (tester) async {
        // Arrange: what is left over the keyboard.
        useScreen(tester, const Size(360, 260));
        await pump(tester, bestSellers: bestSellers);

        // Act
        await tester.drag(find.text(title), const Offset(0, -2000));
        await tester.pumpAndSettle();

        // Assert
        expect(tester.takeException(), isNull);
        expect(tester.getRect(button()).bottom, 260 - 16);
      });
    });
  });
}
