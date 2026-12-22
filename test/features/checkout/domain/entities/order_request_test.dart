import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/checkout/domain/entities/order_request.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';

ItemLine _pizza({int unitPrice = 170}) =>
    ItemLine(itemId: 'pizza', name: 'بيتزا', qty: 1, unitPrice: unitPrice);

const _seen = SeenBill(discount: 20, deliveryFee: 25, balance: 17);
const _phone = '01012345678';

OrderRequest _request({
  String id = 'order-1',
  List<CartLine>? lines,
  String? promoCode = 'HIKA10',
  SeenBill seen = _seen,
}) => OrderRequest(
  id: id,
  lines: lines ?? [_pizza()],
  promoCode: promoCode,
  useBalance: true,
  method: CheckoutMethod.delivery,
  addressId: 'home',
  time: const AsapChoice(),
  phone: _phone,
  payment: PaymentMethod.cash,
  seen: seen,
);

void main() {
  group('SeenBill', () {
    test('should be equal when all values match', () {
      expect(
        const SeenBill(discount: 0, deliveryFee: null, balance: 0),
        const SeenBill(discount: 0, deliveryFee: null, balance: 0),
      );
    });

    test('should differ when the fee differs', () {
      expect(
        const SeenBill(discount: 0, deliveryFee: 0, balance: 0),
        isNot(const SeenBill(discount: 0, deliveryFee: null, balance: 0)),
      );
    });
  });

  group('OrderRequest', () {
    test('should be equal when all values match', () {
      expect(_request(), _request());
    });

    test('should differ when a line price differs', () {
      expect(_request(), isNot(_request(lines: [_pizza(unitPrice: 180)])));
    });

    test('should differ when the seen bill differs', () {
      expect(
        _request(),
        isNot(
          _request(
            seen: const SeenBill(discount: 20, deliveryFee: 25, balance: 0),
          ),
        ),
      );
    });

    test('should throw UnsupportedError when lines are changed', () {
      final request = _request();

      expect(() => request.lines.add(_pizza()), throwsUnsupportedError);
    });

    test('should keep its own copy when the given list changes', () {
      final given = [_pizza()];
      final request = _request(lines: given);

      given.add(_pizza(unitPrice: 180));

      expect(request.lines, hasLength(1));
    });

    test('should hide the phone in toString', () {
      final text = _request().toString();

      expect(text, isNot(contains(_phone)));
      expect(text, contains('order-1'));
    });

    test('should hide the address id in toString', () {
      final text = _request().toString();

      expect(text, isNot(contains('home')));
      expect(text, contains('hasAddress: true'));
    });
  });
}
