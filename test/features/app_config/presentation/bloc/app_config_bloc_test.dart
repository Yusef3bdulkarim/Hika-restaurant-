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
}
