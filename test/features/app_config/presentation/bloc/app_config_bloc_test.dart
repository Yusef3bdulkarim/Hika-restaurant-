import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/usecase/usecase.dart';
import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
import 'package:hika_app/features/app_config/domain/usecases/get_app_config.dart';
import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
import 'package:mocktail/mocktail.dart';

class _MockGetAppConfig extends Mock implements GetAppConfig {}

void main() {
  late _MockGetAppConfig mockGetAppConfig;

  setUp(() {
    mockGetAppConfig = _MockGetAppConfig();
  });

  setUpAll(() {
    registerFallbackValue(const NoParams());
  });

  const config = AppConfig(
    minSupportedVersion: '1.0.0',
    latestVersion: '1.2.0',
    isUnderMaintenance: false,
  );

  group('AppConfigBloc', () {
    test('should have AppConfigInitial as initial state', () {
      final bloc = AppConfigBloc(mockGetAppConfig);
      expect(bloc.state, const AppConfigInitial());
      bloc.close();
    });

    blocTest<AppConfigBloc, AppConfigState>(
      'should emit Loading then Loaded when LoadAppConfig succeeds',
      build: () {
        when(() => mockGetAppConfig(any()))
            .thenAnswer((_) async => const ApiSuccess(config));
        return AppConfigBloc(mockGetAppConfig);
      },
      act: (bloc) => bloc.add(const LoadAppConfig()),
      expect: () => [
        const AppConfigLoading(),
        const AppConfigLoaded(config),
      ],
      verify: (_) {
        verify(() => mockGetAppConfig(const NoParams())).called(1);
      },
    );

    blocTest<AppConfigBloc, AppConfigState>(
      'should emit Loading then Error when LoadAppConfig fails',
      build: () {
        when(() => mockGetAppConfig(any()))
            .thenAnswer((_) async => const ApiFailure(ServerFailure()));
        return AppConfigBloc(mockGetAppConfig);
      },
      act: (bloc) => bloc.add(const LoadAppConfig()),
      expect: () => [
        const AppConfigLoading(),
        const AppConfigError(ServerFailure()),
      ],
    );
  });

  group('AppConfigRefreshed', () {
    const busyConfig = AppConfig(
      minSupportedVersion: '1.0.0',
      latestVersion: '1.2.0',
      isUnderMaintenance: false,
      kitchenBusy: true,
    );

    blocTest<AppConfigBloc, AppConfigState>(
      'should emit the new config with no Loading when the read succeeds',
      setUp: () => when(() => mockGetAppConfig(any()))
          .thenAnswer((_) async => const ApiSuccess(busyConfig)),
      build: () => AppConfigBloc(mockGetAppConfig),
      seed: () => const AppConfigLoaded(config),
      act: (bloc) => bloc.add(const AppConfigRefreshed()),
      expect: () => [const AppConfigLoaded(busyConfig)],
    );

    blocTest<AppConfigBloc, AppConfigState>(
      'should keep the old config when the read fails',
      setUp: () => when(() => mockGetAppConfig(any()))
          .thenAnswer((_) async => const ApiFailure(NetworkFailure())),
      build: () => AppConfigBloc(mockGetAppConfig),
      seed: () => const AppConfigLoaded(config),
      act: (bloc) => bloc.add(const AppConfigRefreshed()),
      expect: () => <AppConfigState>[],
      verify: (bloc) {
        verify(() => mockGetAppConfig(const NoParams())).called(1);
        expect(bloc.state, const AppConfigLoaded(config));
      },
    );

    blocTest<AppConfigBloc, AppConfigState>(
      'should emit Loaded when the read succeeds after an Error',
      setUp: () => when(() => mockGetAppConfig(any()))
          .thenAnswer((_) async => const ApiSuccess(config)),
      build: () => AppConfigBloc(mockGetAppConfig),
      seed: () => const AppConfigError(NetworkFailure()),
      act: (bloc) => bloc.add(const AppConfigRefreshed()),
      expect: () => [const AppConfigLoaded(config)],
    );

    for (final state in const [AppConfigInitial(), AppConfigLoading()]) {
      blocTest<AppConfigBloc, AppConfigState>(
        'should not read the config when the state is ${state.runtimeType}',
        build: () => AppConfigBloc(mockGetAppConfig),
        seed: () => state,
        act: (bloc) => bloc.add(const AppConfigRefreshed()),
        expect: () => <AppConfigState>[],
        verify: (_) => verifyNever(() => mockGetAppConfig(any())),
      );
    }

    group('with a load during the refresh', () {
      late Completer<ApiResult<AppConfig>> refreshRead;
      late Completer<ApiResult<AppConfig>> loadRead;
      late AppConfigBloc bloc;

      setUp(() async {
        refreshRead = Completer();
        loadRead = Completer();
        final reads = [
          Future.value(const ApiSuccess(config)),
          refreshRead.future,
          loadRead.future,
        ];
        when(() => mockGetAppConfig(any()))
            .thenAnswer((_) => reads.removeAt(0));
        bloc = AppConfigBloc(mockGetAppConfig)..add(const LoadAppConfig());
        await pumpEventQueue();
        bloc.add(const AppConfigRefreshed());
        await pumpEventQueue();
        bloc.add(const LoadAppConfig());
        await pumpEventQueue();
      });

      tearDown(() => bloc.close());

      test('should stay Loading when the refresh ends before the load',
          () async {
        refreshRead.complete(const ApiSuccess(busyConfig));
        await pumpEventQueue();

        expect(bloc.state, const AppConfigLoading());
      });

      test('should keep the config of the load when the refresh ends after it',
          () async {
        loadRead.complete(const ApiSuccess(config));
        await pumpEventQueue();
        refreshRead.complete(const ApiSuccess(busyConfig));
        await pumpEventQueue();

        expect(bloc.state, const AppConfigLoaded(config));
      });
    });

    group('done', () {
      Future<AppConfigBloc> loadedBloc() async {
        when(() => mockGetAppConfig(any()))
            .thenAnswer((_) async => const ApiSuccess(config));
        final bloc = AppConfigBloc(mockGetAppConfig)
          ..add(const LoadAppConfig());
        addTearDown(bloc.close);
        await pumpEventQueue();
        return bloc;
      }

      test('should complete only after the read when the config did not change',
          () async {
        final bloc = await loadedBloc();
        final read = Completer<ApiResult<AppConfig>>();
        when(() => mockGetAppConfig(any())).thenAnswer((_) => read.future);
        final done = Completer<void>();

        bloc.add(AppConfigRefreshed(done: done));
        await pumpEventQueue();
        final completedBeforeRead = done.isCompleted;
        read.complete(const ApiSuccess(config));
        await pumpEventQueue();

        expect(completedBeforeRead, isFalse);
        expect(done.isCompleted, isTrue);
      });

      test('should see the new config when it completes', () async {
        final bloc = await loadedBloc();
        when(() => mockGetAppConfig(any()))
            .thenAnswer((_) async => const ApiSuccess(busyConfig));
        final done = Completer<void>();

        bloc.add(AppConfigRefreshed(done: done));
        await done.future;

        expect(bloc.state, const AppConfigLoaded(busyConfig));
      });

      test('should complete when the read fails', () async {
        final bloc = await loadedBloc();
        when(() => mockGetAppConfig(any()))
            .thenAnswer((_) async => const ApiFailure(NetworkFailure()));
        final done = Completer<void>();

        bloc.add(AppConfigRefreshed(done: done));
        await pumpEventQueue();

        expect(done.isCompleted, isTrue);
      });

      test('should complete when the refresh is ignored', () async {
        final bloc = AppConfigBloc(mockGetAppConfig);
        addTearDown(bloc.close);
        final done = Completer<void>();

        bloc.add(AppConfigRefreshed(done: done));
        await pumpEventQueue();

        expect(done.isCompleted, isTrue);
      });

      test('should complete for both when a refresh comes during another',
          () async {
        final bloc = await loadedBloc();
        final first = Completer<void>();
        final second = Completer<void>();

        bloc
          ..add(AppConfigRefreshed(done: first))
          ..add(AppConfigRefreshed(done: second));
        await pumpEventQueue();

        expect(first.isCompleted, isTrue);
        expect(second.isCompleted, isTrue);
      });
    });

    test('should keep the newest config when two refreshes overlap', () async {
      const closedConfig = AppConfig(
        minSupportedVersion: '1.0.0',
        latestVersion: '1.2.0',
        isUnderMaintenance: false,
        closedNow: true,
      );
      final firstRead = Completer<ApiResult<AppConfig>>();
      final secondRead = Completer<ApiResult<AppConfig>>();
      final reads = [
        Future.value(const ApiSuccess(config)),
        firstRead.future,
        secondRead.future,
      ];
      when(() => mockGetAppConfig(any())).thenAnswer((_) => reads.removeAt(0));
      final bloc = AppConfigBloc(mockGetAppConfig)..add(const LoadAppConfig());
      addTearDown(bloc.close);
      await pumpEventQueue();

      bloc
        ..add(const AppConfigRefreshed())
        ..add(const AppConfigRefreshed());
      await pumpEventQueue();
      firstRead.complete(const ApiSuccess(busyConfig));
      await pumpEventQueue();
      secondRead.complete(const ApiSuccess(closedConfig));
      await pumpEventQueue();

      expect(bloc.state, const AppConfigLoaded(closedConfig));
    });
  });
}
