import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/orders/domain/entities/receipt.dart';

void main() {
  const path = '/data/user/0/com.hika.app/cache/receipt_1.jpg';
  const picture = ReceiptPicture(path: path, type: ReceiptType.jpeg);

  group('ReceiptPicture', () {
    test('should be equal when path and type are the same', () {
      // Arrange
      const other = ReceiptPicture(path: path, type: ReceiptType.jpeg);

      // Assert
      expect(picture, other);
    });

    test('should not be equal when the path differs', () {
      // Arrange
      const other = ReceiptPicture(
        path: '/data/user/0/com.hika.app/cache/receipt_2.jpg',
        type: ReceiptType.jpeg,
      );

      // Assert
      expect(picture, isNot(other));
    });

    test('should not be equal when the type differs', () {
      // Arrange
      const other = ReceiptPicture(path: path, type: ReceiptType.png);

      // Assert
      expect(picture, isNot(other));
    });

    test('should hide the path in toString', () {
      // Act
      final text = picture.toString();

      // Assert
      expect(text, isNot(contains('receipt_1')));
      expect(text, contains('jpeg'));
    });
  });

  group('UploadProgress', () {
    test('should be equal when the fraction is the same', () {
      // Assert
      expect(const UploadProgress(0.5), const UploadProgress(0.5));
    });

    test('should not be equal when the fraction differs', () {
      // Assert
      expect(const UploadProgress(0.5), isNot(const UploadProgress(0.6)));
    });
  });

  group('UploadDone', () {
    test('should be equal when the file is the same', () {
      // Assert
      expect(const UploadDone('r1.jpg'), const UploadDone('r1.jpg'));
    });

    test('should not be equal when the file differs', () {
      // Assert
      expect(const UploadDone('r1.jpg'), isNot(const UploadDone('r2.jpg')));
    });
  });
}
