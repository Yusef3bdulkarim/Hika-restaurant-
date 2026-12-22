import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/exceptions.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/cart/data/models/cart_model.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/checkout/data/data_sources/sent_order_local_data_source.dart';
import 'package:hika_app/features/checkout/data/models/sent_order_model.dart';
import 'package:hika_app/features/checkout/data/repositories/sent_order_repository_impl.dart';
import 'package:hika_app/features/checkout/domain/entities/sent_order.dart';
import 'package:mocktail/mocktail.dart';

class _MockSentOrderLocalDataSource extends Mock
    implements SentOrderLocalDataSource {}

void main() {
  late _MockSentOrderLocalDataSource dataSource;
  late SentOrderRepositoryImpl repository;

  final cart = Cart(
    lines: [
      ItemLine(
        itemId: 'margherita',
        name: 'بيتزا مارجريتا',
        qty: 2,
        unitPrice: 130,
      ),
    ],
    promoCode: 'HIKA20',
  );
  final sent = SentOrder(id: 'order-1', cart: cart);

  setUp(() {
    dataSource = _MockSentOrderLocalDataSource();
    repository = SentOrderRepositoryImpl(dataSource);
  });

  group('SentOrderRepositoryImpl', () {
    group('load', () {
      test('should return null when nothing is stored', () async {
        // Arrange
        when(() => dataSource.read('u1')).thenAnswer((_) async => null);

        // Act
        final result = await repository.load('u1');

        // Assert
        expect(result, const ApiSuccess<SentOrder?>(null));
        verifyNever(() => dataSource.remove(any()));
      });

      test('should return the stored sent order when it is valid', () async {
        // Arrange
        when(() => dataSource.read('u1'))
            .thenAnswer((_) async => sentOrderToJson(sent));

        // Act
        final result = await repository.load('u1');

        // Assert
        expect(result, ApiSuccess<SentOrder?>(sent));
        verifyNever(() => dataSource.remove(any()));
      });

      for (final (reason, stored) in [
        ('the id is missing', <String, dynamic>{'cart': cartToJson(cart)}),
        ('the id is empty', {'id': '', 'cart': cartToJson(cart)}),
        ('the cart is missing', {'id': 'order-1'}),
        (
          'a cart line type is unknown',
          {
            'id': 'order-1',
            'cart': {
              'lines': [
                {'type': 'drink'},
              ],
            },
          },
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
          expect(result, const ApiSuccess<SentOrder?>(null));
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
          expect(result, const ApiSuccess<SentOrder?>(null));
        },
      );

      test('should return CacheFailure when the read fails', () async {
        // Arrange
        when(() => dataSource.read('u1'))
            .thenThrow(const CacheException('disk error'));

        // Act
        final result = await repository.load('u1');

        // Assert
        expect(result, const ApiFailure<SentOrder?>(CacheFailure()));
        verifyNever(() => dataSource.remove(any()));
      });
    });

    group('save', () {
      test('should write the sent order json for the uid when saved', () async {
        // Arrange
        when(() => dataSource.write('u1', sentOrderToJson(sent)))
            .thenAnswer((_) async {});

        // Act
        final result = await repository.save('u1', sent);

        // Assert
        expect(result, const ApiSuccess<void>(null));
        verify(() => dataSource.write('u1', sentOrderToJson(sent))).called(1);
      });

      test('should return CacheFailure when the write fails', () async {
        // Arrange
        when(() => dataSource.write('u1', sentOrderToJson(sent)))
            .thenThrow(const CacheException('disk error'));

        // Act
        final result = await repository.save('u1', sent);

        // Assert
        expect(result, const ApiFailure<void>(CacheFailure()));
      });
    });

    group('remove', () {
      test('should remove the sent order of the uid when removed', () async {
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
}
