import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/app_config/data/data_sources/app_config_remote_data_source.dart';
import 'package:hika_app/features/app_config/data/repositories/app_config_repository_impl.dart';
import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
import 'package:mocktail/mocktail.dart';

class _MockDataSource extends Mock implements AppConfigRemoteDataSource {}

void main() {
  late _MockDataSource mockDataSource;
  late AppConfigRepositoryImpl repository;

  setUp(() {
    mockDataSource = _MockDataSource();
    repository = AppConfigRepositoryImpl(mockDataSource);
  });

  const configJson = <String, dynamic>{
    'minSupportedVersion': '1.0.0',
    'latestVersion': '1.2.0',
    'isUnderMaintenance': false,
  };

  final expectedConfig = AppConfig.fromJson(configJson);

  group('getAppConfig', () {
    test('should return AppConfig when data source succeeds', () async {
      when(() => mockDataSource.getAppConfig())
          .thenAnswer((_) async => configJson);

      final result = await repository.getAppConfig();

      expect(result, ApiSuccess(expectedConfig));
      verify(() => mockDataSource.getAppConfig()).called(1);
    });

    test('should return ServerFailure when data source throws ServerFailure',
        () async {
      when(() => mockDataSource.getAppConfig())
          .thenThrow(const ServerFailure());

      final result = await repository.getAppConfig();

      expect(result, isA<ApiFailure<AppConfig>>());
      final failure = (result as ApiFailure<AppConfig>).failure;
      expect(failure, isA<ServerFailure>());
    });

    test('should return mapped failure when data source throws FirebaseException',
        () async {
      when(() => mockDataSource.getAppConfig()).thenThrow(
        FirebaseException(plugin: 'firestore', code: 'unavailable'),
      );

      final result = await repository.getAppConfig();

      expect(result, isA<ApiFailure<AppConfig>>());
      final failure = (result as ApiFailure<AppConfig>).failure;
      expect(failure, isA<NetworkFailure>());
    });

    test('should return ServerFailure when data source throws unknown exception',
        () async {
      when(() => mockDataSource.getAppConfig()).thenThrow(Exception('unknown'));

      final result = await repository.getAppConfig();

      expect(result, isA<ApiFailure<AppConfig>>());
      final failure = (result as ApiFailure<AppConfig>).failure;
      expect(failure, isA<ServerFailure>());
    });

    test('should return ServerFailure when fromJson throws TypeError',
        () async {
      when(() => mockDataSource.getAppConfig()).thenAnswer(
        (_) async => <String, dynamic>{'isUnderMaintenance': 'not a bool'},
      );

      final result = await repository.getAppConfig();

      expect(result, isA<ApiFailure<AppConfig>>());
      final failure = (result as ApiFailure<AppConfig>).failure;
      expect(failure, isA<ServerFailure>());
    });

    test('should return ServerFailure when a version is malformed', () async {
      when(() => mockDataSource.getAppConfig()).thenAnswer(
        (_) async => {...configJson, 'latestVersion': '1.2.0-beta'},
      );

      final result = await repository.getAppConfig();

      expect(result, isA<ApiFailure<AppConfig>>());
      final failure = (result as ApiFailure<AppConfig>).failure;
      expect(failure, isA<ServerFailure>());
    });
  });
}
