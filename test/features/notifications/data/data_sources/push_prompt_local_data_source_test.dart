import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/exceptions.dart';
import 'package:hika_app/core/storage/local_storage.dart';
import 'package:hika_app/features/notifications/data/data_sources/push_prompt_local_data_source.dart';
import 'package:mocktail/mocktail.dart';

class _MockLocalStorage extends Mock implements LocalStorage {}

void main() {
  late _MockLocalStorage storage;
  late PushPromptLocalDataSource dataSource;

  final json = <String, dynamic>{'times': 1, 'orderId': 'order-1'};

  setUp(() {
    storage = _MockLocalStorage();
    dataSource = PushPromptLocalDataSource(storage);
  });

  group('PushPromptLocalDataSource', () {
    group('read', () {
      test(
        'should return the value stored under push_prompt when read',
        () async {
          // Arrange
          when(() => storage.readJson('push_prompt'))
              .thenAnswer((_) async => json);

          // Act
          final result = await dataSource.read();

          // Assert
          expect(result, same(json));
        },
      );

      test('should return null when nothing is stored', () async {
        // Arrange
        when(() => storage.readJson('push_prompt'))
            .thenAnswer((_) async => null);

        // Act
        final result = await dataSource.read();

        // Assert
        expect(result, isNull);
      });

      test('should throw CacheException when storage read fails', () {
        // Arrange
        when(() => storage.readJson('push_prompt'))
            .thenAnswer((_) async => throw const CacheException('disk error'));

        // Act + Assert
        expect(dataSource.read(), throwsA(isA<CacheException>()));
      });
    });

    group('write', () {
      test('should write the json under push_prompt when written', () async {
        // Arrange
        when(() => storage.writeJson('push_prompt', json))
            .thenAnswer((_) async {});

        // Act
        await dataSource.write(json);

        // Assert
        verify(() => storage.writeJson('push_prompt', json)).called(1);
      });

      test('should throw CacheException when storage write fails', () {
        // Arrange
        when(() => storage.writeJson('push_prompt', json))
            .thenAnswer((_) async => throw const CacheException('disk error'));

        // Act + Assert
        expect(dataSource.write(json), throwsA(isA<CacheException>()));
      });
    });
  });
}
