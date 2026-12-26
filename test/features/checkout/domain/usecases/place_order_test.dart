import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/checkout/domain/entities/order_request.dart';
import 'package:hika_app/features/checkout/domain/entities/place_order_result.dart';
import 'package:hika_app/features/checkout/domain/entities/sent_order.dart';
import 'package:hika_app/features/checkout/domain/repositories/checkout_repository.dart';
import 'package:hika_app/features/checkout/domain/repositories/sent_order_repository.dart';
import 'package:hika_app/features/checkout/domain/usecases/place_order.dart';
import 'package:hika_app/features/orders/domain/entities/order.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';
import 'package:mocktail/mocktail.dart';

class _MockCheckoutRepository extends Mock implements CheckoutRepository {}

class _MockSentOrderRepository extends Mock implements SentOrderRepository {}

void main() {
  late _MockCheckoutRepository mockCheckout;
  late _MockSentOrderRepository mockSentOrder;
  late PlaceOrder useCase;

  final pizza = ItemLine(
    itemId: 'pizza-sausage',
    name: 'بيتزا السجق',
    qty: 1,
    unitPrice: 170,
  );
  final cart = Cart(lines: [pizza], promoCode: 'HIKA20');
  final request = OrderRequest(
    id: 'order-1',
    lines: [pizza],
    promoCode: null,
    useBalance: false,
    method: CheckoutMethod.pickup,
    addressId: null,
    time: const AsapChoice(),
    phone: '01012345678',
    payment: PaymentMethod.cash,
    seen: const SeenBill(discount: 0, deliveryFee: null, balance: 0),
  );
  final sent = SentOrder(id: 'order-1', cart: cart);
  final params = (uid: 'uid-1', request: request, cart: cart);
  const placed = OrderPlaced(number: 12, status: OrderStatus.received);

  setUp(() {
    mockCheckout = _MockCheckoutRepository();
    mockSentOrder = _MockSentOrderRepository();
    useCase = PlaceOrder(mockCheckout, mockSentOrder);
    when(() => mockSentOrder.save('uid-1', sent))
        .thenAnswer((_) async => const ApiSuccess(null));
  });

  group('PlaceOrder', () {
    test('should keep the id and the cart before it sends', () async {
      // Arrange
      when(() => mockCheckout.place(request))
          .thenAnswer((_) async => const ApiSuccess(placed));

      // Act
      await useCase(params);

      // Assert
      verifyInOrder([
        () => mockSentOrder.save('uid-1', sent),
        () => mockCheckout.place(request),
      ]);
    });

    test(
      'should still send and return the answer when the write fails',
      () async {
        // Arrange
        when(() => mockSentOrder.save('uid-1', sent))
            .thenAnswer((_) async => const ApiFailure(CacheFailure()));
        when(() => mockCheckout.place(request))
            .thenAnswer((_) async => const ApiSuccess(placed));

        // Act
        final result = await useCase(params);

        // Assert
        expect(result, const ApiSuccess<PlaceOrderResult>(placed));
        verify(() => mockCheckout.place(request)).called(1);
      },
    );

    test('should remove nothing after OrderPlaced', () async {
      // Arrange
      when(() => mockCheckout.place(request))
          .thenAnswer((_) async => const ApiSuccess(placed));

      // Act
      final result = await useCase(params);

      // Assert
      expect(result, const ApiSuccess<PlaceOrderResult>(placed));
      verifyNever(() => mockSentOrder.remove(any()));
    });

    test('should remove nothing after OrderChanged', () async {
      // Arrange
      final changed = OrderChanged(
        preview: CartPreview(
          lines: const {},
          subtotal: 0,
          code: null,
          codeRule: null,
          freeDelivery: null,
          balance: null,
          points: null,
          earn: null,
          deliveryFee: null,
          delivery: null,
          savings: 0,
          total: 0,
        ),
        time: null,
        transferOff: null,
      );
      when(() => mockCheckout.place(request))
          .thenAnswer((_) async => ApiSuccess(changed));

      // Act
      final result = await useCase(params);

      // Assert
      expect(result, ApiSuccess<PlaceOrderResult>(changed));
      verifyNever(() => mockSentOrder.remove(any()));
    });

    test(
      'should remove nothing and pass the failure through when the send fails',
      () async {
        // Arrange
        when(() => mockCheckout.place(request))
            .thenAnswer((_) async => const ApiFailure(PermissionFailure()));

        // Act
        final result = await useCase(params);

        // Assert
        expect(result, const ApiFailure<PlaceOrderResult>(PermissionFailure()));
        verifyNever(() => mockSentOrder.remove(any()));
      },
    );
  });
}
