import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_network_image.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_menu_bloc.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_page_bloc.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_line_sheet.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';

import '../../../../helpers/mock_cart_page_bloc.dart';

class _MockCartMenuBloc extends MockBloc<CartMenuEvent, CartMenuState>
    implements CartMenuBloc {}

const _name = 'بيتزا ميكس لحوم';
const _note = 'بدون بصل';

MenuItem _item(
  String id,
  String name, {
  List<ItemSize> sizes = const [],
  List<Addon> addons = const [],
  FlavorGroup? flavors,
}) => MenuItem(
  id: id,
  categoryId: 'c',
  name: name,
  price: sizes.isEmpty ? 90 : null,
  imageUrl: id == 'mix' ? 'https://img/mix.webp' : null,
  sizes: sizes,
  addons: addons,
  flavors: flavors,
  isBestSeller: false,
  isNew: false,
  soldOut: false,
);

const _potato = Addon(id: 'potato', name: 'بطاطس بالجبن', price: 25);

/// `m0` to `m11`, 10 each.
final _manyAddons = [
  for (var i = 0; i < 12; i++) Addon(id: 'm$i', name: 'إضافة $i', price: 10),
];

final _menu = Menu(
  categories: [
    MenuCategory(
      id: 'c',
      name: 'قسم',
      items: [
        _item(
          'mix',
          _name,
          sizes: const [
            ItemSize(key: SizeKey.medium, price: 240, soldOut: false),
            ItemSize(key: SizeKey.large, price: 290, soldOut: false),
          ],
          addons: [_potato, ..._manyAddons],
        ),
        _item('chicken', 'صاروخ فراخ', addons: const [_potato]),
        _item('shrimp', 'صاروخ جمبري'),
        _item('fries', 'باكيت بطاطس'),
        _item('cheddar', 'صوص شيدر'),
        _item(
          'sauces',
          'بوكس صوصات',
          flavors: const FlavorGroup(
            count: 3,
            options: [FlavorOption(id: 'ranch', name: 'رانش')],
          ),
        ),
      ],
    ),
  ],
  meals: const [],
);

/// Its own price is never the live one, so a test sees which one is shown.
ItemLine _line({
  String itemId = 'mix',
  String name = _name,
  SizeKey? size = SizeKey.medium,
  List<String> addonIds = const [],
  Map<String, int> flavorCounts = const {},
  String? note,
  int qty = 1,
}) => ItemLine(
  itemId: itemId,
  name: name,
  qty: qty,
  unitPrice: 199,
  size: size,
  addonIds: addonIds,
  flavorCounts: flavorCounts,
  note: note,
);

final _longLine = _line(
  addonIds: [for (final addon in _manyAddons) addon.id],
  note: _note,
);

final _meal = MealLine(
  mealId: 'solo',
  name: 'وجبة الفرد',
  picks: const [
    MealPick(itemId: 'shrimp'),
    MealPick(itemId: 'fries'),
    MealPick(itemId: 'cheddar'),
  ],
  qty: 2,
  unitPrice: 190,
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));
  late BuildContext context;

  /// Opens the sheet of [line] and returns its answer.
  Future<Future<bool>> open(
    WidgetTester tester,
    CartLine line, {
    Menu? menu,
    Stream<CartMenuState> menuChanges = const Stream.empty(),
    LineStatus? status,
    Size size = const Size(400, 800),
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    final menuBloc = _MockCartMenuBloc();
    whenListen(menuBloc, menuChanges, initialState: CartMenuState(menu: menu));
    await tester.pumpWidget(
      BlocProvider<CartPageBloc>.value(
        value: mockCartPageBloc(
          initial: CartPageState(
            pickupBill: CartPreview(
              lines: {line.key: ?status},
              subtotal: 0,
              code: null,
              codeRule: null,
              freeDelivery: null,
              balance: null,
              points: null,
              earn: null,
              deliveryFee: null,
              delivery: null,
              savings: 0,
              total: 0,
            ),
          ),
        ),
        child: MaterialApp(
          theme: HikaTheme.light(),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: BlocProvider<CartMenuBloc>.value(
            value: menuBloc,
            child: Builder(
              builder: (inner) {
                context = inner;
                return const Scaffold();
              },
            ),
          ),
        ),
      ),
    );
    final answer = showCartLineSheet(context, line);
    // Not settled: the photo of the tests never loads.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    return answer;
  }

  /// Every text of the sheet, from the top down.
  List<String?> texts(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(Text),
      ),
    ))
      text.data,
  ];

  final buttons = [l10n.cartEditLine, l10n.cartDetailsClose];

  group('showCartLineSheet', () {
    group('rows', () {
      testWidgets('should show the size, the extra and the note when the line '
          'has them', (tester) async {
        // Arrange + Act
        await open(
          tester,
          _line(addonIds: const ['potato'], note: _note),
          menu: _menu,
        );

        // Assert
        expect(texts(tester), [
          _name,
          l10n.money(265),
          'الحجم متوسط',
          l10n.money(240),
          'بطاطس بالجبن',
          l10n.money(25),
          'ملاحظة',
          _note,
          ...buttons,
        ]);
      });

      testWidgets('should show only the size when nothing else is chosen', (
        tester,
      ) async {
        // Arrange + Act
        await open(tester, _line(), menu: _menu);

        // Assert
        expect(texts(tester), [
          _name,
          l10n.money(240),
          'الحجم متوسط',
          l10n.money(240),
          ...buttons,
        ]);
      });

      testWidgets('should show the parts with no price when the line is a '
          'meal', (tester) async {
        // Arrange + Act
        await open(tester, _meal, menu: _menu);

        // Assert
        expect(texts(tester), [
          _meal.name,
          l10n.money(190),
          'صاروخ جمبري',
          'باكيت بطاطس',
          'صوص شيدر',
          ...buttons,
        ]);
      });

      testWidgets('should show the flavors with their count when there are '
          'some', (tester) async {
        // Arrange + Act
        await open(
          tester,
          _line(
            itemId: 'sauces',
            name: 'بوكس صوصات',
            size: null,
            flavorCounts: const {'ranch': 3},
          ),
          menu: _menu,
        );

        // Assert
        expect(texts(tester), [
          'بوكس صوصات',
          l10n.money(90),
          'رانش 3',
          ...buttons,
        ]);
      });

      testWidgets('should say «بدون إضافات» when nothing is chosen on an item '
          'that takes add-ons', (tester) async {
        // Arrange + Act
        await open(
          tester,
          _line(itemId: 'chicken', name: 'صاروخ فراخ', size: null),
          menu: _menu,
        );

        // Assert
        expect(texts(tester), [
          'صاروخ فراخ',
          l10n.money(90),
          'بدون إضافات',
          ...buttons,
        ]);
      });

      testWidgets('should show the size with no price when the menu is not '
          'loaded', (tester) async {
        // Arrange + Act
        await open(tester, _line(addonIds: const ['potato']));

        // Assert
        expect(texts(tester), [
          _name,
          l10n.money(199),
          'الحجم متوسط',
          ...buttons,
        ]);
      });

      testWidgets('should add the prices when the menu loads under the open '
          'sheet', (tester) async {
        // Arrange
        final changes = StreamController<CartMenuState>();
        addTearDown(changes.close);
        await open(tester, _line(), menuChanges: changes.stream);

        // Act
        changes.add(CartMenuState(menu: _menu));
        await tester.pump();
        await tester.pump();

        // Assert
        expect(find.text(l10n.money(240)), findsNWidgets(2));
        expect(find.text(l10n.money(199)), findsNothing);
      });
    });

    group('header', () {
      testWidgets('should show the 72 photo of the menu', (tester) async {
        // Arrange + Act
        await open(tester, _line(), menu: _menu);

        // Assert
        final photo = find.byType(HikaNetworkImage);
        expect(tester.getSize(photo), const Size.square(72));
        expect(
          tester.widget<HikaNetworkImage>(photo).url,
          'https://img/mix.webp',
        );
      });

      testWidgets('should show the price of one piece when the quantity is 3', (
        tester,
      ) async {
        // Arrange + Act
        await open(tester, _line(qty: 3), menu: _menu);

        // Assert
        expect(texts(tester)[1], l10n.money(240));
      });

      testWidgets('should show the new price of one piece when the price of a '
          'meal changed', (tester) async {
        // Arrange + Act
        await open(
          tester,
          _meal,
          menu: _menu,
          status: const LinePriceChanged(unitPrice: 210, oldUnitPrice: 190),
        );

        // Assert
        expect(texts(tester)[1], l10n.money(210));
      });

      testWidgets('should name the sheet with the product for screen readers', (
        tester,
      ) async {
        // Arrange + Act
        await open(tester, _line(), menu: _menu);

        // Assert
        expect(
          tester.getSemantics(find.text(_name)),
          isSemantics(label: _name, isHeader: true, namesRoute: true),
        );
      });
    });

    testWidgets('should read a row and its price as one for screen readers', (
      tester,
    ) async {
      // Arrange + Act
      await open(tester, _line(), menu: _menu);

      // Assert
      expect(
        find.bySemanticsLabel('الحجم متوسط\n${l10n.money(240)}'),
        findsOneWidget,
      );
    });

    group('close', () {
      for (final (label, edit) in [
        (l10n.cartEditLine, true),
        (l10n.cartDetailsClose, false),
      ]) {
        testWidgets('should close and return $edit when «$label» is tapped', (
          tester,
        ) async {
          // Arrange
          final answer = await open(tester, _line(), menu: _menu);

          // Act
          await tester.tap(find.text(label));
          await tester.pumpAndSettle();

          // Assert
          expect(find.byType(BottomSheet), findsNothing);
          expect(await answer, edit);
        });
      }

      testWidgets('should return false when the space over it is tapped', (
        tester,
      ) async {
        // Arrange
        final answer = await open(tester, _line(), menu: _menu);

        // Act
        await tester.tapAt(const Offset(200, 20));
        await tester.pumpAndSettle();

        // Assert
        expect(await answer, isFalse);
      });
    });

    group('layout', () {
      testWidgets('should scroll to the note with the two buttons in place '
          'when the list is long', (tester) async {
        // Arrange
        await open(tester, _longLine, menu: _menu, size: const Size(360, 640));
        final note = find.text(_note);
        Offset place(String label) => tester.getTopLeft(find.text(label));
        final before = buttons.map(place).toList();
        expect(note.hitTestable(), findsNothing);

        // Act
        await tester.ensureVisible(note);
        await tester.pump();

        // Assert
        expect(note.hitTestable(), findsOneWidget);
        expect(buttons.map(place), before);
      });

      testWidgets('should not overflow at 130% font on a 360 wide screen', (
        tester,
      ) async {
        // Arrange + Act
        await open(
          tester,
          _line(
            name: 'بيتزا ميكس لحوم بالسجق والبسطرمة والموتزاريلا',
            addonIds: const ['potato'],
            note: 'بدون بصل ولا فلفل ومن فضلكم التقطيع إلى ثماني قطع صغيرة',
          ),
          menu: _menu,
          size: const Size(360, 640),
          textScale: 1.3,
        );

        // Assert
        expect(find.text('بطاطس بالجبن'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    });
  });
}
