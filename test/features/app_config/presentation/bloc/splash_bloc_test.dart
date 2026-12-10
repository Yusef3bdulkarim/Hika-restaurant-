import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/usecase/usecase.dart';
import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
import 'package:hika_app/features/app_config/domain/usecases/check_first_launch.dart';
import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
import 'package:hika_app/features/app_config/presentation/bloc/splash_bloc.dart';
import 'package:hika_app/features/auth/domain/entities/app_user.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:package_info_plus/package_info_plus.dart';

class MockAppConfigBloc extends MockBloc<AppConfigEvent, AppConfigState>
    implements AppConfigBloc {}

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class MockCheckFirstLaunch extends Mock implements CheckFirstLaunch {}

void main() {
  late MockAppConfigBloc mockAppConfigBloc;
  late MockAuthBloc mockAuthBloc;
  late MockCheckFirstLaunch mockCheckFirstLaunch;

  const signedIn = AuthSignedIn(AppUser(uid: 'uid-1', hasProfile: true));
  const needsPhone = AuthNeedsPhone(AppUser(uid: 'uid-1', hasProfile: false));

  AppConfig makeConfig({
    String min = '1.0.0',
    String latest = '3.0.0',
    bool maintenance = false,
  }) => AppConfig(
    minSupportedVersion: min,
    latestVersion: latest,
    isUnderMaintenance: maintenance,
  );

  PackageInfo makePackageInfo(String version) => PackageInfo(
    appName: 'hika',
    packageName: 'com.hika.app.dev',
    version: version,
    buildNumber: '1',
  );

  SplashBloc buildBloc(String version) => SplashBloc(
    mockAppConfigBloc,
    mockAuthBloc,
    mockCheckFirstLaunch,
    makePackageInfo(version),
  );

  void givenConfigLoads(AppConfig config) => whenListen(
    mockAppConfigBloc,
    Stream<AppConfigState>.fromIterable([
      const AppConfigLoading(),
      AppConfigLoaded(config),
    ]),
    initialState: const AppConfigInitial(),
  );

  setUpAll(() {
    registerFallbackValue(const NoParams());
  });

  setUp(() {
    mockAppConfigBloc = MockAppConfigBloc();
    mockAuthBloc = MockAuthBloc();
    mockCheckFirstLaunch = MockCheckFirstLaunch();
    when(() => mockAppConfigBloc.state)
        .thenReturn(AppConfigLoaded(makeConfig()));
    when(() => mockAuthBloc.state).thenReturn(const AuthGuest());
    when(() => mockCheckFirstLaunch(any()))
        .thenAnswer((_) async => const ApiSuccess(false));
  });

  group('SplashBloc', () {
    test('initial state is SplashLoading', () {
      expect(buildBloc('3.0.0').state, const SplashLoading());
    });

    group('StartSplash', () {
      setUp(() => givenConfigLoads(makeConfig()));

      blocTest<SplashBloc, SplashState>(
        'should navigate to forceUpdate when app version below min',
        build: () => buildBloc('0.9.0'),
        act: (bloc) => bloc.add(const StartSplash()),
        expect: () => [const SplashNavigate(SplashRoute.forceUpdate)],
      );

      blocTest<SplashBloc, SplashState>(
        'should navigate to optionalUpdate when app version below latest but above min',
        build: () => buildBloc('2.0.0'),
        act: (bloc) => bloc.add(const StartSplash()),
        expect: () => [const SplashNavigate(SplashRoute.optionalUpdate)],
      );

      blocTest<SplashBloc, SplashState>(
        'should navigate to maintenance when isUnderMaintenance is true',
        setUp: () => givenConfigLoads(makeConfig(maintenance: true)),
        build: () => buildBloc('3.0.0'),
        act: (bloc) => bloc.add(const StartSplash()),
        expect: () => [const SplashNavigate(SplashRoute.maintenance)],
      );

      blocTest<SplashBloc, SplashState>(
        'should navigate to welcome when first launch',
        setUp: () =>
            when(() => mockCheckFirstLaunch(any()))
                .thenAnswer((_) async => const ApiSuccess(true)),
        build: () => buildBloc('3.0.0'),
        act: (bloc) => bloc.add(const StartSplash()),
        expect: () => [const SplashNavigate(SplashRoute.welcome)],
      );

      blocTest<SplashBloc, SplashState>(
        'should navigate to home when not first launch and no gates',
        build: () => buildBloc('3.0.0'),
        act: (bloc) => bloc.add(const StartSplash()),
        expect: () => [const SplashNavigate(SplashRoute.home)],
      );

      blocTest<SplashBloc, SplashState>(
        'should navigate to forceUpdate before checking maintenance',
        setUp: () => givenConfigLoads(makeConfig(maintenance: true)),
        build: () => buildBloc('0.9.0'),
        act: (bloc) => bloc.add(const StartSplash()),
        expect: () => [const SplashNavigate(SplashRoute.forceUpdate)],
      );

      blocTest<SplashBloc, SplashState>(
        'should navigate to home when first launch check fails',
        setUp: () =>
            when(() => mockCheckFirstLaunch(any()))
                .thenAnswer((_) async => const ApiFailure(CacheFailure())),
        build: () => buildBloc('3.0.0'),
        act: (bloc) => bloc.add(const StartSplash()),
        expect: () => [const SplashNavigate(SplashRoute.home)],
      );

      blocTest<SplashBloc, SplashState>(
        'should reload config when StartSplash is added and config is already loaded',
        setUp: () => whenListen(
          mockAppConfigBloc,
          Stream<AppConfigState>.fromIterable([
            const AppConfigLoading(),
            AppConfigLoaded(makeConfig()),
          ]),
          initialState: AppConfigLoaded(makeConfig(maintenance: true)),
        ),
        build: () => buildBloc('3.0.0'),
        act: (bloc) => bloc.add(const StartSplash()),
        expect: () => [const SplashNavigate(SplashRoute.home)],
        verify: (_) =>
            verify(() => mockAppConfigBloc.add(const LoadAppConfig()))
                .called(1),
      );
    });

    group('StartSplash when config fails', () {
      void givenConfigFails(Failure failure) => whenListen(
        mockAppConfigBloc,
        Stream<AppConfigState>.fromIterable([
          const AppConfigLoading(),
          AppConfigError(failure),
        ]),
        initialState: const AppConfigInitial(),
      );

      void givenFirstLaunch() =>
          when(() => mockCheckFirstLaunch(any()))
              .thenAnswer((_) async => const ApiSuccess(true));

      blocTest<SplashBloc, SplashState>(
        'should emit offline problem when config fails with NetworkFailure on first launch',
        setUp: () {
          givenConfigFails(const NetworkFailure());
          givenFirstLaunch();
        },
        build: () => buildBloc('3.0.0'),
        act: (bloc) => bloc.add(const StartSplash()),
        expect: () => [const SplashProblem(SplashProblemKind.offline)],
      );

      blocTest<SplashBloc, SplashState>(
        'should emit error problem when config fails with another failure on first launch',
        setUp: () {
          givenConfigFails(const ServerFailure());
          givenFirstLaunch();
        },
        build: () => buildBloc('3.0.0'),
        act: (bloc) => bloc.add(const StartSplash()),
        expect: () => [const SplashProblem(SplashProblemKind.error)],
      );

      blocTest<SplashBloc, SplashState>(
        'should navigate to home when config fails and not first launch',
        setUp: () => givenConfigFails(const NetworkFailure()),
        build: () => buildBloc('3.0.0'),
        act: (bloc) => bloc.add(const StartSplash()),
        expect: () => [const SplashNavigate(SplashRoute.home)],
      );
    });

    group('slow loading', () {
      // Runs the splash inside fake time; the caller decides when config ends.
      void runWithFakeTime(
        void Function(
          FakeAsync async,
          StreamController<AppConfigState> configStates,
          List<SplashState> states,
        )
        body,
      ) {
        fakeAsync((async) {
          final configStates = StreamController<AppConfigState>();
          whenListen(
            mockAppConfigBloc,
            configStates.stream,
            initialState: const AppConfigInitial(),
          );
          final bloc = buildBloc('3.0.0');
          final states = <SplashState>[];
          bloc.stream.listen(states.add);

          bloc.add(const StartSplash());
          body(async, configStates, states);

          bloc.close();
          configStates.close();
          async.flushMicrotasks();
        });
      }

      test(
        'should emit slow loading when config is still loading after 3 s',
        () {
          runWithFakeTime((async, configStates, states) {
            async.elapse(SplashBloc.slowAfter);

            expect(states, [const SplashLoading(isSlow: true)]);
          });
        },
      );

      test('should not emit slow loading when config loads before 3 s', () {
        runWithFakeTime((async, configStates, states) {
          async.elapse(const Duration(seconds: 1));
          configStates.add(AppConfigLoaded(makeConfig()));
          async.elapse(SplashBloc.slowAfter);

          expect(states, [const SplashNavigate(SplashRoute.home)]);
        });
      });
    });

    group('RetrySplash', () {
      blocTest<SplashBloc, SplashState>(
        'should reload config and navigate when retry succeeds',
        setUp: () => givenConfigLoads(makeConfig()),
        build: () => buildBloc('3.0.0'),
        seed: () => const SplashProblem(SplashProblemKind.offline),
        act: (bloc) => bloc.add(const RetrySplash()),
        expect: () => [
          const SplashLoading(),
          const SplashNavigate(SplashRoute.home),
        ],
        verify: (_) =>
            verify(() => mockAppConfigBloc.add(const LoadAppConfig()))
                .called(1),
      );
    });

    group('DismissOptionalUpdate', () {
      blocTest<SplashBloc, SplashState>(
        'should navigate to home when no gates after optional update dismissed',
        build: () => buildBloc('2.0.0'),
        act: (bloc) => bloc.add(const DismissOptionalUpdate()),
        expect: () => [const SplashNavigate(SplashRoute.home)],
      );

      blocTest<SplashBloc, SplashState>(
        'should navigate to maintenance when dismissed and config has maintenance',
        setUp: () =>
            when(() => mockAppConfigBloc.state)
                .thenReturn(AppConfigLoaded(makeConfig(maintenance: true))),
        build: () => buildBloc('2.0.0'),
        act: (bloc) => bloc.add(const DismissOptionalUpdate()),
        expect: () => [const SplashNavigate(SplashRoute.maintenance)],
      );

      blocTest<SplashBloc, SplashState>(
        'should navigate to welcome when dismissed and first launch',
        setUp: () =>
            when(() => mockCheckFirstLaunch(any()))
                .thenAnswer((_) async => const ApiSuccess(true)),
        build: () => buildBloc('2.0.0'),
        act: (bloc) => bloc.add(const DismissOptionalUpdate()),
        expect: () => [const SplashNavigate(SplashRoute.welcome)],
      );

      blocTest<SplashBloc, SplashState>(
        'should navigate to home when dismissed and first launch check fails',
        setUp: () =>
            when(() => mockCheckFirstLaunch(any()))
                .thenAnswer((_) async => const ApiFailure(CacheFailure())),
        build: () => buildBloc('2.0.0'),
        act: (bloc) => bloc.add(const DismissOptionalUpdate()),
        expect: () => [const SplashNavigate(SplashRoute.home)],
      );

      blocTest<SplashBloc, SplashState>(
        'should navigate to phone when dismissed and the user needs a phone',
        setUp: () => when(() => mockAuthBloc.state).thenReturn(needsPhone),
        build: () => buildBloc('2.0.0'),
        act: (bloc) => bloc.add(const DismissOptionalUpdate()),
        expect: () => [const SplashNavigate(SplashRoute.phone)],
      );
    });

    group('session', () {
      setUp(() {
        givenConfigLoads(makeConfig());
        when(() => mockCheckFirstLaunch(any()))
            .thenAnswer((_) async => const ApiSuccess(true));
      });

      void givenSignedIn() =>
          when(() => mockAuthBloc.state).thenReturn(signedIn);

      blocTest<SplashBloc, SplashState>(
        'should go home when signed in on first launch',
        setUp: givenSignedIn,
        build: () => buildBloc('3.0.0'),
        act: (bloc) => bloc.add(const StartSplash()),
        expect: () => [const SplashNavigate(SplashRoute.home)],
      );

      blocTest<SplashBloc, SplashState>(
        'should go home when the session was lost and not first launch',
        setUp: () {
          when(() => mockAuthBloc.state)
              .thenReturn(const AuthGuest(sessionLost: true));
          when(() => mockCheckFirstLaunch(any()))
              .thenAnswer((_) async => const ApiSuccess(false));
        },
        build: () => buildBloc('3.0.0'),
        act: (bloc) => bloc.add(const StartSplash()),
        expect: () => [const SplashNavigate(SplashRoute.home)],
      );

      blocTest<SplashBloc, SplashState>(
        'should go welcome when guest on first launch',
        build: () => buildBloc('3.0.0'),
        act: (bloc) => bloc.add(const StartSplash()),
        expect: () => [const SplashNavigate(SplashRoute.welcome)],
      );

      blocTest<SplashBloc, SplashState>(
        'should wait for the session when auth is unknown',
        setUp: () => whenListen(
          mockAuthBloc,
          Stream<AuthState>.fromIterable([const AuthUnknown(), signedIn]),
          initialState: const AuthUnknown(),
        ),
        build: () => buildBloc('3.0.0'),
        act: (bloc) => bloc.add(const StartSplash()),
        expect: () => [const SplashNavigate(SplashRoute.home)],
      );

      blocTest<SplashBloc, SplashState>(
        'should go welcome when auth turns guest on first launch',
        setUp: () => whenListen(
          mockAuthBloc,
          Stream<AuthState>.fromIterable([
            const AuthUnknown(),
            const AuthGuest(),
          ]),
          initialState: const AuthUnknown(),
        ),
        build: () => buildBloc('3.0.0'),
        act: (bloc) => bloc.add(const StartSplash()),
        expect: () => [const SplashNavigate(SplashRoute.welcome)],
      );

      blocTest<SplashBloc, SplashState>(
        'should wait for the session when the optional update is dismissed',
        setUp: () {
          whenListen(
            mockAuthBloc,
            Stream<AuthState>.fromIterable([const AuthUnknown(), signedIn]),
            initialState: const AuthUnknown(),
          );
          when(() => mockAppConfigBloc.state)
              .thenReturn(AppConfigLoaded(makeConfig()));
        },
        build: () => buildBloc('2.0.0'),
        act: (bloc) => bloc.add(const DismissOptionalUpdate()),
        expect: () => [const SplashNavigate(SplashRoute.home)],
      );

      blocTest<SplashBloc, SplashState>(
        'should emit nothing when the session never becomes known',
        setUp: () => whenListen(
          mockAuthBloc,
          const Stream<AuthState>.empty(),
          initialState: const AuthUnknown(),
        ),
        build: () => buildBloc('3.0.0'),
        act: (bloc) => bloc.add(const StartSplash()),
        expect: () => <SplashState>[],
      );

      blocTest<SplashBloc, SplashState>(
        'should go home when config fails and the user is signed in',
        setUp: () {
          givenSignedIn();
          whenListen(
            mockAppConfigBloc,
            Stream<AppConfigState>.fromIterable([
              const AppConfigLoading(),
              const AppConfigError(NetworkFailure()),
            ]),
            initialState: const AppConfigInitial(),
          );
        },
        build: () => buildBloc('3.0.0'),
        act: (bloc) => bloc.add(const StartSplash()),
        expect: () => [const SplashNavigate(SplashRoute.home)],
      );

      blocTest<SplashBloc, SplashState>(
        'should go home when the optional update is dismissed and the user is signed in',
        setUp: () {
          givenSignedIn();
          when(() => mockAppConfigBloc.state)
              .thenReturn(AppConfigLoaded(makeConfig()));
        },
        build: () => buildBloc('2.0.0'),
        act: (bloc) => bloc.add(const DismissOptionalUpdate()),
        expect: () => [const SplashNavigate(SplashRoute.home)],
      );

      blocTest<SplashBloc, SplashState>(
        'should still go to force update when signed in',
        setUp: givenSignedIn,
        build: () => buildBloc('0.9.0'),
        act: (bloc) => bloc.add(const StartSplash()),
        expect: () => [const SplashNavigate(SplashRoute.forceUpdate)],
      );

      blocTest<SplashBloc, SplashState>(
        'should go to phone not welcome when the user needs a phone on first launch',
        setUp: () => when(() => mockAuthBloc.state).thenReturn(needsPhone),
        build: () => buildBloc('3.0.0'),
        act: (bloc) => bloc.add(const StartSplash()),
        expect: () => [const SplashNavigate(SplashRoute.phone)],
      );

      blocTest<SplashBloc, SplashState>(
        'should go to phone when config fails and the user needs a phone on first launch',
        setUp: () {
          when(() => mockAuthBloc.state).thenReturn(needsPhone);
          whenListen(
            mockAppConfigBloc,
            Stream<AppConfigState>.fromIterable([
              const AppConfigLoading(),
              const AppConfigError(NetworkFailure()),
            ]),
            initialState: const AppConfigInitial(),
          );
        },
        build: () => buildBloc('3.0.0'),
        act: (bloc) => bloc.add(const StartSplash()),
        expect: () => [const SplashNavigate(SplashRoute.phone)],
      );

      blocTest<SplashBloc, SplashState>(
        'should go to phone when auth turns needs phone after unknown on first launch',
        setUp: () => whenListen(
          mockAuthBloc,
          Stream<AuthState>.fromIterable([const AuthUnknown(), needsPhone]),
          initialState: const AuthUnknown(),
        ),
        build: () => buildBloc('3.0.0'),
        act: (bloc) => bloc.add(const StartSplash()),
        expect: () => [const SplashNavigate(SplashRoute.phone)],
      );
    });
  });
}
