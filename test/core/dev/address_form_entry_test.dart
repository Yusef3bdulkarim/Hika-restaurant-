import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/dev/address_form_entry.dart';
import 'package:hika_app/core/di/injection.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/features/address/domain/entities/address.dart';
import 'package:hika_app/features/address/domain/usecases/watch_addresses.dart';
import 'package:hika_app/features/auth/domain/entities/app_user.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockWatchAddresses extends Mock implements WatchAddresses {}

const _new = 'New address';
const _editLast = 'Edit last address';
const _signedIn = AuthSignedIn(AppUser(uid: 'u1', hasProfile: true));

Address _address(String id) => Address(
  id: id,
  label: OtherLabel(id),
  areaId: 'market',
  description: 'خلف مدرسة الشهيد',
  location: null,
  createdAt: DateTime.utc(2026, 12),
);

void main() {
  late _MockAuthBloc authBloc;
  late _MockWatchAddresses watchAddresses;
  late StreamController<ApiResult<AddressList>> addresses;
  late GoRouter router;

  /// The `extra` of each form that opened.
  late List<Object?> opened;

  setUp(() {
    authBloc = _MockAuthBloc();
    watchAddresses = _MockWatchAddresses();
    addresses = StreamController();
    addTearDown(() => unawaited(addresses.close()));
    when(() => watchAddresses('u1')).thenAnswer((_) => addresses.stream);
    sl.registerSingleton<WatchAddresses>(watchAddresses);
    opened = [];
  });
  tearDown(() => sl.reset());

  void signIn() => when(() => authBloc.state).thenReturn(_signedIn);

  Future<void> pumpEntry(WidgetTester tester, {required AuthState auth}) async {
    whenListen(authBloc, const Stream<AuthState>.empty(), initialState: auth);
    router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const AddressFormEntry()),
        GoRoute(path: AppRoutes.auth, builder: (_, _) => const Scaffold()),
        GoRoute(
          path: AppRoutes.address,
          builder: (_, state) {
            opened.add(state.extra);
            return const Scaffold();
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: authBloc,
        child: MaterialApp.router(
          theme: HikaTheme.light(),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapButton(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  void answer(List<Address> saved) => addresses.add(
    ApiSuccess(AddressList(addresses: saved, isFromServer: true)),
  );

  group('AddressFormEntry', () {
    testWidgets('should open a new address when «$_new» is tapped', (
      tester,
    ) async {
      // Arrange
      await pumpEntry(tester, auth: _signedIn);

      // Act
      await tapButton(tester, _new);

      // Assert
      expect(router.state.uri.path, AppRoutes.address);
      expect(opened.toSet(), {null});
    });

    testWidgets('should open the newest address when «$_editLast» is tapped', (
      tester,
    ) async {
      // Arrange
      await pumpEntry(tester, auth: _signedIn);
      answer([_address('old'), _address('newest')]);

      // Act
      await tapButton(tester, _editLast);

      // Assert
      expect(router.state.uri.path, AppRoutes.address);
      expect(opened.toSet(), {_address('newest')});
    });

    testWidgets('should stop listening when the addresses were read', (
      tester,
    ) async {
      // Arrange
      await pumpEntry(tester, auth: _signedIn);
      answer([_address('a1')]);

      // Act
      await tapButton(tester, _editLast);

      // Assert
      verify(() => watchAddresses('u1')).called(1);
      expect(addresses.hasListener, isFalse);
    });

    testWidgets('should say it and open nothing when no address is saved', (
      tester,
    ) async {
      // Arrange
      await pumpEntry(tester, auth: _signedIn);
      answer([]);

      // Act
      await tapButton(tester, _editLast);

      // Assert
      expect(find.text('No saved address yet'), findsOneWidget);
      expect(opened, isEmpty);
    });

    testWidgets('should say it and open nothing when the addresses fail', (
      tester,
    ) async {
      // Arrange
      await pumpEntry(tester, auth: _signedIn);
      addresses.add(const ApiFailure(NetworkFailure()));

      // Act
      await tapButton(tester, _editLast);

      // Assert
      expect(find.text('Addresses not loaded, try again'), findsOneWidget);
      expect(opened, isEmpty);
    });

    for (final label in [_new, _editLast]) {
      testWidgets('should ask for the account and open nothing when a guest '
          'taps «$label» and gives up', (tester) async {
        // Arrange
        await pumpEntry(tester, auth: const AuthGuest());
        await tapButton(tester, label);
        expect(router.state.uri.path, AppRoutes.auth);

        // Act
        router.pop(false);
        await tester.pumpAndSettle();

        // Assert
        expect(router.state.uri.path, '/');
        expect(opened, isEmpty);
        verifyNever(() => watchAddresses(any()));
      });

      testWidgets('should open the form when a guest taps «$label» and signs '
          'in', (tester) async {
        // Arrange
        await pumpEntry(tester, auth: const AuthGuest());
        answer([_address('a1')]);
        await tapButton(tester, label);

        // Act
        signIn();
        router.pop(true);
        await tester.pumpAndSettle();

        // Assert
        expect(router.state.uri.path, AppRoutes.address);
      });
    }
  });
}
