import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/features/auth/domain/entities/app_user.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/presentation/add_to_cart.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mock_cart_bloc.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

const _signedIn = AuthSignedIn(AppUser(uid: 'u1', hasProfile: true));
final _line = ItemLine(itemId: 'item1', name: 'بيتزا', qty: 1, unitPrice: 100);
const _falseKey = Key('pop-false');

/// Stub for `/auth`: pops `false`, like a guest who closes it.
class _StubAuthPage extends StatelessWidget {
  const _StubAuthPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: TextButton(
        key: _falseKey,
        onPressed: () => Navigator.of(context).pop(false),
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
  setUpAll(() => registerFallbackValue(CartLineAdded(_line)));

  group('addToCart', () {
    testWidgets('should send no event and return false when a guest closes '
        'the gate', (tester) async {
      // Arrange
      final cartBloc = mockCartBloc();
      final context = await _pump(tester, const AuthGuest(), cartBloc);
      final results = <bool>[];
      unawaited(addToCart(context, _line).then(results.add));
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
      final result = await addToCart(context, _line);

      // Assert
      expect(result, isTrue);
      verify(() => cartBloc.add(CartLineAdded(_line))).called(1);
    });
  });
}
