import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/orders/data/models/kept_transfer_model.dart';
import 'package:hika_app/features/orders/domain/entities/kept_transfer.dart';
import 'package:hika_app/features/orders/domain/entities/receipt.dart';

void main() {
  /// What `LocalStorage` gives back after a write.
  Object? stored(Map<String, dynamic> json) => jsonDecode(jsonEncode(json));

  const picture = ReceiptPicture(
    path: '/data/cache/receipt.jpg',
    type: ReceiptType.jpeg,
  );
  const full = KeptTransfer(
    orderId: 'order-1',
    picture: picture,
    file: 'order-1/receipt-2.jpg',
    sender: '01012345678',
  );

  /// A valid stored value, with [changes] put over it.
  Map<String, dynamic> storedWith(Map<String, dynamic> changes) => {
    ...keptTransferToJson(full),
    ...changes,
  };

  group('keptTransferToJson', () {
    test('should hold the order id, picture, file and sender when written', () {
      // Act
      final json = keptTransferToJson(full);

      // Assert
      expect(json, {
        'orderId': 'order-1',
        'picture': {'path': '/data/cache/receipt.jpg', 'type': 'jpeg'},
        'file': 'order-1/receipt-2.jpg',
        'sender': '01012345678',
      });
    });

    test('should write null for the picture and the file when there are '
        'none', () {
      // Arrange
      const kept = KeptTransfer(
        orderId: 'order-1',
        picture: null,
        file: null,
        sender: '',
      );

      // Act
      final json = keptTransferToJson(kept);

      // Assert
      expect(json, {
        'orderId': 'order-1',
        'picture': null,
        'file': null,
        'sender': '',
      });
    });
  });

  group('keptTransferFromJson', () {
    for (final (what, kept) in [
      ('every part is there', full),
      (
        'there is no picture',
        const KeptTransfer(
          orderId: 'order-1',
          picture: null,
          file: 'order-1/receipt-2.jpg',
          sender: '01012345678',
        ),
      ),
      (
        'there is no file',
        const KeptTransfer(
          orderId: 'order-1',
          picture: picture,
          file: null,
          sender: '01012345678',
        ),
      ),
      (
        'the sender is empty',
        const KeptTransfer(
          orderId: 'order-1',
          picture: picture,
          file: 'order-1/receipt-2.jpg',
          sender: '',
        ),
      ),
      (
        'only the order id is there',
        const KeptTransfer(
          orderId: 'order-1',
          picture: null,
          file: null,
          sender: '',
        ),
      ),
      (
        'the picture is a png',
        const KeptTransfer(
          orderId: 'order-1',
          picture: ReceiptPicture(
            path: '/data/cache/receipt.png',
            type: ReceiptType.png,
          ),
          file: null,
          sender: 'ahmed@instapay',
        ),
      ),
    ]) {
      test('should give the same kept transfer back when round tripped and '
          '$what', () {
        // Arrange
        final json = keptTransferToJson(kept);

        // Act
        final result = keptTransferFromJson(stored(json));

        // Assert
        expect(result, kept);
      });
    }

    for (final (what, key) in [
      ('picture', 'picture'),
      ('file', 'file'),
      ('sender', 'sender'),
    ]) {
      test('should throw FormatException when the $what key is missing', () {
        // Arrange
        final json = storedWith({})..remove(key);

        // Act + Assert
        expect(() => keptTransferFromJson(stored(json)), throwsFormatException);
      });
    }

    for (final (what, changes) in [
      ('the order id is empty', <String, dynamic>{'orderId': ''}),
      ('the order id is blank', <String, dynamic>{'orderId': '  '}),
      ('the file is empty', <String, dynamic>{'file': ''}),
      (
        'the picture path is empty',
        <String, dynamic>{
          'picture': {'path': '', 'type': 'jpeg'},
        },
      ),
      (
        'the picture type is unknown',
        <String, dynamic>{
          'picture': {'path': '/data/cache/receipt.gif', 'type': 'gif'},
        },
      ),
      (
        'the picture type is missing',
        <String, dynamic>{
          'picture': {'path': '/data/cache/receipt.jpg'},
        },
      ),
    ]) {
      test('should throw FormatException when $what', () {
        // Arrange
        final json = storedWith(changes);

        // Act + Assert
        expect(() => keptTransferFromJson(stored(json)), throwsFormatException);
      });
    }

    for (final (what, changes) in [
      ('the order id is not a string', <String, dynamic>{'orderId': 7}),
      ('the order id is null', <String, dynamic>{'orderId': null}),
      ('the file is not a string', <String, dynamic>{'file': 7}),
      ('the sender is null', <String, dynamic>{'sender': null}),
      ('the sender is not a string', <String, dynamic>{'sender': 1012345678}),
      ('the picture is not a map', <String, dynamic>{'picture': 'receipt'}),
      (
        'the picture path is missing',
        <String, dynamic>{
          'picture': {'type': 'jpeg'},
        },
      ),
    ]) {
      test('should throw TypeError when $what', () {
        // Arrange
        final json = storedWith(changes);

        // Act + Assert
        expect(
          () => keptTransferFromJson(stored(json)),
          throwsA(isA<TypeError>()),
        );
      });
    }

    test('should throw TypeError when the order id key is missing', () {
      // Arrange
      final json = storedWith({})..remove('orderId');

      // Act + Assert
      expect(
        () => keptTransferFromJson(stored(json)),
        throwsA(isA<TypeError>()),
      );
    });

    test('should throw TypeError when the value is not a map', () {
      // Act + Assert
      expect(() => keptTransferFromJson('order-1'), throwsA(isA<TypeError>()));
    });
  });
}
