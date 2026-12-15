import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_network_image.dart';
import 'package:hika_app/core/widgets/qty_stepper.dart';
import 'package:hika_app/features/auth/domain/entities/app_user.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/offers/domain/entities/offers.dart';
import 'package:hika_app/features/offers/presentation/widgets/item_ticket.dart';
import 'package:hika_app/features/offers/presentation/widgets/offer_end_label.dart';
import 'package:hika_app/features/offers/presentation/widgets/offer_ticket.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/mock_cart_bloc.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

const _name = 'بيتزا تونة';
const _order = 'اطلبه';
const _add = 'إضافة';
const _addLabel = 'إضافة $_name';
const _soldOut = 'نفد اليوم';
const _authPageKey = Key('auth-page');

final _now = DateTime(2026, 11, 1, 13);
const _small = ItemSize(key: SizeKey.small, price: 150, soldOut: false);
const _large = ItemSize(key: SizeKey.large, price: 250, soldOut: false);
const _flavors = FlavorGroup(
  count: 2,
  options: [FlavorOption(id: 'f1', name: 'شوكولاتة')],
);

/// The line «إضافة» adds for the simple item: 100 with 20 % off.
final _line = ItemLine(itemId: 'i1', name: _name, qty: 1, unitPrice: 80);

/// A simple item (one price) unless [sizes] or [flavors] are given.
MenuItem _item({
  String name = _name,
  List<ItemSize> sizes = const [],
  FlavorGroup? flavors,
  bool soldOut = false,
}) => MenuItem(
  id: 'i1',
  categoryId: 'cat',
  name: name,
  price: sizes.isEmpty ? 100 : null,
  sizes: sizes,
  flavors: flavors,
  discount: ItemDiscount(percent: 20, endsAt: DateTime(2026, 11, 5, 23)),
  isBestSeller: false,
  isNew: false,
  soldOut: soldOut,
);

CartState _cartWith(int qty) => CartState(
  uid: 'u1',
  cart: Cart(lines: [_line.withQty(qty)]),
);

void main() {
  const colors = HikaColors.light;

  Future<void> pump(
    WidgetTester tester, {
    MenuItem? item,
    int daysLeft = 4,
    VoidCallback? onOpen,
    CartBloc? cartBloc,
    AuthState authState = const AuthSignedIn(
      AppUser(uid: 'u1', hasProfile: true),
    ),
    double width = 343,
    double textScale = 1,
  }) {
    final authBloc = _MockAuthBloc();
    whenListen(
      authBloc,
      const Stream<AuthState>.empty(),
      initialState: authState,
    );
    // The account gate reads the router.
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                child: ItemTicket(
                  offer: ItemOffer(
                    item: item ?? _item(),
                    lastDay: DateTime.utc(2026, 11, 5),
                    daysLeft: daysLeft,
                  ),
                  now: _now,
                  onOpen: onOpen ?? () {},
                ),
              ),
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.auth,
          builder: (_, _) => const SizedBox(key: _authPageKey),
        ),
      ],
    );
    addTearDown(router.dispose);
    return tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: authBloc),
          BlocProvider<CartBloc>.value(value: cartBloc ?? mockCartBloc()),
        ],
        child: MaterialApp.router(
          theme: HikaTheme.light(),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
  }

  TextStyle styleOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!;

  /// The name on the ticket, not the one in the empty photo.
  Finder nameText() => find.byWidgetPredicate(
    (w) => w is Text && w.data == _name && w.maxLines == 1,
  );

  group('ItemTicket lines', () {
    testWidgets('should show the new price, the struck old price and the end '
        'date', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      expect(nameText(), findsOneWidget);
      expect(styleOf(tester, '80 ج.م').color, colors.positiveDeep);
      expect(styleOf(tester, '100 ج.م').decoration, TextDecoration.lineThrough);
      expect(find.text('حتى 5 نوفمبر'), findsOneWidget);
    });

    testWidgets('should show the lowest size with «يبدأ من» when the item has '
        'sizes', (tester) async {
      // Arrange + Act
      await pump(tester, item: _item(sizes: const [_large, _small]));

      // Assert
      expect(find.text('يبدأ من 120 ج.م'), findsOneWidget);
      expect(find.text('150 ج.م'), findsOneWidget);
    });

    testWidgets('should show the percent on the stub', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      final ticket = tester.widget<OfferTicket>(find.byType(OfferTicket));
      expect((ticket.value, ticket.unit), ('20%', 'خصم'));
    });

    testWidgets('should show the orange end label when few days are left', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, daysLeft: 1);

      // Assert
      expect(styleOf(tester, 'ينتهي غدا').color, colors.warningFg);
    });

    testWidgets('should show a 64 thumb at the start side', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert: RTL, 16 from the right and 14 from the top.
      expect(
        tester.getRect(find.byType(HikaNetworkImage)),
        const Rect.fromLTWH(343 - 16 - 64, 14, 64, 64),
      );
    });

    for (final (what, item) in [
      ('a button', _item(name: 'فطير حلو فور سيزون', sizes: [_small, _large])),
      ('a stepper', _item(name: 'فطير حلو فور سيزون')),
    ]) {
      testWidgets('should keep a long name and $what inside a narrow ticket at '
          '130 % font', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          item: item,
          cartBloc: mockCartBloc(initial: _cartWith(10)),
          width: 288,
          textScale: 1.3,
        );

        // Assert
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('ItemTicket button', () {
    for (final (what, item, label) in [
      ('sizes', _item(sizes: const [_small, _large]), 'اختيار حجم $_name'),
      ('flavors', _item(flavors: _flavors), 'اختيار نكهات $_name'),
    ]) {
      testWidgets('should open the item page from «اطلبه» when the item has '
          '$what', (tester) async {
        // Arrange
        var opened = 0;
        final cartBloc = mockCartBloc();
        await pump(
          tester,
          item: item,
          cartBloc: cartBloc,
          onOpen: () => opened++,
        );
        expect(find.text(_order), findsOneWidget);

        // Act
        await tester.tap(find.bySemanticsLabel(label));

        // Assert
        expect(opened, 1);
        verifyNever(() => cartBloc.add(CartLineAdded(_line)));
      });
    }

    testWidgets('should sit at the stub side', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert: RTL, 14 before the 88 stub.
      expect(tester.getRect(find.bySemanticsLabel(_addLabel)).left, 88 + 14);
    });

    testWidgets('should add the item at the discounted price when «إضافة» is '
        'tapped', (tester) async {
      // Arrange
      var opened = 0;
      final cartBloc = mockCartBloc();
      await pump(tester, cartBloc: cartBloc, onOpen: () => opened++);

      // Act
      await tester.tap(find.text(_add));
      await tester.pump();

      // Assert
      verify(() => cartBloc.add(CartLineAdded(_line))).called(1);
      expect(opened, 0);
    });

    testWidgets('should open the account gate when a guest taps «إضافة»', (
      tester,
    ) async {
      // Arrange
      final cartBloc = mockCartBloc();
      await pump(tester, cartBloc: cartBloc, authState: const AuthGuest());

      // Act
      await tester.tap(find.text(_add));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byKey(_authPageKey), findsOneWidget);
      verifyNever(() => cartBloc.add(CartLineAdded(_line)));
    });

    testWidgets('should turn into the stepper when the item gets in the cart', (
      tester,
    ) async {
      // Arrange
      final changes = StreamController<CartState>();
      addTearDown(changes.close);
      await pump(tester, cartBloc: mockCartBloc(changes: changes.stream));

      // Act
      changes.add(_cartWith(2));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(_add), findsNothing);
      expect(tester.widget<QtyStepper>(find.byType(QtyStepper)).quantity, 2);
    });
  });

  group('ItemTicket sold out', () {
    testWidgets('should say «نفد اليوم» with no button and no end date', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, item: _item(soldOut: true));

      // Assert
      expect(find.text(_soldOut), findsOneWidget);
      expect(find.text(_add), findsNothing);
      expect(find.byType(OfferEndLabel), findsNothing);
    });

    testWidgets('should have no «اطلبه» when every size is sold out', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        item: _item(
          sizes: const [
            ItemSize(key: SizeKey.small, price: 150, soldOut: true),
            ItemSize(key: SizeKey.large, price: 250, soldOut: true),
          ],
        ),
      );

      // Assert
      expect(find.text(_soldOut), findsOneWidget);
      expect(find.text(_order), findsNothing);
    });

    testWidgets('should fade the ticket and gray its price', (tester) async {
      // Arrange + Act
      await pump(tester, item: _item(soldOut: true));

      // Assert
      final fade = tester.widget<Opacity>(
        find.ancestor(
          of: find.byType(OfferTicket),
          matching: find.byType(Opacity),
        ),
      );
      expect(fade.opacity, 0.55);
      expect(styleOf(tester, '80 ج.م').color, colors.textSecondary);
    });

    testWidgets('should not fade an available item', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      expect(
        find.ancestor(
          of: find.byType(OfferTicket),
          matching: find.byType(Opacity),
        ),
        findsNothing,
      );
    });
  });

  group('ItemTicket tap', () {
    for (final soldOut in [false, true]) {
      for (final (where, x) in [('body', 320.0), ('stub', 20.0)]) {
        testWidgets('should open the item page from the $where when sold out '
            'is $soldOut', (tester) async {
          // Arrange
          var opened = 0;
          await pump(
            tester,
            item: _item(soldOut: soldOut),
            onOpen: () => opened++,
          );

          // Act
          await tester.tapAt(Offset(x, 110));

          // Assert
          expect(opened, 1);
        });
      }
    }
  });

  group('ItemTicket semantics', () {
    for (final (what, soldOut, last) in [
      ('the end date', false, 'حتى 5 نوفمبر'),
      ('«نفد اليوم»', true, _soldOut),
    ]) {
      testWidgets('should read the ticket as one button with the discount and '
          '$what when sold out is $soldOut', (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, item: _item(soldOut: soldOut));

        // Assert
        expect(
          tester.getSemantics(
            find.bySemanticsLabel(
              '$_name\n'
              'خصم 20%\n'
              '80 ج.م\n'
              'بدلا من 100 ج.م\n'
              '$last',
            ),
          ),
          isSemantics(isButton: true, hasTapAction: true),
        );
        semantics.dispose();
      });
    }

    testWidgets('should keep «إضافة» as its own button with the item name', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester);

      // Assert
      expect(
        tester.getSemantics(find.bySemanticsLabel(_addLabel)),
        isSemantics(label: _addLabel, isButton: true, hasTapAction: true),
      );
      semantics.dispose();
    });
  });
}
