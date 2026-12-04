import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/usecase/usecase.dart';
import 'package:hika_app/features/app_config/domain/repositories/first_launch_repository.dart';
import 'package:hika_app/features/app_config/domain/usecases/mark_first_launch_done.dart';
import 'package:mocktail/mocktail.dart';

class MockFirstLaunchRepository extends Mock
    implements FirstLaunchRepository {}

void main() {
  late MockFirstLaunchRepository mockRepository;
  late MarkFirstLaunchDone useCase;

  setUp(() {
    mockRepository = MockFirstLaunchRepository();
    useCase = MarkFirstLaunchDone(mockRepository);
  });

  group('MarkFirstLaunchDone', () {
    test('should return ApiSuccess from repository', () async {
      when(() => mockRepository.markFirstLaunchDone())
          .thenAnswer((_) async => const ApiSuccess(null));

      final result = await useCase(const NoParams());

      expect(result, isA<ApiSuccess<void>>());
      verify(() => mockRepository.markFirstLaunchDone()).called(1);
    });

    test('should return ApiFailure from repository', () async {
      when(() => mockRepository.markFirstLaunchDone())
          .thenAnswer((_) async => const ApiFailure(CacheFailure()));

      final result = await useCase(const NoParams());

      expect(result, const ApiFailure<void>(CacheFailure()));
    });
  });
}
