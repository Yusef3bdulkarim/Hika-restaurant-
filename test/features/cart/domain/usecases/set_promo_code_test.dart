import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/repositories/cart_repository.dart';
import 'package:hika_app/features/cart/domain/usecases/set_promo_code.dart';
import 'package:mocktail/mocktail.dart';

class _MockCartRepository extends Mock implements CartRepository {}

void main() {
  late _MockCartRepository mockRepository;
  late SetPromoCode useCase;

  setUp(() {
    mockRepository = _MockCartRepository();
    useCase = SetPromoCode(mockRepository);
  });

  group('SetPromoCode', () {
    test(
      'should save the new cart and return it when the save works',
      () async {
        // Arrange
        final expected = Cart(promoCode: 'HIKA20');
        when(() => mockRepository.save('uid-1', expected))
            .thenAnswer((_) async => const ApiSuccess(null));

        // Act
        final result = await useCase((
          uid: 'uid-1',
          cart: Cart.empty,
          code: ' HIKA20 ',
        ));

        // Assert
        expect(result, ApiSuccess(expected));
        verify(() => mockRepository.save('uid-1', expected)).called(1);
      },
    );

    test('should pass the failure through when the save fails', () async {
      // Arrange
      when(() => mockRepository.save('uid-1', Cart(promoCode: 'HIKA20')))
          .thenAnswer((_) async => const ApiFailure(CacheFailure()));

      // Act
      final result = await useCase((
        uid: 'uid-1',
        cart: Cart.empty,
        code: 'HIKA20',
      ));

      // Assert
      expect(result, const ApiFailure<Cart>(CacheFailure()));
    });
  });
}
