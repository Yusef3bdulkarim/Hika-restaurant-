import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';

void main() {
  const vodafone = VodafoneCashAccount(number: '01012345678', name: 'احمد علي');
  const instapay = InstapayAccount(
    address: 'hika@instapay',
    name: 'احمد علي',
    link: 'https://ipn.eg/S/hika/instapay/1',
  );
  final holdUntil = DateTime(2026, 12, 22, 21, 30);

  TransferPayment transfer({
    PaymentMethod method = PaymentMethod.vodafoneCash,
    TransferAccount account = vodafone,
    int reviewMinutes = 10,
    bool isHoldExtended = false,
    String? uploadFile,
    bool isReceiptSent = false,
  }) => TransferPayment(
    method: method,
    account: account,
    holdUntil: holdUntil,
    reviewMinutes: reviewMinutes,
    isHoldExtended: isHoldExtended,
    uploadFile: uploadFile,
    isReceiptSent: isReceiptSent,
  );

  group('VodafoneCashAccount', () {
    test('should be equal when number and name are the same', () {
      // Arrange
      const other = VodafoneCashAccount(
        number: '01012345678',
        name: 'احمد علي',
      );

      // Assert
      expect(vodafone, other);
    });

    test('should not be equal when the number differs', () {
      // Arrange
      const other = VodafoneCashAccount(
        number: '01098765432',
        name: 'احمد علي',
      );

      // Assert
      expect(vodafone, isNot(other));
    });

    test('should hide the number and the name in toString', () {
      // Act
      final text = vodafone.toString();

      // Assert
      expect(text, isNot(contains('01012345678')));
      expect(text, isNot(contains('احمد')));
    });
  });

  group('InstapayAccount', () {
    test('should be equal when address name and link are the same', () {
      // Arrange
      const other = InstapayAccount(
        address: 'hika@instapay',
        name: 'احمد علي',
        link: 'https://ipn.eg/S/hika/instapay/1',
      );

      // Assert
      expect(instapay, other);
    });

    test('should not be equal when the link differs', () {
      // Arrange
      const other = InstapayAccount(address: 'hika@instapay', name: 'احمد علي');

      // Assert
      expect(instapay, isNot(other));
    });

    test('should hide the address the name and the link in toString', () {
      // Act
      final text = instapay.toString();

      // Assert
      expect(text, isNot(contains('hika@instapay')));
      expect(text, isNot(contains('احمد')));
      expect(text, isNot(contains('ipn.eg')));
    });
  });

  group('CashPayment', () {
    test('should be equal when both are cash', () {
      // Assert
      expect(const CashPayment(), const CashPayment());
    });

    test('should not be equal when the other is a transfer', () {
      // Assert
      expect(const CashPayment(), isNot(transfer()));
    });
  });

  group('TransferPayment', () {
    test('should be equal when all props are the same', () {
      // Arrange
      final a = transfer(uploadFile: 'receipt.jpg', isReceiptSent: true);
      final b = transfer(uploadFile: 'receipt.jpg', isReceiptSent: true);

      // Assert
      expect(a, b);
    });

    test('should not be equal when the hold was extended', () {
      // Arrange
      final a = transfer();
      final b = transfer(isHoldExtended: true);

      // Assert
      expect(a, isNot(b));
    });

    test('should not be equal when the account differs', () {
      // Arrange
      final a = transfer();
      final b = transfer(method: PaymentMethod.instapay, account: instapay);

      // Assert
      expect(a, isNot(b));
    });

    test('should hide the account details in toString', () {
      // Act
      final text = transfer(
        method: PaymentMethod.instapay,
        account: instapay,
      ).toString();

      // Assert
      expect(text, isNot(contains('hika@instapay')));
      expect(text, isNot(contains('احمد')));
      expect(text, isNot(contains('ipn.eg')));
    });
  });
}
