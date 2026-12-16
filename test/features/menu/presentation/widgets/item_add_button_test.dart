import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_icon_button.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_add_button.dart';
import 'package:hika_app/features/menu/presentation/widgets/quick_add_button.dart';

import '../../../../helpers/mock_cart_bloc.dart';

const _small = ItemSize(key: SizeKey.small, price: 100, soldOut: false);
const _large = ItemSize(key: SizeKey.large, price: 140, soldOut: false);
const _flavors = FlavorGroup(
  count: 2,
  options: [FlavorOption(id: 'f1', name: 'فراولة')],
);

MenuItem _item({
  int? price,
  List<ItemSize> sizes = const [],
  FlavorGroup? flavors,
}) => MenuItem(
  id: 'i1',
  categoryId: 'cat',
  name: 'فطيرة',
  price: price,
  sizes: sizes,
  flavors: flavors,
  isBestSeller: false,
  isNew: false,
  soldOut: false,
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));
  final now = DateTime(2026, 12, 15, 13);
  final chooseSize = l10n.menuChooseSize('فطيرة');
  final chooseFlavors = l10n.menuChooseFlavors('فطيرة');

  late int opens;

  setUp(() => opens = 0);

  Future<void> pump(WidgetTester tester, MenuItem item) => tester.pumpWidget(
    BlocProvider<CartBloc>.value(
      value: mockCartBloc(),
      child: MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Center(
            child: ItemAddButton(item: item, now: now, onOpen: () => opens++),
          ),
        ),
      ),
    ),
  );

  group('ItemAddButton', () {
    testWidgets('should be the quick add of the item when it has a fixed '
        'price', (tester) async {
      // Arrange
      final item = _item(price: 100);

      // Act
      await pump(tester, item);

      // Assert
      final button = tester.widget<QuickAddButton>(find.byType(QuickAddButton));
      expect((button.item, button.now), (item, now));
    });

    testWidgets('should be the quick add when the item has one size only', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, _item(sizes: const [_small]));

      // Assert
      expect(find.byType(QuickAddButton), findsOneWidget);
    });

    testWidgets('should be a plus named choose size when the item has sizes', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, _item(sizes: const [_small, _large]));

      // Assert
      expect(find.byType(QuickAddButton), findsNothing);
      expect(find.bySemanticsLabel(chooseSize), findsOneWidget);
      expect(
        tester.widget<HikaIconButton>(find.byType(HikaIconButton)).icon,
        HikaIcons.plus,
      );
    });

    testWidgets('should be a plus named choose flavors when the item has '
        'flavors and no sizes', (tester) async {
      // Arrange + Act
      await pump(tester, _item(price: 100, flavors: _flavors));

      // Assert
      expect(find.byType(QuickAddButton), findsNothing);
      expect(find.bySemanticsLabel(chooseFlavors), findsOneWidget);
    });

    testWidgets('should be named choose size when the item has sizes and '
        'flavors', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        _item(sizes: const [_small, _large], flavors: _flavors),
      );

      // Assert
      expect(find.bySemanticsLabel(chooseSize), findsOneWidget);
      expect(find.bySemanticsLabel(chooseFlavors), findsNothing);
    });

    testWidgets('should call onOpen once when the plus of a sized item is '
        'tapped', (tester) async {
      // Arrange
      await pump(tester, _item(sizes: const [_small, _large]));

      // Act
      await tester.tap(find.bySemanticsLabel(chooseSize));

      // Assert
      expect(opens, 1);
    });
  });
}
