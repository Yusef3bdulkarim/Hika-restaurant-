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
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/usecases/accept_line_prices.dart';
import 'package:hika_app/features/cart/domain/usecases/add_to_cart.dart'
    as usecase;
import 'package:hika_app/features/cart/domain/usecases/change_line_qty.dart';
import 'package:hika_app/features/cart/domain/usecases/clear_cart.dart';
import 'package:hika_app/features/cart/domain/usecases/empty_cart.dart';
import 'package:hika_app/features/cart/domain/usecases/load_cart.dart';
import 'package:hika_app/features/cart/domain/usecases/replace_line.dart';
import 'package:hika_app/features/cart/domain/usecases/restore_cart.dart';
import 'package:hika_app/features/cart/domain/usecases/return_lines.dart';
import 'package:hika_app/features/cart/domain/usecases/set_promo_code.dart';
import 'package:hika_app/features/cart/presentation/add_to_cart.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:hika_app/features/cart/presentation/cart_account_listener.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mock_cart_bloc.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockLoadCart extends Mock implements LoadCart {}

class _MockAddToCart extends Mock implements usecase.AddToCart {}

class _MockChangeLineQty extends Mock implements ChangeLineQty {}

class _MockSetPromoCode extends Mock implements SetPromoCode {}

class _MockReplaceLine extends Mock implements ReplaceLine {}

class _MockAcceptLinePrices extends Mock implements AcceptLinePrices {}

class _MockClearCart extends Mock implements ClearCart {}

class _MockRestoreCart extends Mock implements RestoreCart {}

class _MockEmptyCart extends Mock implements EmptyCart {}

class _MockReturnLines extends Mock implements ReturnLines {}

typedef _AddParams = ({String uid, Cart cart, CartLine line});

const _user = AppUser(uid: 'u1', hasProfile: true);
const _signedIn = AuthSignedIn(_user);
final _line = ItemLine(itemId: 'item1', name: 'بيتزا', qty: 1, unitPrice: 100);
const _falseKey = Key('pop-false');
const _trueKey = Key('pop-true');
const _noValueKey = Key('pop-no-value');
const _signInKey = Key('sign-in');

/// Stub for `/auth`: pops `false` (a guest who closes it), `true` (a finished
/// sign-in) or no value (the back button).
class _StubAuthPage extends StatelessWidget {
  const _StubAuthPage();

  @override
  Widget build(BuildContext context) {
    final navigator = Navigator.of(context);
    return Scaffold(
      body: Column(
        children: [
          TextButton(
            key: _falseKey,
            onPressed: () => navigator.pop(false),
            child: const SizedBox.square(dimension: 48),
          ),
          TextButton(
            key: _trueKey,
            onPressed: () => navigator.pop(true),
            child: const SizedBox.square(dimension: 48),
          ),
          TextButton(
            key: _noValueKey,
            onPressed: navigator.pop,
            child: const SizedBox.square(dimension: 48),
          ),
        ],
      ),
    );
  }
}

/// Stub for `/auth` and `/phone`: signs the user in through [onSignIn], then
/// pops `true`, like a finished sign-in.
class _SignInStubPage extends StatelessWidget {
  const _SignInStubPage({required this.onSignIn});

  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: TextButton(
        key: _signInKey,
        onPressed: () {
          onSignIn();
          Navigator.of(context).pop(true);
        },
        child: const SizedBox.square(dimension: 48),
      ),
    );
  }
}

/// Pumps a [GoRouter] app with [authState] and [cartBloc]; returns the home
/// page context to call [addToCart] with.
Future<BuildContext> _pump(
  WidgetTester tester,
  AuthState authState,
  CartBloc cartBloc,
) async {
  final authBloc = _MockAuthBloc();
  whenListen(
    authBloc,
    const Stream<AuthState>.empty(),
    initialState: authState,
  );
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
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  return homeContext;
}

void main() {
  setUpAll(() {
    registerFallbackValue(CartLineAdded(_line));
    registerFallbackValue((uid: '', cart: Cart.empty, line: _line));
  });

  group('addToCart', () {
    testWidgets('should send no event and return false when a guest closes '
        'the gate', (tester) async {
      // Arrange
      final cartBloc = mockCartBloc();
      final context = await _pump(tester, const AuthGuest(), cartBloc);
      final results = <bool>[];
      unawaited(addToCart(context, () => _line).then(results.add));
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.byKey(_falseKey));
      await tester.pumpAndSettle();

      // Assert
      expect(results, [false]);
      verifyNever(() => cartBloc.add(any()));
    });

    testWidgets('should send CartLineAdded and return true when signed in', (
      tester,
    ) async {
      // Arrange
      final cartBloc = mockCartBloc();
      final context = await _pump(tester, _signedIn, cartBloc);

      // Act
      final result = await addToCart(context, () => _line);

      // Assert
      expect(result, isTrue);
      verify(() => cartBloc.add(CartLineAdded(_line))).called(1);
    });

    testWidgets('should send one CartLineAdded and return false to the second '
        'call when a guest taps twice before the gate closes', (tester) async {
      // Arrange
      final cartBloc = mockCartBloc();
      final context = await _pump(tester, const AuthGuest(), cartBloc);
      final results = <bool>[];
      unawaited(addToCart(context, () => _line).then(results.add));
      await tester.pumpAndSettle();

      // Act
      unawaited(addToCart(context, () => _line).then(results.add));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_trueKey));
      await tester.pumpAndSettle();

      // Assert
      expect(results, [false, true]);
      verify(() => cartBloc.add(CartLineAdded(_line))).called(1);
    });

    testWidgets('should send no event and return false when the line callback '
        'returns null after the gate', (tester) async {
      // Arrange
      final cartBloc = mockCartBloc();
      final context = await _pump(tester, _signedIn, cartBloc);

      // Act
      final result = await addToCart(context, () => null);

      // Assert
      expect(result, isFalse);
      verifyNever(() => cartBloc.add(any()));
    });

    testWidgets('should not call the line callback when the gate returns '
        'false', (tester) async {
      // Arrange
      final cartBloc = mockCartBloc();
      final context = await _pump(tester, const AuthGuest(), cartBloc);
      var calls = 0;
      unawaited(
        addToCart(context, () {
          calls++;
          return _line;
        }),
      );
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.byKey(_falseKey));
      await tester.pumpAndSettle();

      // Assert
      expect(calls, 0);
    });

    testWidgets('should allow a new add after the first one ends when the '
        'gate closes with no value', (tester) async {
      // Arrange
      final cartBloc = mockCartBloc();
      final context = await _pump(tester, const AuthGuest(), cartBloc);
      final results = <bool>[];
      unawaited(addToCart(context, () => _line).then(results.add));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_noValueKey));
      await tester.pumpAndSettle();

      // Act
      unawaited(addToCart(context, () => _line).then(results.add));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_trueKey));
      await tester.pumpAndSettle();

      // Assert
      expect(results, [false, true]);
      verify(() => cartBloc.add(CartLineAdded(_line))).called(1);
    });
  });

  group('addToCart replacing', () {
    const oldKey = 'old-key';

    testWidgets('should send only CartLineReplaced with the old key and return '
        'true when signed in', (tester) async {
      // Arrange
      final cartBloc = mockCartBloc();
      final context = await _pump(tester, _signedIn, cartBloc);

      // Act
      final result = await addToCart(context, () => _line, replacing: oldKey);

      // Assert
      expect(result, isTrue);
      final sent = verify(() => cartBloc.add(captureAny())).captured;
      expect(sent, [CartLineReplaced(oldKey, _line)]);
    });

    testWidgets('should send no event and return false when the gate is '
        'closed', (tester) async {
      // Arrange
      final cartBloc = mockCartBloc();
      final context = await _pump(tester, const AuthGuest(), cartBloc);
      final results = <bool>[];
      unawaited(
        addToCart(context, () => _line, replacing: oldKey).then(results.add),
      );
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.byKey(_falseKey));
      await tester.pumpAndSettle();

      // Assert
      expect(results, [false]);
      verifyNever(() => cartBloc.add(any()));
    });

    testWidgets('should send no event and return false when the line callback '
        'returns null', (tester) async {
      // Arrange
      final cartBloc = mockCartBloc();
      final context = await _pump(tester, _signedIn, cartBloc);

      // Act
      final result = await addToCart(context, () => null, replacing: oldKey);

      // Assert
      expect(result, isFalse);
      verifyNever(() => cartBloc.add(any()));
    });

    testWidgets('should send one CartLineReplaced and return false to the '
        'second call when the first is still running', (tester) async {
      // Arrange
      final cartBloc = mockCartBloc();
      final context = await _pump(tester, const AuthGuest(), cartBloc);
      final results = <bool>[];
      unawaited(
        addToCart(context, () => _line, replacing: oldKey).then(results.add),
      );
      await tester.pumpAndSettle();

      // Act
      unawaited(
        addToCart(context, () => _line, replacing: oldKey).then(results.add),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_trueKey));
      await tester.pumpAndSettle();

      // Assert
      expect(results, [false, true]);
      final sent = verify(() => cartBloc.add(captureAny())).captured;
      expect(sent, [CartLineReplaced(oldKey, _line)]);
    });
  });

  group('addToCart flow', () {
    late StreamController<AuthState> authChanges;
    late _MockLoadCart loadCart;
    late _MockAddToCart addUseCase;

    setUp(() {
      authChanges = StreamController<AuthState>();
      loadCart = _MockLoadCart();
      addUseCase = _MockAddToCart();
      when(() => loadCart(any()))
          .thenAnswer((_) async => const ApiSuccess(Cart.empty));
      when(() => addUseCase(any())).thenAnswer(
        (_) async => ApiSuccess((cart: Cart(lines: [_line]), capped: false)),
      );
    });

    tearDown(() => authChanges.close());

    /// Pumps an app with the real [CartAccountListener] and a real [CartBloc];
    /// `/auth` and `/phone` sign the user in and pop `true`. Returns the home
    /// page context.
    Future<BuildContext> pumpFlow(WidgetTester tester, AuthState start) async {
      // Made in the test body, so its events run in the test's fake async.
      final cartBloc = CartBloc(
        loadCart,
        addUseCase,
        _MockChangeLineQty(),
        _MockSetPromoCode(),
        _MockReplaceLine(),
        _MockAcceptLinePrices(),
        _MockClearCart(),
        _MockRestoreCart(),
        _MockEmptyCart(),
        _MockReturnLines(),
      );
      addTearDown(cartBloc.close);
      final authBloc = _MockAuthBloc();
      whenListen(authBloc, authChanges.stream, initialState: start);
      Widget signInPage(BuildContext _, GoRouterState _) =>
          _SignInStubPage(onSignIn: () => authChanges.add(_signedIn));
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
          GoRoute(path: AppRoutes.auth, builder: signInPage),
          GoRoute(path: AppRoutes.phone, builder: signInPage),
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

    /// Taps add on [context], then finishes the sign-in on the gate page.
    Future<void> addThroughGate(
      WidgetTester tester,
      BuildContext context,
    ) async {
      unawaited(addToCart(context, () => _line));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_signInKey));
      await tester.pumpAndSettle();
    }

    testWidgets('should add the line to the new account cart when a guest '
        'signs in at the gate', (tester) async {
      // Arrange
      final context = await pumpFlow(tester, const AuthGuest());

      // Act
      await addThroughGate(tester, context);

      // Assert
      final params =
          verify(() => addUseCase(captureAny())).captured.single as _AddParams;
      expect(params.uid, 'u1');
      expect(params.line, _line);
    });

    testWidgets('should add the line to the new account cart when the phone '
        'step is done at the gate', (tester) async {
      // Arrange
      final context = await pumpFlow(tester, const AuthNeedsPhone(_user));

      // Act
      await addThroughGate(tester, context);

      // Assert
      final params =
          verify(() => addUseCase(captureAny())).captured.single as _AddParams;
      expect(params.uid, 'u1');
      expect(params.line, _line);
    });
  });
}
