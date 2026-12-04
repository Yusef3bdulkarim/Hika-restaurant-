import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/usecase/usecase.dart';
import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
import 'package:hika_app/features/app_config/domain/repositories/app_config_repository.dart';
import 'package:hika_app/features/app_config/domain/usecases/get_app_config.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepository extends Mock implements AppConfigRepository {}

void main() {
  late _MockRepository mockRepository;
  late GetAppConfig useCase;

  setUp(() {
    mockRepository = _MockRepository();
    useCase = GetAppConfig(mockRepository);
  });

  const config = AppConfig(
    minSupportedVersion: '1.0.0',
    latestVersion: '1.2.0',
    isUnderMaintenance: false,
  );

  group('call', () {
    test('should delegate to repository', () async {
      when(() => mockRepository.getAppConfig())
          .thenAnswer((_) async => const ApiSuccess(config));

      final result = await useCase(const NoParams());

      expect(result, const ApiSuccess(config));
      verify(() => mockRepository.getAppConfig()).called(1);
    });

    test('should return failure when repository fails', () async {
      when(() => mockRepository.getAppConfig())
          .thenAnswer((_) async => const ApiFailure(ServerFailure()));

      final result = await useCase(const NoParams());

      expect(result, isA<ApiFailure<AppConfig>>());
    });
  });
}
