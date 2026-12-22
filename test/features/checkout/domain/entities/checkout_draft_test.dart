import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/address/domain/entities/delivery_place.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_options.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';

void main() {
  final slot = TimeSlot(
    start: DateTime.utc(2026, 12, 22, 19),
    from: 21 * 60,
    to: 21 * 60 + 30,
    transfer: true,
  );
  final otherSlot = TimeSlot(
    start: DateTime.utc(2026, 12, 22, 19, 30),
    from: 21 * 60 + 30,
    to: 22 * 60,
    transfer: true,
  );
  const place = AddressPlace(addressId: 'addr-1', areaId: 'area-1');
  const phone = '01012345678';

  CheckoutDraft draft({
    CheckoutMethod method = CheckoutMethod.delivery,
    DeliveryPlace place = place,
    TimeChoice time = const AsapChoice(),
    String? phone = phone,
    PaymentMethod payment = PaymentMethod.cash,
  }) => CheckoutDraft(
    method: method,
    place: place,
    time: time,
    phone: phone,
    payment: payment,
  );

  group('NoTime', () {
    test('should be equal when lost is the same', () {
      // Assert
      expect(
        const NoTime(lost: TimeLostReason.closed),
        const NoTime(lost: TimeLostReason.closed),
      );
    });

    test('should not be equal when lost differs', () {
      // Assert
      expect(
        const NoTime(lost: TimeLostReason.closed),
        isNot(const NoTime(lost: null)),
      );
    });
  });

  group('AsapChoice', () {
    test('should be equal to another AsapChoice', () {
      // Assert
      expect(const AsapChoice(), const AsapChoice());
    });

    test('should not be equal to another time choice', () {
      // Assert
      expect(const AsapChoice(), isNot(const NoTime(lost: null)));
    });
  });

  group('SlotChoice', () {
    test('should be equal when the slot is the same', () {
      // Assert
      expect(SlotChoice(slot), SlotChoice(slot));
    });

    test('should not be equal when the slot differs', () {
      // Assert
      expect(SlotChoice(slot), isNot(SlotChoice(otherSlot)));
    });
  });

  group('CheckoutDraft', () {
    test('should be equal when all props are the same', () {
      // Assert
      expect(draft(), draft());
    });

    test('should not be equal when method differs', () {
      // Assert
      expect(draft(), isNot(draft(method: CheckoutMethod.pickup)));
    });

    test('should not be equal when place differs', () {
      // Assert
      expect(draft(), isNot(draft(place: const NoPlace())));
    });

    test('should not be equal when time differs', () {
      // Assert
      expect(draft(), isNot(draft(time: SlotChoice(slot))));
    });

    test('should not be equal when phone differs', () {
      // Assert
      expect(draft(), isNot(draft(phone: null)));
    });

    test('should not be equal when payment differs', () {
      // Assert
      expect(draft(), isNot(draft(payment: PaymentMethod.instapay)));
    });

    test('should hide the phone in toString', () {
      // Act
      final text = draft().toString();

      // Assert
      expect(text, isNot(contains(phone)));
      expect(text, contains('hasPhone: true'));
    });

    group('copyWith', () {
      test('should return an equal draft when nothing is passed', () {
        // Assert
        expect(draft().copyWith(), draft());
      });

      test('should change only the time when time is passed', () {
        // Act
        final copy = draft().copyWith(time: SlotChoice(slot));

        // Assert
        expect(copy, draft(time: SlotChoice(slot)));
      });

      test('should change only the payment when payment is passed', () {
        // Act
        final copy = draft().copyWith(payment: PaymentMethod.vodafoneCash);

        // Assert
        expect(copy, draft(payment: PaymentMethod.vodafoneCash));
      });

      test('should change only the method and place when both are passed', () {
        // Act
        final copy = draft().copyWith(
          method: CheckoutMethod.pickup,
          place: const NoPlace(),
        );

        // Assert
        expect(
          copy,
          draft(method: CheckoutMethod.pickup, place: const NoPlace()),
        );
      });

      test('should set the phone when a phone is passed', () {
        // Act
        final copy = draft(phone: null).copyWith(phone: phone);

        // Assert
        expect(copy.phone, phone);
      });

      test('should clear the phone when null is passed', () {
        // Act
        final copy = draft().copyWith(phone: null);

        // Assert
        expect(copy, draft(phone: null));
      });
    });
  });
}
