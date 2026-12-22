import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/features/auth/domain/entities/app_user.dart';
import 'package:hika_app/features/auth/domain/entities/auth_reason.dart';
import 'package:hika_app/features/auth/presentation/account_gate.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

const _signedIn = AuthSignedIn(AppUser(uid: 'u1', hasProfile: true));
const _needsPhone = AuthNeedsPhone(AppUser(uid: 'u1', hasProfile: false));

const _trueKey = Key('pop-true');
const _falseKey = Key('pop-false');
const _nullKey = Key('pop-null');

/// Stub for `/auth` and `/phone`: shows its location, pops `true` / `false` /
/// no value.
class _StubPage extends StatelessWidget {
  const _StubPage(this.location);

  final String location;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Text(location),
          TextButton(
            key: _trueKey,
            onPressed: () => Navigator.of(context).pop(true),
            child: const SizedBox.square(dimension: 48),
          ),
          TextButton(
            key: _falseKey,
            onPressed: () => Navigator.of(context).pop(false),
            child: const SizedBox.square(dimension: 48),
          ),
          TextButton(
            key: _nullKey,
            onPressed: () => Navigator.of(context).pop(),
            child: const SizedBox.square(dimension: 48),
          ),
        ],
      ),
    );
  }
}

const _homeText = 'home';

final _allStubs = find.byType(_StubPage, skipOffstage: false);

/// Pumps a [GoRouter] app with [state] in a mock [AuthBloc]; returns the home
/// page context to call [requireAccount] with.
Future<BuildContext> _pump(WidgetTester tester, AuthState state) async {
  final authBloc = _MockAuthBloc();
  whenListen(authBloc, const Stream<AuthState>.empty(), initialState: state);
  late BuildContext homeContext;
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, _) {
          homeContext = context;
          return const Scaffold(body: Text(_homeText));
        },
      ),
      GoRoute(
        path: AppRoutes.auth,
        builder: (_, routeState) => _StubPage(routeState.uri.toString()),
      ),
      GoRoute(
        path: AppRoutes.phone,
        builder: (_, routeState) => _StubPage(routeState.uri.toString()),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    BlocProvider<AuthBloc>.value(
      value: authBloc,
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  return homeContext;
}

/// Calls the gate; the result lands in the returned list once it completes.
Future<List<bool>> _call(
  WidgetTester tester,
  BuildContext context, [
  AuthReason reason = AuthReason.general,
]) async {
  final results = <bool>[];
  unawaited(requireAccount(context, reason).then(results.add));
  await tester.pumpAndSettle();
  return results;
}

/// Opens the phone step; the result lands in the returned list once it
/// completes.
Future<List<bool>> _callPhoneStep(
  WidgetTester tester,
  BuildContext context,
) async {
  final results = <bool>[];
  unawaited(openPhoneStep(context).then(results.add));
  await tester.pumpAndSettle();
  return results;
}

Future<void> _tap(WidgetTester tester, Key key) async {
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

void main() {
  group('requireAccount', () {
    group('signed in', () {
      testWidgets('should return true and push nothing when signed in', (
        tester,
      ) async {
        // Arrange
        final context = await _pump(tester, _signedIn);

        // Act
        final results = await _call(tester, context);

        // Assert
        expect(results, [true]);
        expect(_allStubs, findsNothing);
        expect(find.text(_homeText), findsOneWidget);
      });
    });

    group('unknown', () {
      testWidgets('should return false and push nothing when unknown', (
        tester,
      ) async {
        // Arrange
        final context = await _pump(tester, const AuthUnknown());

        // Act
        final results = await _call(tester, context);

        // Assert
        expect(results, [false]);
        expect(_allStubs, findsNothing);
      });
    });

    group('guest', () {
      testWidgets('should push auth with no query when reason is general', (
        tester,
      ) async {
        // Arrange
        final context = await _pump(tester, const AuthGuest());

        // Act
        await _call(tester, context);

        // Assert
        expect(find.text(AppRoutes.auth), findsOneWidget);
      });

      testWidgets('should push auth with the reason when reason is orders', (
        tester,
      ) async {
        // Arrange
        final context = await _pump(tester, const AuthGuest());

        // Act
        await _call(tester, context, AuthReason.orders);

        // Assert
        expect(find.text('${AppRoutes.auth}?reason=orders'), findsOneWidget);
      });

      testWidgets('should wait for the route when auth is open', (
        tester,
      ) async {
        // Arrange
        final context = await _pump(tester, const AuthGuest());

        // Act
        final results = await _call(tester, context);

        // Assert
        expect(results, isEmpty);
      });

      testWidgets('should return true when auth pops true', (tester) async {
        // Arrange
        final context = await _pump(tester, const AuthGuest());
        final results = await _call(tester, context);

        // Act
        await _tap(tester, _trueKey);

        // Assert
        expect(results, [true]);
        expect(find.text(_homeText), findsOneWidget);
      });

      testWidgets('should return false when auth pops false', (tester) async {
        // Arrange
        final context = await _pump(tester, const AuthGuest());
        final results = await _call(tester, context);

        // Act
        await _tap(tester, _falseKey);

        // Assert
        expect(results, [false]);
      });

      testWidgets('should return false when auth pops no value', (
        tester,
      ) async {
        // Arrange
        final context = await _pump(tester, const AuthGuest());
        final results = await _call(tester, context);

        // Act
        await _tap(tester, _nullKey);

        // Assert
        expect(results, [false]);
      });
    });

    group('needs phone', () {
      testWidgets('should push phone when the user needs a phone', (
        tester,
      ) async {
        // Arrange
        final context = await _pump(tester, _needsPhone);

        // Act
        await _call(tester, context, AuthReason.orders);

        // Assert
        expect(find.text(AppRoutes.phone), findsOneWidget);
        expect(_allStubs, findsOneWidget);
      });

      testWidgets('should return true when phone pops true', (tester) async {
        // Arrange
        final context = await _pump(tester, _needsPhone);
        final results = await _call(tester, context);

        // Act
        await _tap(tester, _trueKey);

        // Assert
        expect(results, [true]);
      });

      testWidgets('should return false when phone pops false', (tester) async {
        // Arrange
        final context = await _pump(tester, _needsPhone);
        final results = await _call(tester, context);

        // Act
        await _tap(tester, _falseKey);

        // Assert
        expect(results, [false]);
      });

      testWidgets('should return false when phone pops no value', (
        tester,
      ) async {
        // Arrange
        final context = await _pump(tester, _needsPhone);
        final results = await _call(tester, context);

        // Act
        await _tap(tester, _nullKey);

        // Assert
        expect(results, [false]);
      });
    });

    group('in flight', () {
      testWidgets('should push one route when called twice while open', (
        tester,
      ) async {
        // Arrange
        final context = await _pump(tester, const AuthGuest());
        await _call(tester, context);

        // Act
        await _call(tester, context);

        // Assert
        expect(_allStubs, findsOneWidget);
      });

      testWidgets('should give both calls the same result when called twice', (
        tester,
      ) async {
        // Arrange
        final context = await _pump(tester, const AuthGuest());
        final first = await _call(tester, context);
        final second = await _call(tester, context);

        // Act
        await _tap(tester, _trueKey);

        // Assert
        expect(first, [true]);
        expect(second, [true]);
        expect(find.text(_homeText), findsOneWidget);
      });

      testWidgets('should push again when called after the route closed', (
        tester,
      ) async {
        // Arrange
        final context = await _pump(tester, const AuthGuest());
        await _call(tester, context);
        await _tap(tester, _falseKey);

        // Act
        final results = await _call(tester, context);

        // Assert
        expect(_allStubs, findsOneWidget);
        expect(results, isEmpty);
      });
    });
  });

  group('openPhoneStep', () {
    testWidgets('should push phone when signed in', (tester) async {
      // Arrange
      final context = await _pump(tester, _signedIn);

      // Act
      final results = await _callPhoneStep(tester, context);

      // Assert
      expect(find.text(AppRoutes.phone), findsOneWidget);
      expect(results, isEmpty);
    });

    testWidgets('should return true when phone pops true', (tester) async {
      // Arrange
      final context = await _pump(tester, _signedIn);
      final results = await _callPhoneStep(tester, context);

      // Act
      await _tap(tester, _trueKey);

      // Assert
      expect(results, [true]);
      expect(find.text(_homeText), findsOneWidget);
    });

    testWidgets('should return false when phone pops false', (tester) async {
      // Arrange
      final context = await _pump(tester, _signedIn);
      final results = await _callPhoneStep(tester, context);

      // Act
      await _tap(tester, _falseKey);

      // Assert
      expect(results, [false]);
    });

    testWidgets('should return false when phone pops no value', (tester) async {
      // Arrange
      final context = await _pump(tester, _signedIn);
      final results = await _callPhoneStep(tester, context);

      // Act
      await _tap(tester, _nullKey);

      // Assert
      expect(results, [false]);
    });

    testWidgets('should push one route when called twice while open', (
      tester,
    ) async {
      // Arrange
      final context = await _pump(tester, _signedIn);
      await _callPhoneStep(tester, context);

      // Act
      await _callPhoneStep(tester, context);

      // Assert
      expect(_allStubs, findsOneWidget);
    });

    testWidgets('should share the open route with requireAccount when called '
        'while its auth is open', (tester) async {
      // Arrange
      final context = await _pump(tester, const AuthGuest());
      final first = await _call(tester, context);

      // Act
      final second = await _callPhoneStep(tester, context);
      await _tap(tester, _trueKey);

      // Assert
      expect(_allStubs, findsNothing);
      expect(find.text(_homeText), findsOneWidget);
      expect(first, [true]);
      expect(second, [true]);
    });

    testWidgets('should push again when called after the phone closed', (
      tester,
    ) async {
      // Arrange
      final context = await _pump(tester, _signedIn);
      await _callPhoneStep(tester, context);
      await _tap(tester, _falseKey);

      // Act
      final results = await _callPhoneStep(tester, context);

      // Assert
      expect(find.text(AppRoutes.phone), findsOneWidget);
      expect(results, isEmpty);
    });
  });
}
