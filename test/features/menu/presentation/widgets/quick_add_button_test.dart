import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/qty_stepper.dart';
import 'package:hika_app/features/auth/domain/entities/app_user.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:hika_app/features/cart/presentation/fly_to_cart.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/presentation/widgets/quick_add_button.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/mock_cart_bloc.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

const _item = MenuItem(
  id: 'i1',
  categoryId: 'cat',
  name: 'فطيرة',
  price: 100,
  isBestSeller: false,
  isNew: false,
  soldOut: false,
);
final _now = DateTime(2026, 12, 12, 13);
final _line = ItemLine(itemId: 'i1', name: 'فطيرة', qty: 1, unitPrice: 100);
const _closeGateKey = Key('close-gate');
const _passGateKey = Key('pass-gate');

/// Stub for `/auth`: pops `false`, like a guest who closes the gate, or
/// `true`, like one who signed in.
class _StubAuthPage extends StatelessWidget {
  const _StubAuthPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          for (final (key, result) in [
            (_closeGateKey, false),
            (_passGateKey, true),
          ])
            TextButton(
              key: key,
              onPressed: () => Navigator.of(context).pop(result),
              child: const SizedBox.square(dimension: 48),
            ),
        ],
      ),
    );
  }
}

/// A cart state holding [lines].
CartState _cartWith(List<CartLine> lines) => CartState(
  uid: 'u1',
  cart: Cart(lines: lines),
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));

  setUpAll(() => registerFallbackValue(CartLineAdded(_line)));

  /// Pumps [QuickAddButton] for [_item] in a routed app with [authState] and
  /// [cartBloc], and a cart tab holding [cartTabKey] at the bottom.
  Future<void> pump(
    WidgetTester tester, {
    required CartBloc cartBloc,
    AuthState authState = const AuthSignedIn(
      AppUser(uid: 'u1', hasProfile: true),
    ),
    Widget Function(VoidCallback onAdd)? addBuilder,
    bool flies = true,
  }) async {
    final authBloc = _MockAuthBloc();
    whenListen(
      authBloc,
      const Stream<AuthState>.empty(),
      initialState: authState,
    );
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: Center(
              child: QuickAddButton(
                item: _item,
                now: _now,
                addBuilder: addBuilder,
                flies: flies,
              ),
            ),
            bottomNavigationBar: SizedBox(key: cartTabKey, height: 64),
          ),
        ),
        GoRoute(path: AppRoutes.auth, builder: (_, _) => const _StubAuthPage()),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: authBloc),
          BlocProvider<CartBloc>.value(value: cartBloc),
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

  Finder plus() => find.bySemanticsLabel(l10n.menuAddItem('فطيرة'));

  /// The flier of [_item] (no photo): the oven icon.
  Finder flier() =>
      find.byWidgetPredicate((w) => w is HikaIcon && w.icon == HikaIcons.oven);

  group('QuickAddButton', () {
    testWidgets('should send no event when a guest closes the gate', (
      tester,
    ) async {
      // Arrange
      final cartBloc = mockCartBloc();
      await pump(tester, cartBloc: cartBloc, authState: const AuthGuest());
      await tester.tap(plus());
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.byKey(_closeGateKey));
      await tester.pumpAndSettle();

      // Assert
      verifyNever(() => cartBloc.add(any()));
    });

    testWidgets('should open the gate when a guest taps plus', (tester) async {
      // Arrange
      await pump(
        tester,
        cartBloc: mockCartBloc(),
        authState: const AuthGuest(),
      );

      // Act
      await tester.tap(plus());
      await tester.pumpAndSettle();

      // Assert
      expect(find.byKey(_closeGateKey), findsOneWidget);
    });

    testWidgets('should send CartLineAdded with the quick line when signed '
        'in', (tester) async {
      // Arrange
      final cartBloc = mockCartBloc();
      await pump(tester, cartBloc: cartBloc);

      // Act
      await tester.tap(plus());
      await tester.pump();

      // Assert
      verify(() => cartBloc.add(CartLineAdded(_line))).called(1);
    });

    testWidgets('should fly the item to the cart tab when the add is sent', (
      tester,
    ) async {
      // Arrange
      await pump(tester, cartBloc: mockCartBloc());

      // Act
      await tester.tap(plus());
      await tester.pump();

      // Assert
      expect(flier(), findsOneWidget);
    });

    testWidgets('should not fly when a guest closes the gate', (tester) async {
      // Arrange
      await pump(
        tester,
        cartBloc: mockCartBloc(),
        authState: const AuthGuest(),
      );
      await tester.tap(plus());
      await tester.pumpAndSettle();

      // Act: back on the menu while the gate slides out.
      await tester.tap(find.byKey(_closeGateKey));
      await tester.pump();
      await tester.pump();

      // Assert
      expect(flier(), findsNothing);
    });

    testWidgets('should fly the item when a guest signs in at the gate', (
      tester,
    ) async {
      // Arrange
      await pump(
        tester,
        cartBloc: mockCartBloc(),
        authState: const AuthGuest(),
      );
      await tester.tap(plus());
      await tester.pumpAndSettle();

      // Act: back on the menu while the gate slides out.
      await tester.tap(find.byKey(_passGateKey));
      await tester.pump();
      await tester.pump();

      // Assert
      expect(flier(), findsOneWidget);
    });

    testWidgets('should send the add with no flight when flies is false', (
      tester,
    ) async {
      // Arrange
      final cartBloc = mockCartBloc();
      await pump(tester, cartBloc: cartBloc, flies: false);

      // Act
      await tester.tap(plus());
      await tester.pump();

      // Assert
      verify(() => cartBloc.add(CartLineAdded(_line))).called(1);
      expect(flier(), findsNothing);
    });

    testWidgets('should show the stepper with the count when the line is in '
        'the cart', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        cartBloc: mockCartBloc(initial: _cartWith([_line.withQty(3)])),
      );

      // Assert
      expect(plus(), findsNothing);
      expect(find.byType(QtyStepper), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
    });

    testWidgets('should label the stepper group with the item name', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        cartBloc: mockCartBloc(initial: _cartWith([_line.withQty(3)])),
      );

      // Assert: the count of the stepper is merged after the group label.
      expect(
        find.bySemanticsLabel(RegExp('^${l10n.menuQtyInCart('فطيرة')}\n')),
        findsOneWidget,
      );
    });

    testWidgets('should send the qty plus one when the stepper plus is '
        'tapped', (tester) async {
      // Arrange
      final cartBloc = mockCartBloc(initial: _cartWith([_line.withQty(3)]));
      await pump(tester, cartBloc: cartBloc);

      // Act
      await tester.tap(find.bySemanticsLabel(l10n.qtyIncrease));

      // Assert
      verify(() => cartBloc.add(CartLineQtyChanged(_line.key, 4))).called(1);
    });

    testWidgets('should send the qty minus one when the stepper minus is '
        'tapped', (tester) async {
      // Arrange
      final cartBloc = mockCartBloc(initial: _cartWith([_line.withQty(3)]));
      await pump(tester, cartBloc: cartBloc);

      // Act
      await tester.tap(find.bySemanticsLabel(l10n.qtyDecrease));

      // Assert
      verify(() => cartBloc.add(CartLineQtyChanged(_line.key, 2))).called(1);
    });

    testWidgets('should send qty 0 when the trash is tapped at 1', (
      tester,
    ) async {
      // Arrange
      final cartBloc = mockCartBloc(initial: _cartWith([_line]));
      await pump(tester, cartBloc: cartBloc);

      // Act
      await tester.tap(find.bySemanticsLabel(l10n.qtyRemove));

      // Assert
      verify(() => cartBloc.add(CartLineQtyChanged(_line.key, 0))).called(1);
    });

    testWidgets('should disable the stepper plus when the qty is at the max', (
      tester,
    ) async {
      // Arrange
      final cartBloc = mockCartBloc(
        initial: _cartWith([_line.withQty(maxLineQty)]),
      );
      await pump(tester, cartBloc: cartBloc);

      // Act
      await tester.tap(find.bySemanticsLabel(l10n.qtyIncrease));

      // Assert
      verifyNever(() => cartBloc.add(any()));
    });

    testWidgets('should show plus when only a line with a note of the item is '
        'in the cart', (tester) async {
      // Arrange + Act
      final noted = ItemLine(
        itemId: 'i1',
        name: 'فطيرة',
        qty: 2,
        unitPrice: 100,
        note: 'بدون بصل',
      );
      await pump(tester, cartBloc: mockCartBloc(initial: _cartWith([noted])));

      // Assert
      expect(plus(), findsOneWidget);
      expect(find.byType(QtyStepper), findsNothing);
    });

    testWidgets('should add the quick line from the given button in place of '
        'plus', (tester) async {
      // Arrange
      final cartBloc = mockCartBloc();
      await pump(
        tester,
        cartBloc: cartBloc,
        addBuilder: (onAdd) =>
            TextButton(onPressed: onAdd, child: const Text('إضافة')),
      );
      expect(plus(), findsNothing);

      // Act
      await tester.tap(find.text('إضافة'));
      await tester.pump();

      // Assert
      verify(() => cartBloc.add(CartLineAdded(_line))).called(1);
    });

    testWidgets('should show the stepper, not the given button, when the line '
        'is in the cart', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        cartBloc: mockCartBloc(initial: _cartWith([_line])),
        addBuilder: (_) => const Text('إضافة'),
      );

      // Assert
      expect(find.text('إضافة'), findsNothing);
      expect(find.byType(QtyStepper), findsOneWidget);
    });
  });
}
