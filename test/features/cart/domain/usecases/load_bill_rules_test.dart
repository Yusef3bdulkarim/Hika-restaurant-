import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/cart/domain/repositories/cart_pricing_repository.dart';
import 'package:hika_app/features/cart/domain/usecases/load_bill_rules.dart';
import 'package:mocktail/mocktail.dart';

class _MockCartPricingRepository extends Mock
    implements CartPricingRepository {}

void main() {
  late _MockCartPricingRepository mockRepository;
  late LoadBillRules useCase;

  setUp(() {
    mockRepository = _MockCartPricingRepository();
    useCase = LoadBillRules(mockRepository);
  });

  group('LoadBillRules', () {
    test('should return the kept answer when there is one', () async {
      // Arrange
      final kept = PricedCart(
        cart: Cart(
          lines: [
            ItemLine(itemId: 'i1', name: 'بيتزا', qty: 1, unitPrice: 100),
          ],
        ),
        useBalance: false,
        areaId: 'a1',
        preview: CartPreview(
          lines: const {},
          subtotal: 100,
          code: null,
          codeRule: null,
          freeDelivery: null,
          balance: null,
          points: null,
          earn: null,
          deliveryFee: 25,
          delivery: const DeliveryPriced(areaId: 'a1', fee: 25, isFree: false),
          savings: 0,
          total: 125,
        ),
      );
      when(() => mockRepository.lastPreview('uid-1'))
          .thenAnswer((_) async => ApiSuccess(kept));

      // Act
      final result = await useCase('uid-1');

      // Assert
      expect(result, ApiSuccess<PricedCart?>(kept));
    });

    test('should return nothing when none is kept', () async {
      // Arrange
      when(() => mockRepository.lastPreview('uid-1'))
          .thenAnswer((_) async => const ApiSuccess(null));

      // Act
      final result = await useCase('uid-1');

      // Assert
      expect(result, const ApiSuccess<PricedCart?>(null));
    });

    test('should return nothing when the read fails', () async {
      // Arrange
      when(() => mockRepository.lastPreview('uid-1'))
          .thenAnswer((_) async => const ApiFailure(CacheFailure()));

      // Act
      final result = await useCase('uid-1');

      // Assert
      expect(result, const ApiSuccess<PricedCart?>(null));
    });
  });
}
