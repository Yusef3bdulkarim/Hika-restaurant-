import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/usecase/usecase.dart';
import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
import 'package:hika_app/features/app_config/domain/usecases/check_first_launch.dart';
import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
import 'package:hika_app/features/app_config/presentation/bloc/splash_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:package_info_plus/package_info_plus.dart';

class MockAppConfigBloc extends MockBloc<AppConfigEvent, AppConfigState>
    implements AppConfigBloc {}

class MockCheckFirstLaunch extends Mock implements CheckFirstLaunch {}

void main() {
  late MockAppConfigBloc mockAppConfigBloc;
  late MockCheckFirstLaunch mockCheckFirstLaunch;

  AppConfig makeConfig({
    String min = '1.0.0',
    String latest = '3.0.0',
    bool maintenance = false,
  }) =>
      AppConfig(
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
        mockCheckFirstLaunch,
        makePackageInfo(version),
      );

  setUpAll(() {
    registerFallbackValue(const NoParams());
  });

  setUp(() {
    mockAppConfigBloc = MockAppConfigBloc();
    mockCheckFirstLaunch = MockCheckFirstLaunch();
    when(() => mockAppConfigBloc.state).thenReturn(
      AppConfigLoaded(makeConfig()),
    );
    when(() => mockCheckFirstLaunch(any()))
        .thenAnswer((_) async => const ApiSuccess(false));
  });

  group('SplashBloc', () {
    test('initial state is SplashLoading', () {
      expect(buildBloc('3.0.0').state, const SplashLoading());
    });

    group('StartSplash', () {
      blocTest<SplashBloc, SplashState>(
        'should navigate to forceUpdate when app version below min',
        setUp: () => when(() => mockAppConfigBloc.state).thenReturn(
          AppConfigLoaded(makeConfig()),
        ),
        build: () => buildBloc('0.9.0'),
        act: (bloc) => bloc.add(const StartSplash()),
        expect: () => [const SplashNavigate(SplashRoute.forceUpdate)],
      );

      blocTest<SplashBloc, SplashState>(
        'should navigate to optionalUpdate when app version below latest but above min',
        setUp: () => when(() => mockAppConfigBloc.state).thenReturn(
          AppConfigLoaded(makeConfig()),
        ),
        build: () => buildBloc('2.0.0'),
        act: (bloc) => bloc.add(const StartSplash()),
        expect: () => [const SplashNavigate(SplashRoute.optionalUpdate)],
      );

      blocTest<SplashBloc, SplashState>(
        'should navigate to maintenance when isUnderMaintenance is true',
        setUp: () => when(() => mockAppConfigBloc.state).thenReturn(
          AppConfigLoaded(makeConfig(maintenance: true)),
        ),
        build: () => buildBloc('3.0.0'),
        act: (bloc) => bloc.add(const StartSplash()),
        expect: () => [const SplashNavigate(SplashRoute.maintenance)],
      );

      blocTest<SplashBloc, SplashState>(
        'should navigate to welcome when first launch',
        setUp: () => when(() => mockCheckFirstLaunch(any()))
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
        setUp: () => when(() => mockAppConfigBloc.state).thenReturn(
          AppConfigLoaded(makeConfig(maintenance: true)),
        ),
        build: () => buildBloc('0.9.0'),
        act: (bloc) => bloc.add(const StartSplash()),
        expect: () => [const SplashNavigate(SplashRoute.forceUpdate)],
      );

      blocTest<SplashBloc, SplashState>(
        'should navigate to home when first launch check fails',
        setUp: () => when(() => mockCheckFirstLaunch(any()))
            .thenAnswer((_) async => const ApiFailure(CacheFailure())),
        build: () => buildBloc('3.0.0'),
        act: (bloc) => bloc.add(const StartSplash()),
        expect: () => [const SplashNavigate(SplashRoute.home)],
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
        setUp: () => when(() => mockAppConfigBloc.state).thenReturn(
          AppConfigLoaded(makeConfig(maintenance: true)),
        ),
        build: () => buildBloc('2.0.0'),
        act: (bloc) => bloc.add(const DismissOptionalUpdate()),
        expect: () => [const SplashNavigate(SplashRoute.maintenance)],
      );

      blocTest<SplashBloc, SplashState>(
        'should navigate to welcome when dismissed and first launch',
        setUp: () => when(() => mockCheckFirstLaunch(any()))
            .thenAnswer((_) async => const ApiSuccess(true)),
        build: () => buildBloc('2.0.0'),
        act: (bloc) => bloc.add(const DismissOptionalUpdate()),
        expect: () => [const SplashNavigate(SplashRoute.welcome)],
      );

      blocTest<SplashBloc, SplashState>(
        'should navigate to home when dismissed and first launch check fails',
        setUp: () => when(() => mockCheckFirstLaunch(any()))
            .thenAnswer((_) async => const ApiFailure(CacheFailure())),
        build: () => buildBloc('2.0.0'),
        act: (bloc) => bloc.add(const DismissOptionalUpdate()),
        expect: () => [const SplashNavigate(SplashRoute.home)],
      );
    });
  });
}
