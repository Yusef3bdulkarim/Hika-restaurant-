import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/app_config/data/data_sources/app_config_remote_data_source.dart';
import 'package:hika_app/features/app_config/data/repositories/app_config_repository_impl.dart';
import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
import 'package:hika_app/features/app_config/domain/entities/branch.dart';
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

    test(
      'should return ServerFailure when data source throws ServerFailure',
      () async {
        when(() => mockDataSource.getAppConfig())
            .thenThrow(const ServerFailure());

        final result = await repository.getAppConfig();

        expect(result, isA<ApiFailure<AppConfig>>());
        final failure = (result as ApiFailure<AppConfig>).failure;
        expect(failure, isA<ServerFailure>());
      },
    );

    test(
      'should return mapped failure when data source throws FirebaseException',
      () async {
        when(() => mockDataSource.getAppConfig()).thenThrow(
          FirebaseException(plugin: 'firestore', code: 'unavailable'),
        );

        final result = await repository.getAppConfig();

        expect(result, isA<ApiFailure<AppConfig>>());
        final failure = (result as ApiFailure<AppConfig>).failure;
        expect(failure, isA<NetworkFailure>());
      },
    );

    test(
      'should return ServerFailure when data source throws unknown exception',
      () async {
        when(() => mockDataSource.getAppConfig())
            .thenThrow(Exception('unknown'));

        final result = await repository.getAppConfig();

        expect(result, isA<ApiFailure<AppConfig>>());
        final failure = (result as ApiFailure<AppConfig>).failure;
        expect(failure, isA<ServerFailure>());
      },
    );

    test(
      'should return ServerFailure when fromJson throws TypeError',
      () async {
        when(() => mockDataSource.getAppConfig()).thenAnswer(
          (_) async => <String, dynamic>{'isUnderMaintenance': 'not a bool'},
        );

        final result = await repository.getAppConfig();

        expect(result, isA<ApiFailure<AppConfig>>());
        final failure = (result as ApiFailure<AppConfig>).failure;
        expect(failure, isA<ServerFailure>());
      },
    );

    test('should return ServerFailure when a version is malformed', () async {
      when(
        () => mockDataSource.getAppConfig(),
      ).thenAnswer((_) async => {...configJson, 'latestVersion': '1.2.0-beta'});

      final result = await repository.getAppConfig();

      expect(result, isA<ApiFailure<AppConfig>>());
      final failure = (result as ApiFailure<AppConfig>).failure;
      expect(failure, isA<ServerFailure>());
    });

    group('maxAddresses', () {
      Future<ApiResult<AppConfig>> loadWith(Object? maxAddresses) {
        when(() => mockDataSource.getAppConfig()).thenAnswer(
          (_) async => {...configJson, 'maxAddresses': maxAddresses},
        );
        return repository.getAppConfig();
      }

      test(
        'should return the limit when it is a whole number from 1',
        () async {
          for (final limit in [1, 5]) {
            final result = await loadWith(limit);

            expect((result as ApiSuccess<AppConfig>).data.maxAddresses, limit);
          }
        },
      );

      test('should return no limit when it is absent', () async {
        when(() => mockDataSource.getAppConfig())
            .thenAnswer((_) async => configJson);

        final result = await repository.getAppConfig();

        expect((result as ApiSuccess<AppConfig>).data.maxAddresses, isNull);
      });

      test('should return no limit when it is null', () async {
        final result = await loadWith(null);

        expect((result as ApiSuccess<AppConfig>).data.maxAddresses, isNull);
      });

      for (final bad in <Object>[0, -1, 4.5, '5']) {
        test(
          'should return ServerFailure when it is ${bad.runtimeType} $bad',
          () async {
            final result = await loadWith(bad);

            expect(result, isA<ApiFailure<AppConfig>>());
            final failure = (result as ApiFailure<AppConfig>).failure;
            expect(failure, isA<ServerFailure>());
          },
        );
      }

      test(
        'should return a different config when only the limit differs',
        () async {
          final five = await loadWith(5);
          final six = await loadWith(6);

          expect(five, isNot(six));
        },
      );
    });

    group('branch', () {
      const branchJson = <String, dynamic>{
        'name': 'هيكا للبيتزا والفطير',
        'address': 'شارع المحطة بجوار مكتب البريد',
        'mapsUrl': 'https://www.google.com/maps/search/?api=1&query=27,29',
      };

      Future<ApiResult<AppConfig>> loadWith(Object? branch) {
        when(() => mockDataSource.getAppConfig())
            .thenAnswer((_) async => {...configJson, 'branch': branch});
        return repository.getAppConfig();
      }

      test('should return the branch when all three fields are set', () async {
        final result = await loadWith(branchJson);

        expect(
          (result as ApiSuccess<AppConfig>).data.branch,
          const Branch(
            name: 'هيكا للبيتزا والفطير',
            address: 'شارع المحطة بجوار مكتب البريد',
            mapsUrl: 'https://www.google.com/maps/search/?api=1&query=27,29',
          ),
        );
      });

      test('should return no branch when it is absent', () async {
        when(() => mockDataSource.getAppConfig())
            .thenAnswer((_) async => configJson);

        final result = await repository.getAppConfig();

        expect((result as ApiSuccess<AppConfig>).data.branch, isNull);
      });

      test('should return no branch when it is null', () async {
        final result = await loadWith(null);

        expect((result as ApiSuccess<AppConfig>).data.branch, isNull);
      });

      final badBranches = <String, Map<String, dynamic>>{
        'name is blank': {...branchJson, 'name': '  '},
        'address is blank': {...branchJson, 'address': ''},
        'mapsUrl is http': {
          ...branchJson,
          'mapsUrl': 'http://maps.google.com/?q=27,29',
        },
        'mapsUrl is not a URL': {...branchJson, 'mapsUrl': 'maps google'},
        'mapsUrl has no host': {...branchJson, 'mapsUrl': 'https:'},
        'name is missing': {...branchJson}..remove('name'),
        'address is missing': {...branchJson}..remove('address'),
        'mapsUrl is missing': {...branchJson}..remove('mapsUrl'),
        'name is not a string': {...branchJson, 'name': 3},
      };

      for (final entry in badBranches.entries) {
        test('should return ServerFailure when ${entry.key}', () async {
          final result = await loadWith(entry.value);

          expect(result, isA<ApiFailure<AppConfig>>());
          final failure = (result as ApiFailure<AppConfig>).failure;
          expect(failure, isA<ServerFailure>());
        });
      }

      test(
        'should return a different config when only the branch differs',
        () async {
          final withBranch = await loadWith(branchJson);
          final withoutBranch = await loadWith(null);

          expect(withBranch, isNot(withoutBranch));
        },
      );
    });
  });
}
