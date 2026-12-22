import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/repositories/cart_repository.dart';
import 'package:hika_app/features/cart/domain/usecases/empty_cart.dart';
import 'package:mocktail/mocktail.dart';

class _MockCartRepository extends Mock implements CartRepository {}

void main() {
  late _MockCartRepository mockRepository;
  late EmptyCart useCase;

  setUp(() {
    mockRepository = _MockCartRepository();
    useCase = EmptyCart(mockRepository);
  });

  group('EmptyCart', () {
    test('should save the empty cart with no code and return it when the save '
        'works', () async {
      // Arrange
      when(() => mockRepository.save('uid-1', Cart.empty))
          .thenAnswer((_) async => const ApiSuccess(null));

      // Act
      final result = await useCase('uid-1');

      // Assert
      expect(result, const ApiSuccess(Cart.empty));
      verify(() => mockRepository.save('uid-1', Cart.empty)).called(1);
    });

    test('should pass the failure through when the save fails', () async {
      // Arrange
      when(() => mockRepository.save('uid-1', Cart.empty))
          .thenAnswer((_) async => const ApiFailure(CacheFailure()));

      // Act
      final result = await useCase('uid-1');

      // Assert
      expect(result, const ApiFailure<Cart>(CacheFailure()));
    });
  });
}
