import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/orders/domain/entities/kept_transfer.dart';
import 'package:hika_app/features/orders/domain/entities/receipt.dart';

void main() {
  const picture = ReceiptPicture(
    path: '/data/user/0/com.hika.app/cache/receipt_1.jpg',
    type: ReceiptType.jpeg,
  );

  KeptTransfer kept({
    String orderId = 'order1',
    ReceiptPicture? picture = picture,
    String? file = 'r1.jpg',
    String sender = '01012345678',
  }) => KeptTransfer(
    orderId: orderId,
    picture: picture,
    file: file,
    sender: sender,
  );

  group('KeptTransfer', () {
    test('should be equal when every field is the same', () {
      // Assert
      expect(kept(), kept());
    });

    test('should not be equal when the order differs', () {
      // Assert
      expect(kept(), isNot(kept(orderId: 'order2')));
    });

    test('should not be equal when the picture differs', () {
      // Assert
      expect(kept(), isNot(kept(picture: null)));
    });

    test('should not be equal when the file differs', () {
      // Assert
      expect(kept(), isNot(kept(file: null)));
    });

    test('should not be equal when the sender differs', () {
      // Assert
      expect(kept(), isNot(kept(sender: '01098765432')));
    });

    test('should hide the sender and the picture path in toString', () {
      // Act
      final text = kept().toString();

      // Assert
      expect(text, isNot(contains('01012345678')));
      expect(text, isNot(contains('receipt_1')));
      expect(text, contains('order1'));
    });
  });
}
