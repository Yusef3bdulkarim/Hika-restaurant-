import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/exceptions.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/cart/data/data_sources/cart_local_data_source.dart';
import 'package:hika_app/features/cart/data/models/cart_model.dart';
import 'package:hika_app/features/cart/data/repositories/cart_repository_impl.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:mocktail/mocktail.dart';

class _MockCartLocalDataSource extends Mock implements CartLocalDataSource {}

void main() {
  late _MockCartLocalDataSource dataSource;
  late CartRepositoryImpl repository;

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

  Map<String, dynamic> lineJson({String type = 'item', int qty = 1}) => {
    'type': type,
    'itemId': 'margherita',
    'name': 'بيتزا مارجريتا',
    'addonIds': <String>[],
    'flavors': <String, int>{},
    'qty': qty,
    'unitPrice': 130,
  };

  setUp(() {
    dataSource = _MockCartLocalDataSource();
    repository = CartRepositoryImpl(dataSource);
  });

  group('CartRepositoryImpl', () {
    group('load', () {
      test('should return the empty cart when nothing is stored', () async {
        // Arrange
        when(() => dataSource.read('u1')).thenAnswer((_) async => null);

        // Act
        final result = await repository.load('u1');

        // Assert
        expect(result, const ApiSuccess(Cart.empty));
      });

      test('should return the stored cart when it is valid', () async {
        // Arrange
        when(() => dataSource.read('u1'))
            .thenAnswer((_) async => cartToJson(cart));

        // Act
        final result = await repository.load('u1');

        // Assert
        expect(result, ApiSuccess(cart));
        verifyNever(() => dataSource.remove(any()));
      });

      for (final (reason, stored) in [
        ('a required field is missing', <String, dynamic>{}),
        (
          'a line type is unknown',
          {
            'lines': [lineJson(type: 'drink')],
          },
        ),
        (
          'a line qty is 0',
          {
            'lines': [lineJson(qty: 0)],
          },
        ),
        ('the value is not a map', 'cart'),
      ]) {
        test(
          'should remove it and return the empty cart when $reason',
          () async {
            // Arrange
            when(() => dataSource.read('u1')).thenAnswer((_) async => stored);
            when(() => dataSource.remove('u1')).thenAnswer((_) async {});

            // Act
            final result = await repository.load('u1');

            // Assert
            expect(result, const ApiSuccess(Cart.empty));
            verify(() => dataSource.remove('u1')).called(1);
          },
        );
      }

      test(
        'should still return the empty cart when removing a bad cart fails',
        () async {
          // Arrange
          when(() => dataSource.read('u1'))
              .thenAnswer((_) async => <String, dynamic>{});
          when(() => dataSource.remove('u1'))
              .thenThrow(const CacheException('disk error'));

          // Act
          final result = await repository.load('u1');

          // Assert
          expect(result, const ApiSuccess(Cart.empty));
        },
      );

      test('should return CacheFailure when the read fails', () async {
        // Arrange
        when(() => dataSource.read('u1'))
            .thenThrow(const CacheException('disk error'));

        // Act
        final result = await repository.load('u1');

        // Assert
        expect(result, const ApiFailure<Cart>(CacheFailure()));
        verifyNever(() => dataSource.remove(any()));
      });
    });

    group('save', () {
      test('should write the cart json for the uid when saved', () async {
        // Arrange
        when(() => dataSource.write('u1', cartToJson(cart)))
            .thenAnswer((_) async {});

        // Act
        final result = await repository.save('u1', cart);

        // Assert
        expect(result, const ApiSuccess<void>(null));
        verify(() => dataSource.write('u1', cartToJson(cart))).called(1);
      });

      test('should return CacheFailure when the write fails', () async {
        // Arrange
        when(() => dataSource.write('u1', cartToJson(cart)))
            .thenThrow(const CacheException('disk error'));

        // Act
        final result = await repository.save('u1', cart);

        // Assert
        expect(result, const ApiFailure<void>(CacheFailure()));
      });
    });
  });
}
