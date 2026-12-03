import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/exceptions.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/app_config/data/data_sources/first_launch_local_data_source.dart';
import 'package:hika_app/features/app_config/data/repositories/first_launch_repository_impl.dart';
import 'package:mocktail/mocktail.dart';

class MockFirstLaunchLocalDataSource extends Mock
    implements FirstLaunchLocalDataSource {}

void main() {
  late MockFirstLaunchLocalDataSource mockDataSource;
  late FirstLaunchRepositoryImpl repository;

  setUp(() {
    mockDataSource = MockFirstLaunchLocalDataSource();
    repository = FirstLaunchRepositoryImpl(mockDataSource);
  });

  group('FirstLaunchRepositoryImpl', () {
    group('isFirstLaunch', () {
      test('should return ApiSuccess(true) when data source returns true',
          () async {
        when(() => mockDataSource.isFirstLaunch())
            .thenAnswer((_) async => true);

        final result = await repository.isFirstLaunch();

        expect(result, const ApiSuccess(true));
      });

      test('should return ApiSuccess(false) when data source returns false',
          () async {
        when(() => mockDataSource.isFirstLaunch())
            .thenAnswer((_) async => false);

        final result = await repository.isFirstLaunch();

        expect(result, const ApiSuccess(false));
      });

      test('should return ApiFailure(CacheFailure) when data source throws',
          () async {
        when(() => mockDataSource.isFirstLaunch())
            .thenThrow(const CacheException('disk error'));

        final result = await repository.isFirstLaunch();

        expect(result, const ApiFailure<bool>(CacheFailure()));
      });
    });

    group('markFirstLaunchDone', () {
      test('should return ApiSuccess when data source succeeds', () async {
        when(() => mockDataSource.markFirstLaunchDone())
            .thenAnswer((_) async {});

        final result = await repository.markFirstLaunchDone();

        expect(result, isA<ApiSuccess<void>>());
      });

      test('should return ApiFailure(CacheFailure) when data source throws',
          () async {
        when(() => mockDataSource.markFirstLaunchDone())
            .thenThrow(const CacheException('disk error'));

        final result = await repository.markFirstLaunchDone();

        expect(result, const ApiFailure<void>(CacheFailure()));
      });
    });
  });
}
