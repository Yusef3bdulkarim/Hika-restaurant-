import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/repositories/cart_repository.dart';
import 'package:hika_app/features/cart/domain/usecases/accept_line_prices.dart';
import 'package:mocktail/mocktail.dart';

class _MockCartRepository extends Mock implements CartRepository {}

void main() {
  late _MockCartRepository mockRepository;
  late AcceptLinePrices useCase;

  ItemLine line({int qty = 1, int unitPrice = 90}) => ItemLine(
    itemId: 'feteer-cheese',
    name: 'فطير جبنة',
    qty: qty,
    unitPrice: unitPrice,
  );

  setUp(() {
    mockRepository = _MockCartRepository();
    useCase = AcceptLinePrices(mockRepository);
  });

  group('AcceptLinePrices', () {
    test(
      'should save the new cart and return it when the save works',
      () async {
        // Arrange
        final expected = Cart(
          lines: [line(qty: 2, unitPrice: 100)],
          promoCode: 'HIKA20',
        );
        when(() => mockRepository.save('uid-1', expected))
            .thenAnswer((_) async => const ApiSuccess(null));

        // Act
        final result = await useCase((
          uid: 'uid-1',
          cart: Cart(lines: [line(qty: 2)], promoCode: 'HIKA20'),
          prices: {line().key: 100},
        ));

        // Assert
        expect(result, ApiSuccess(expected));
        verify(() => mockRepository.save('uid-1', expected)).called(1);
      },
    );

    test('should pass the failure through when the save fails', () async {
      // Arrange
      final expected = Cart(lines: [line(unitPrice: 100)]);
      when(() => mockRepository.save('uid-1', expected))
          .thenAnswer((_) async => const ApiFailure(CacheFailure()));

      // Act
      final result = await useCase((
        uid: 'uid-1',
        cart: Cart(lines: [line()]),
        prices: {line().key: 100},
      ));

      // Assert
      expect(result, const ApiFailure<Cart>(CacheFailure()));
    });
  });
}
