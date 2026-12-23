import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/firebase/storage_provider.dart';
import 'package:hika_app/features/orders/data/data_sources/receipt_remote_data_source.dart';
import 'package:hika_app/features/orders/domain/entities/receipt.dart';
import 'package:mocktail/mocktail.dart';

class _MockStorageProvider extends Mock implements StorageProvider {}

class _MockFirebaseStorage extends Mock implements FirebaseStorage {}

class _MockReference extends Mock implements Reference {}

class _MockUploadTask extends Mock implements UploadTask {}

void main() {
  late _MockFirebaseStorage storage;
  late _MockReference reference;
  late _MockUploadTask task;
  late ReceiptRemoteDataSource dataSource;

  const jpeg = ReceiptPicture(
    path: 'cache/receipt.jpg',
    type: ReceiptType.jpeg,
  );
  const png = ReceiptPicture(path: 'cache/receipt.png', type: ReceiptType.png);

  setUpAll(() {
    registerFallbackValue(File(''));
    registerFallbackValue(SettableMetadata());
  });

  setUp(() {
    final provider = _MockStorageProvider();
    storage = _MockFirebaseStorage();
    reference = _MockReference();
    task = _MockUploadTask();
    when(() => provider.instance).thenReturn(storage);
    when(() => storage.ref(any())).thenReturn(reference);
    // An UploadTask is a Future: mocktail wants it from thenAnswer.
    when(() => reference.putFile(any(), any())).thenAnswer((_) => task);
    dataSource = ReceiptRemoteDataSource(provider);
  });

  UploadTask put(ReceiptPicture picture) => dataSource.putReceipt(
    uid: 'u1',
    orderId: 'o1',
    file: 'f1',
    picture: picture,
  );

  ({File file, SettableMetadata metadata}) sent() {
    final captured = verify(() => reference.putFile(captureAny(), captureAny()))
        .captured;
    return (
      file: captured[0] as File,
      metadata: captured[1] as SettableMetadata,
    );
  }

  group('ReceiptRemoteDataSource', () {
    group('putReceipt', () {
      test('should upload to the place of the receipt when it puts it', () {
        // Act
        put(jpeg);

        // Assert
        verify(() => storage.ref('receipts/u1/o1/f1')).called(1);
      });

      test('should upload the file at the path of the picture', () {
        // Act
        put(jpeg);

        // Assert
        expect(sent().file.path, 'cache/receipt.jpg');
      });

      test('should send image/jpeg when the picture is a JPEG', () {
        // Act
        put(jpeg);

        // Assert
        expect(sent().metadata.contentType, 'image/jpeg');
      });

      test('should send image/png when the picture is a PNG', () {
        // Act
        put(png);

        // Assert
        expect(sent().metadata.contentType, 'image/png');
      });

      test('should return the task of Storage when it starts', () {
        // Act
        final result = put(jpeg);

        // Assert
        expect(result, same(task));
      });
    });
  });
}
