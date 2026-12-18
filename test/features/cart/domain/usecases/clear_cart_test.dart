import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/repositories/cart_repository.dart';
import 'package:hika_app/features/cart/domain/usecases/clear_cart.dart';
import 'package:mocktail/mocktail.dart';

class _MockCartRepository extends Mock implements CartRepository {}

void main() {
  late _MockCartRepository mockRepository;
  late ClearCart useCase;

  final line = ItemLine(
    itemId: 'feteer-cheese',
    name: 'فطير جبنة',
    qty: 2,
    unitPrice: 90,
  );

  setUp(() {
    mockRepository = _MockCartRepository();
    useCase = ClearCart(mockRepository);
  });

  group('ClearCart', () {
    test(
      'should save the empty cart and return it when the save works',
      () async {
        // Arrange
        when(() => mockRepository.save('uid-1', Cart.empty))
            .thenAnswer((_) async => const ApiSuccess(null));

        // Act
        final result = await useCase((uid: 'uid-1', cart: Cart(lines: [line])));

        // Assert
        expect(result, const ApiSuccess(Cart.empty));
        verify(() => mockRepository.save('uid-1', Cart.empty)).called(1);
      },
    );

    test('should keep the promo code when the cart has one', () async {
      // Arrange
      final expected = Cart(promoCode: 'HIKA20');
      when(() => mockRepository.save('uid-1', expected))
          .thenAnswer((_) async => const ApiSuccess(null));

      // Act
      final result = await useCase((
        uid: 'uid-1',
        cart: Cart(lines: [line], promoCode: 'HIKA20'),
      ));

      // Assert
      expect(result, ApiSuccess(expected));
    });

    test('should pass the failure through when the save fails', () async {
      // Arrange
      when(() => mockRepository.save('uid-1', Cart.empty))
          .thenAnswer((_) async => const ApiFailure(CacheFailure()));

      // Act
      final result = await useCase((uid: 'uid-1', cart: Cart(lines: [line])));

      // Assert
      expect(result, const ApiFailure<Cart>(CacheFailure()));
    });
  });
}
