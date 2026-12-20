import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/address/presentation/bloc/addresses_bloc.dart';
import 'package:hika_app/features/address/presentation/bloc/delivery_place_bloc.dart';
import 'package:hika_app/features/address/presentation/place_account_listener.dart';
import 'package:hika_app/features/auth/domain/entities/app_user.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mock_addresses_bloc.dart';
import '../../../helpers/mock_delivery_place_bloc.dart';

void main() {
  group('PlaceAccountListener', () {
    late StreamController<AuthState> authChanges;
    late _MockAuthBloc authBloc;
    late MockDeliveryPlaceBloc placeBloc;
    late MockAddressesBloc addressesBloc;

    setUpAll(() {
      registerFallbackValue(const DeliveryPlaceUserChanged(null));
      registerFallbackValue(const AddressesUserChanged(null));
    });

    setUp(() {
      authChanges = StreamController<AuthState>();
      authBloc = _MockAuthBloc();
      whenListen(
        authBloc,
        authChanges.stream,
        initialState: const AuthUnknown(),
      );
      placeBloc = mockDeliveryPlaceBloc();
      addressesBloc = mockAddressesBloc();
    });

    tearDown(() => authChanges.close());

    Future<void> emitAuth(WidgetTester tester, AuthState state) async {
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<AuthBloc>.value(value: authBloc),
            BlocProvider<DeliveryPlaceBloc>.value(value: placeBloc),
            BlocProvider<AddressesBloc>.value(value: addressesBloc),
          ],
          child: const PlaceAccountListener(child: SizedBox()),
        ),
      );
      authChanges.add(state);
      await tester.pump();
    }

    testWidgets('should send the uid when the user signs in', (tester) async {
      await emitAuth(tester, const AuthSignedIn(_user));

      verify(() => placeBloc.add(const DeliveryPlaceUserChanged('u1')))
          .called(1);
    });

    testWidgets('should send null when the user is a guest', (tester) async {
      await emitAuth(tester, const AuthGuest());

      verify(() => placeBloc.add(const DeliveryPlaceUserChanged(null)))
          .called(1);
    });

    testWidgets('should send null when the phone step is not done', (
      tester,
    ) async {
      await emitAuth(tester, const AuthNeedsPhone(_user));

      verify(() => placeBloc.add(const DeliveryPlaceUserChanged(null)))
          .called(1);
    });

    testWidgets('should send nothing when the session is unknown', (
      tester,
    ) async {
      await emitAuth(tester, const AuthUnknown());

      verifyNever(() => placeBloc.add(any()));
    });

    testWidgets('should send the uid to the addresses when the user signs in', (
      tester,
    ) async {
      await emitAuth(tester, const AuthSignedIn(_user));

      verify(() => addressesBloc.add(const AddressesUserChanged('u1')))
          .called(1);
    });

    testWidgets('should send null to the addresses when the user is a guest', (
      tester,
    ) async {
      await emitAuth(tester, const AuthGuest());

      verify(() => addressesBloc.add(const AddressesUserChanged(null)))
          .called(1);
    });

    testWidgets('should send null to the addresses when the phone step is not '
        'done', (tester) async {
      await emitAuth(tester, const AuthNeedsPhone(_user));

      verify(() => addressesBloc.add(const AddressesUserChanged(null)))
          .called(1);
    });

    testWidgets('should send nothing to the addresses when the session is '
        'unknown', (tester) async {
      await emitAuth(tester, const AuthUnknown());

      verifyNever(() => addressesBloc.add(any()));
    });
  });
}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

const _user = AppUser(uid: 'u1', hasProfile: true);
