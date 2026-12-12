import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/repositories/cart_repository.dart';
import 'package:hika_app/features/cart/domain/usecases/add_to_cart.dart';
import 'package:mocktail/mocktail.dart';

class _MockCartRepository extends Mock implements CartRepository {}

void main() {
  late _MockCartRepository mockRepository;
  late AddToCart useCase;

  ItemLine line({int qty = 1}) => ItemLine(
    itemId: 'feteer-cheese',
    name: 'فطير جبنة',
    qty: qty,
    unitPrice: 90,
  );

  setUp(() {
    mockRepository = _MockCartRepository();
    useCase = AddToCart(mockRepository);
  });

  group('AddToCart', () {
    test(
      'should save the new cart and return it when the save works',
      () async {
        // Arrange
        final expected = Cart(lines: [line(qty: 2)]);
        when(() => mockRepository.save('uid-1', expected))
            .thenAnswer((_) async => const ApiSuccess(null));

        // Act
        final result = await useCase((
          uid: 'uid-1',
          cart: Cart.empty,
          line: line(qty: 2),
        ));

        // Assert
        expect(result, ApiSuccess<CartAdd>((cart: expected, capped: false)));
        verify(() => mockRepository.save('uid-1', expected)).called(1);
      },
    );

    test(
      'should return capped true when the merged quantity passes the max',
      () async {
        // Arrange
        final expected = Cart(lines: [line(qty: maxLineQty)]);
        when(() => mockRepository.save('uid-1', expected))
            .thenAnswer((_) async => const ApiSuccess(null));

        // Act
        final result = await useCase((
          uid: 'uid-1',
          cart: Cart(lines: [line(qty: 18)]),
          line: line(qty: 5),
        ));

        // Assert
        expect(result, ApiSuccess<CartAdd>((cart: expected, capped: true)));
      },
    );

    test('should pass the failure through when the save fails', () async {
      // Arrange
      when(() => mockRepository.save('uid-1', Cart(lines: [line()])))
          .thenAnswer((_) async => const ApiFailure(CacheFailure()));

      // Act
      final result = await useCase((
        uid: 'uid-1',
        cart: Cart.empty,
        line: line(),
      ));

      // Assert
      expect(result, const ApiFailure<CartAdd>(CacheFailure()));
    });
  });
}
