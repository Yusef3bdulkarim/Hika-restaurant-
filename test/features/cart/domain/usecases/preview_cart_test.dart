import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/cart/domain/repositories/cart_pricing_repository.dart';
import 'package:hika_app/features/cart/domain/usecases/preview_cart.dart';
import 'package:mocktail/mocktail.dart';

class _MockCartPricingRepository extends Mock
    implements CartPricingRepository {}

void main() {
  late _MockCartPricingRepository mockRepository;
  late PreviewCart useCase;

  final line = ItemLine(
    itemId: 'feteer-cheese',
    name: 'فطير جبنة',
    qty: 2,
    unitPrice: 90,
  );
  final cart = Cart(lines: [line]);

  setUp(() {
    mockRepository = _MockCartPricingRepository();
    useCase = PreviewCart(mockRepository);
  });

  group('PreviewCart', () {
    test('should return the preview when the repository prices it', () async {
      // Arrange
      final preview = CartPreview(
        lines: {line.key: const LineOk(unitPrice: 90)},
        subtotal: 180,
        code: null,
        codeRule: null,
        freeDelivery: null,
        balance: null,
        points: null,
        earn: null,
        deliveryFee: null,
        delivery: null,
        savings: 0,
        total: 180,
      );
      when(
        () => mockRepository.preview(
          uid: 'uid-1',
          cart: cart,
          useBalance: true,
          areaId: 'city-c',
        ),
      ).thenAnswer((_) async => ApiSuccess(preview));

      // Act
      final result = await useCase((
        uid: 'uid-1',
        cart: cart,
        useBalance: true,
        areaId: 'city-c',
      ));

      // Assert
      expect(result, ApiSuccess(preview));
    });

    test('should pass the failure through when the repository fails', () async {
      // Arrange
      when(
        () => mockRepository.preview(
          uid: 'uid-1',
          cart: cart,
          useBalance: false,
          areaId: null,
        ),
      ).thenAnswer((_) async => const ApiFailure(NetworkFailure()));

      // Act
      final result = await useCase((
        uid: 'uid-1',
        cart: cart,
        useBalance: false,
        areaId: null,
      ));

      // Assert
      expect(result, const ApiFailure<CartPreview>(NetworkFailure()));
    });

    test(
      'should throw without calling the repository when the cart is empty',
      () async {
        // Act
        final call = useCase((
          uid: 'uid-1',
          cart: Cart.empty,
          useBalance: false,
          areaId: null,
        ));

        // Assert
        await expectLater(call, throwsArgumentError);
        verifyZeroInteractions(mockRepository);
      },
    );
  });
}
