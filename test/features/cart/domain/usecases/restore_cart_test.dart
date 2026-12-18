import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/repositories/cart_repository.dart';
import 'package:hika_app/features/cart/domain/usecases/restore_cart.dart';
import 'package:mocktail/mocktail.dart';

class _MockCartRepository extends Mock implements CartRepository {}

void main() {
  late _MockCartRepository mockRepository;
  late RestoreCart useCase;

  ItemLine line(String itemId) =>
      ItemLine(itemId: itemId, name: 'فطير جبنة', qty: 2, unitPrice: 90);

  setUp(() {
    mockRepository = _MockCartRepository();
    useCase = RestoreCart(mockRepository);
  });

  group('RestoreCart', () {
    test(
      'should save the lines with the current code when the cart is empty',
      () async {
        // Arrange
        final lines = [line('feteer-cheese'), line('feteer-mix')];
        final expected = Cart(lines: lines, promoCode: 'HIKA20');
        when(() => mockRepository.save('uid-1', expected))
            .thenAnswer((_) async => const ApiSuccess(null));

        // Act
        final result = await useCase((
          uid: 'uid-1',
          cart: Cart(promoCode: 'HIKA20'),
          lines: lines,
        ));

        // Assert
        expect(result, ApiSuccess(expected));
        verify(() => mockRepository.save('uid-1', expected)).called(1);
      },
    );

    test(
      'should return the same cart without a save when the cart has lines',
      () async {
        // Arrange
        final cart = Cart(lines: [line('feteer-mix')]);

        // Act
        final result = await useCase((
          uid: 'uid-1',
          cart: cart,
          lines: [line('feteer-cheese')],
        ));

        // Assert
        expect(result, ApiSuccess(cart));
        verifyZeroInteractions(mockRepository);
      },
    );

    test('should pass the failure through when the save fails', () async {
      // Arrange
      final lines = [line('feteer-cheese')];
      when(() => mockRepository.save('uid-1', Cart(lines: lines)))
          .thenAnswer((_) async => const ApiFailure(CacheFailure()));

      // Act
      final result = await useCase((
        uid: 'uid-1',
        cart: Cart.empty,
        lines: lines,
      ));

      // Assert
      expect(result, const ApiFailure<Cart>(CacheFailure()));
    });
  });
}
