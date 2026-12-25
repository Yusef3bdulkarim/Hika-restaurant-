import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/exceptions.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/storage/local_storage.dart';
import 'package:hika_app/features/notifications/data/data_sources/push_prompt_local_data_source.dart';
import 'package:hika_app/features/notifications/data/repositories/push_prompt_repository_impl.dart';
import 'package:hika_app/features/notifications/domain/entities/push_prompt.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _MockPushPromptLocalDataSource extends Mock
    implements PushPromptLocalDataSource {}

void main() {
  const prompt = PushPrompt(times: 1, lastOrderId: 'order-1');
  const json = <String, dynamic>{'times': 1, 'orderId': 'order-1'};

  group('PushPromptRepositoryImpl', () {
    late _MockPushPromptLocalDataSource dataSource;
    late PushPromptRepositoryImpl repository;

    setUp(() {
      dataSource = _MockPushPromptLocalDataSource();
      repository = PushPromptRepositoryImpl(dataSource);
    });

    group('load', () {
      test('should return null when nothing is stored', () async {
        // Arrange
        when(() => dataSource.read()).thenAnswer((_) async => null);

        // Act
        final result = await repository.load();

        // Assert
        expect(result, const ApiSuccess<PushPrompt?>(null));
      });

      test('should return the stored count when it is valid', () async {
        // Arrange
        when(() => dataSource.read()).thenAnswer((_) async => json);

        // Act
        final result = await repository.load();

        // Assert
        expect(result, const ApiSuccess<PushPrompt?>(prompt));
      });

      test('should return CacheFailure when the read fails', () async {
        // Arrange
        when(() => dataSource.read())
            .thenAnswer((_) async => throw const CacheException('disk error'));

        // Act
        final result = await repository.load();

        // Assert
        expect(result, const ApiFailure<PushPrompt?>(CacheFailure()));
      });
    });

    group('save', () {
      test('should write the count when saved', () async {
        // Arrange
        when(() => dataSource.write(json)).thenAnswer((_) async {});

        // Act
        final result = await repository.save(prompt);

        // Assert
        expect(result, const ApiSuccess<void>(null));
        verify(() => dataSource.write(json)).called(1);
      });

      test('should return CacheFailure when the write fails', () async {
        // Arrange
        when(() => dataSource.write(json))
            .thenAnswer((_) async => throw const CacheException('disk error'));

        // Act
        final result = await repository.save(prompt);

        // Assert
        expect(result, const ApiFailure<void>(CacheFailure()));
      });
    });
  });

  group('PushPromptRepositoryImpl with the phone storage', () {
    late SharedPreferencesAsync prefs;
    late PushPromptRepositoryImpl repository;

    setUp(() {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      prefs = SharedPreferencesAsync();
      repository = PushPromptRepositoryImpl(
        PushPromptLocalDataSource(LocalStorage(prefs)),
      );
    });

    test('should give the last count back when saved twice', () async {
      // Arrange
      const second = PushPrompt(times: 2, lastOrderId: 'order-2');
      await repository.save(prompt);
      await repository.save(second);

      // Act
      final result = await repository.load();

      // Assert
      expect(result, const ApiSuccess<PushPrompt?>(second));
    });

    for (final (reason, stored) in [
      ('the value is not JSON', '{times'),
      ('the value is not a map', '"order-1"'),
      ('the times are missing', '{"orderId":"order-1"}'),
      ('the times are 0', '{"times":0,"orderId":"order-1"}'),
      ('the times are a text', '{"times":"1","orderId":"order-1"}'),
      ('the order id is missing', '{"times":1}'),
      ('the order id is empty', '{"times":1,"orderId":""}'),
    ]) {
      test('should return CacheFailure and keep it when $reason', () async {
        // Arrange
        await prefs.setString('push_prompt', stored);

        // Act
        final result = await repository.load();

        // Assert
        expect(result, const ApiFailure<PushPrompt?>(CacheFailure()));
        expect(await prefs.getString('push_prompt'), stored);
      });
    }
  });
}
