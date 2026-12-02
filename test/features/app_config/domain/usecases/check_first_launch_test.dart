import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/usecase/usecase.dart';
import 'package:hika_app/features/app_config/domain/repositories/first_launch_repository.dart';
import 'package:hika_app/features/app_config/domain/usecases/check_first_launch.dart';
import 'package:mocktail/mocktail.dart';

class MockFirstLaunchRepository extends Mock
    implements FirstLaunchRepository {}

void main() {
  late MockFirstLaunchRepository mockRepository;
  late CheckFirstLaunch useCase;

  setUp(() {
    mockRepository = MockFirstLaunchRepository();
    useCase = CheckFirstLaunch(mockRepository);
  });

  group('CheckFirstLaunch', () {
    test('should return ApiSuccess(true) from repository', () async {
      when(() => mockRepository.isFirstLaunch())
          .thenAnswer((_) async => const ApiSuccess(true));

      final result = await useCase(const NoParams());

      expect(result, const ApiSuccess(true));
      verify(() => mockRepository.isFirstLaunch()).called(1);
    });

    test('should return ApiFailure from repository', () async {
      when(() => mockRepository.isFirstLaunch())
          .thenAnswer((_) async => const ApiFailure(CacheFailure()));

      final result = await useCase(const NoParams());

      expect(result, const ApiFailure<bool>(CacheFailure()));
    });
  });
}
