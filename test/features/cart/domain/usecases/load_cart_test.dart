import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/repositories/cart_repository.dart';
import 'package:hika_app/features/cart/domain/usecases/load_cart.dart';
import 'package:mocktail/mocktail.dart';

class _MockCartRepository extends Mock implements CartRepository {}

void main() {
  late _MockCartRepository mockRepository;
  late LoadCart useCase;

  setUp(() {
    mockRepository = _MockCartRepository();
    useCase = LoadCart(mockRepository);
  });

  group('LoadCart', () {
    test('should return the saved cart when the repository loads it', () async {
      // Arrange
      final cart = Cart(
        lines: [
          ItemLine(
            itemId: 'feteer-cheese',
            name: 'فطير جبنة',
            qty: 2,
            unitPrice: 90,
          ),
        ],
      );
      when(() => mockRepository.load('uid-1'))
          .thenAnswer((_) async => ApiSuccess(cart));

      // Act
      final result = await useCase('uid-1');

      // Assert
      expect(result, ApiSuccess(cart));
      verify(() => mockRepository.load('uid-1')).called(1);
    });

    test('should pass the failure through when the repository fails', () async {
      // Arrange
      when(() => mockRepository.load('uid-1'))
          .thenAnswer((_) async => const ApiFailure(CacheFailure()));

      // Act
      final result = await useCase('uid-1');

      // Assert
      expect(result, const ApiFailure<Cart>(CacheFailure()));
    });
  });
}
