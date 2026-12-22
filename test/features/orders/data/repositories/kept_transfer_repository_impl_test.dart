import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/exceptions.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/storage/local_storage.dart';
import 'package:hika_app/features/orders/data/data_sources/kept_transfer_local_data_source.dart';
import 'package:hika_app/features/orders/data/models/kept_transfer_model.dart';
import 'package:hika_app/features/orders/data/repositories/kept_transfer_repository_impl.dart';
import 'package:hika_app/features/orders/domain/entities/kept_transfer.dart';
import 'package:hika_app/features/orders/domain/entities/receipt.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _MockKeptTransferLocalDataSource extends Mock
    implements KeptTransferLocalDataSource {}

void main() {
  const kept = KeptTransfer(
    orderId: 'order-1',
    picture: ReceiptPicture(
      path: '/data/cache/receipt.jpg',
      type: ReceiptType.jpeg,
    ),
    file: 'order-1/receipt-2.jpg',
    sender: '01012345678',
  );

  group('KeptTransferRepositoryImpl', () {
    late _MockKeptTransferLocalDataSource dataSource;
    late KeptTransferRepositoryImpl repository;

    setUp(() {
      dataSource = _MockKeptTransferLocalDataSource();
      repository = KeptTransferRepositoryImpl(dataSource);
    });

    group('load', () {
      test('should return null when nothing is stored', () async {
        // Arrange
        when(() => dataSource.read('u1')).thenAnswer((_) async => null);

        // Act
        final result = await repository.load('u1');

        // Assert
        expect(result, const ApiSuccess<KeptTransfer?>(null));
        verifyNever(() => dataSource.remove(any()));
      });

      test('should return the stored transfer when it is valid', () async {
        // Arrange
        when(() => dataSource.read('u1'))
            .thenAnswer((_) async => keptTransferToJson(kept));

        // Act
        final result = await repository.load('u1');

        // Assert
        expect(result, const ApiSuccess<KeptTransfer?>(kept));
        verifyNever(() => dataSource.remove(any()));
      });

      for (final (reason, stored) in [
        (
          'the order id is missing',
          <String, dynamic>{'picture': null, 'file': null, 'sender': ''},
        ),
        (
          'the order id is empty',
          {'orderId': '', 'picture': null, 'file': null, 'sender': ''},
        ),
        (
          'the picture type is unknown',
          {
            'orderId': 'order-1',
            'picture': {'path': '/data/cache/receipt.gif', 'type': 'gif'},
            'file': null,
            'sender': '',
          },
        ),
        (
          'the sender is null',
          {'orderId': 'order-1', 'picture': null, 'file': null, 'sender': null},
        ),
        ('the value is not a map', 'order-1'),
      ]) {
        test('should remove it and return null when $reason', () async {
          // Arrange
          when(() => dataSource.read('u1')).thenAnswer((_) async => stored);
          when(() => dataSource.remove('u1')).thenAnswer((_) async {});

          // Act
          final result = await repository.load('u1');

          // Assert
          expect(result, const ApiSuccess<KeptTransfer?>(null));
          verify(() => dataSource.remove('u1')).called(1);
        });
      }

      test(
        'should still return null when removing a bad value fails',
        () async {
          // Arrange
          when(() => dataSource.read('u1'))
              .thenAnswer((_) async => <String, dynamic>{});
          when(() => dataSource.remove('u1'))
              .thenThrow(const CacheException('disk error'));

          // Act
          final result = await repository.load('u1');

          // Assert
          expect(result, const ApiSuccess<KeptTransfer?>(null));
        },
      );

      test('should return CacheFailure when the read fails', () async {
        // Arrange
        when(() => dataSource.read('u1'))
            .thenThrow(const CacheException('disk error'));

        // Act
        final result = await repository.load('u1');

        // Assert
        expect(result, const ApiFailure<KeptTransfer?>(CacheFailure()));
        verifyNever(() => dataSource.remove(any()));
      });
    });

    group('save', () {
      test('should write the transfer json for the uid when saved', () async {
        // Arrange
        when(() => dataSource.write('u1', keptTransferToJson(kept)))
            .thenAnswer((_) async {});

        // Act
        final result = await repository.save('u1', kept);

        // Assert
        expect(result, const ApiSuccess<void>(null));
        verify(() => dataSource.write('u1', keptTransferToJson(kept)))
            .called(1);
      });

      test('should return CacheFailure when the write fails', () async {
        // Arrange
        when(() => dataSource.write('u1', keptTransferToJson(kept)))
            .thenThrow(const CacheException('disk error'));

        // Act
        final result = await repository.save('u1', kept);

        // Assert
        expect(result, const ApiFailure<void>(CacheFailure()));
      });
    });

    group('remove', () {
      test('should remove the transfer of the uid when removed', () async {
        // Arrange
        when(() => dataSource.remove('u1')).thenAnswer((_) async {});

        // Act
        final result = await repository.remove('u1');

        // Assert
        expect(result, const ApiSuccess<void>(null));
        verify(() => dataSource.remove('u1')).called(1);
      });

      test('should return CacheFailure when the remove fails', () async {
        // Arrange
        when(() => dataSource.remove('u1'))
            .thenThrow(const CacheException('disk error'));

        // Act
        final result = await repository.remove('u1');

        // Assert
        expect(result, const ApiFailure<void>(CacheFailure()));
      });
    });
  });

  group('KeptTransferRepositoryImpl with the phone storage', () {
    late KeptTransferRepositoryImpl repository;

    const other = KeptTransfer(
      orderId: 'order-2',
      picture: null,
      file: null,
      sender: '',
    );

    setUp(() {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      repository = KeptTransferRepositoryImpl(
        KeptTransferLocalDataSource(LocalStorage(SharedPreferencesAsync())),
      );
    });

    test('should give each account only its own transfer when two accounts '
        'saved one', () async {
      // Arrange
      await repository.save('u1', kept);
      await repository.save('u2', other);

      // Act
      final first = await repository.load('u1');
      final second = await repository.load('u2');

      // Assert
      expect(first, const ApiSuccess<KeptTransfer?>(kept));
      expect(second, const ApiSuccess<KeptTransfer?>(other));
    });

    test('should keep the other account transfer when one account removes '
        'its own', () async {
      // Arrange
      await repository.save('u1', kept);
      await repository.save('u2', other);

      // Act
      await repository.remove('u1');

      // Assert
      expect(
        await repository.load('u1'),
        const ApiSuccess<KeptTransfer?>(null),
      );
      expect(
        await repository.load('u2'),
        const ApiSuccess<KeptTransfer?>(other),
      );
    });
  });
}
