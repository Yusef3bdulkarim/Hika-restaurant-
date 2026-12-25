import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/features/auth/domain/entities/app_user.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/usecases/accept_line_prices.dart';
import 'package:hika_app/features/cart/domain/usecases/add_to_cart.dart';
import 'package:hika_app/features/cart/domain/usecases/change_line_qty.dart';
import 'package:hika_app/features/cart/domain/usecases/clear_cart.dart';
import 'package:hika_app/features/cart/domain/usecases/empty_cart.dart';
import 'package:hika_app/features/cart/domain/usecases/load_cart.dart';
import 'package:hika_app/features/cart/domain/usecases/replace_line.dart';
import 'package:hika_app/features/cart/domain/usecases/restore_cart.dart';
import 'package:hika_app/features/cart/domain/usecases/return_lines.dart';
import 'package:hika_app/features/cart/domain/usecases/set_promo_code.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:hika_app/features/cart/presentation/cart_account_listener.dart';
import 'package:hika_app/features/cart/presentation/use_promo_code.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mock_cart_bloc.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockLoadCart extends Mock implements LoadCart {}

class _MockAddToCart extends Mock implements AddToCart {}

class _MockChangeLineQty extends Mock implements ChangeLineQty {}

class _MockSetPromoCode extends Mock implements SetPromoCode {}

class _MockReplaceLine extends Mock implements ReplaceLine {}

class _MockAcceptLinePrices extends Mock implements AcceptLinePrices {}

class _MockClearCart extends Mock implements ClearCart {}

class _MockRestoreCart extends Mock implements RestoreCart {}

class _MockEmptyCart extends Mock implements EmptyCart {}

class _MockReturnLines extends Mock implements ReturnLines {}

const _user = AppUser(uid: 'u1', hasProfile: true);
const _signedIn = AuthSignedIn(_user);
const _code = 'HIKA20';
const _closeKey = Key('close');
const _signInKey = Key('sign-in');

/// Stub for `/auth` and `/phone`: closes with `false`, or signs the user in
/// through [onSignIn] and pops `true`.
class _StubGatePage extends StatelessWidget {
  const _StubGatePage({required this.onSignIn});

  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          TextButton(
            key: _closeKey,
            onPressed: () => Navigator.of(context).pop(false),
            child: const SizedBox.square(dimension: 48),
          ),
          TextButton(
            key: _signInKey,
            onPressed: () {
              onSignIn();
              Navigator.of(context).pop(true);
            },
            child: const SizedBox.square(dimension: 48),
          ),
        ],
      ),
    );
  }
}

void main() {
  late StreamController<AuthState> authChanges;

  setUpAll(() {
    registerFallbackValue(const CartPromoCodeSet(_code));
    registerFallbackValue((uid: '', cart: Cart.empty, code: null));
  });

  setUp(() => authChanges = StreamController<AuthState>());

  tearDown(() => authChanges.close());

  /// Pumps an app that starts in [start] with the real [CartAccountListener]
  /// over [cartBloc]. Returns the home page context.
  Future<BuildContext> pumpApp(
    WidgetTester tester,
    AuthState start,
    CartBloc cartBloc,
  ) async {
    final authBloc = _MockAuthBloc();
    whenListen(authBloc, authChanges.stream, initialState: start);
    Widget gatePage(BuildContext _, GoRouterState _) =>
        _StubGatePage(onSignIn: () => authChanges.add(_signedIn));
    late BuildContext homeContext;
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) {
            homeContext = context;
            return const Scaffold();
          },
        ),
        GoRoute(path: AppRoutes.auth, builder: gatePage),
        GoRoute(path: AppRoutes.phone, builder: gatePage),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: authBloc),
          BlocProvider<CartBloc>.value(value: cartBloc),
        ],
        child: CartAccountListener(
          child: MaterialApp.router(routerConfig: router),
        ),
      ),
    );
    return homeContext;
  }

  group('usePromoCode', () {
    testWidgets('should send CartPromoCodeSet when signed in', (tester) async {
      // Arrange
      final cartBloc = mockCartBloc();
      final context = await pumpApp(tester, _signedIn, cartBloc);

      // Act
      await usePromoCode(context, _code);

      // Assert
      verify(() => cartBloc.add(const CartPromoCodeSet(_code))).called(1);
    });

    for (final (name, start) in [
      ('a guest', const AuthGuest()),
      ('a user who needs a phone', const AuthNeedsPhone(_user)),
    ]) {
      testWidgets('should send nothing when $name closes the gate', (
        tester,
      ) async {
        // Arrange
        final cartBloc = mockCartBloc();
        final context = await pumpApp(tester, start, cartBloc);
        unawaited(usePromoCode(context, _code));
        await tester.pumpAndSettle();

        // Act
        await tester.tap(find.byKey(_closeKey));
        await tester.pumpAndSettle();

        // Assert
        verifyNever(() => cartBloc.add(any()));
      });
    }
  });

  group('usePromoCode flow', () {
    /// Uses [_code] from [start], signs in at the gate to an account whose
    /// stored cart is [stored], and returns the final cart state.
    Future<CartState> useThroughGate(
      WidgetTester tester, {
      required AuthState start,
      required Cart stored,
    }) async {
      final loadCart = _MockLoadCart();
      final setPromoCode = _MockSetPromoCode();
      when(() => loadCart(any())).thenAnswer((_) async => ApiSuccess(stored));
      when(() => setPromoCode(any()))
          .thenAnswer((_) async => ApiSuccess(stored.withPromoCode(_code)));
      // Made in the test body, so its events run in the test's fake async.
      final cartBloc = CartBloc(
        loadCart,
        _MockAddToCart(),
        _MockChangeLineQty(),
        setPromoCode,
        _MockReplaceLine(),
        _MockAcceptLinePrices(),
        _MockClearCart(),
        _MockRestoreCart(),
        _MockEmptyCart(),
        _MockReturnLines(),
      );
      addTearDown(cartBloc.close);
      final context = await pumpApp(tester, start, cartBloc);

      unawaited(usePromoCode(context, _code));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_signInKey));
      await tester.pumpAndSettle();
      return cartBloc.state;
    }

    testWidgets('should set the code with no notice when a guest signs into an '
        'account with no code', (tester) async {
      final state = await useThroughGate(
        tester,
        start: const AuthGuest(),
        stored: Cart.empty,
      );

      expect(
        state,
        CartState(
          uid: 'u1',
          cart: Cart(promoCode: _code),
        ),
      );
    });

    testWidgets('should set the code with a replaced notice when a guest signs '
        'into an account with an old code', (tester) async {
      final state = await useThroughGate(
        tester,
        start: const AuthGuest(),
        stored: Cart(promoCode: 'FETEER15'),
      );

      expect(
        state,
        CartState(
          uid: 'u1',
          cart: Cart(promoCode: _code),
          notice: const CartPromoReplacedNotice(1),
        ),
      );
    });

    testWidgets('should set the code when the phone step is done at the gate', (
      tester,
    ) async {
      final state = await useThroughGate(
        tester,
        start: const AuthNeedsPhone(_user),
        stored: Cart.empty,
      );

      expect(
        state,
        CartState(
          uid: 'u1',
          cart: Cart(promoCode: _code),
        ),
      );
    });
  });
}
