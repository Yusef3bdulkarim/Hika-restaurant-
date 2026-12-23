import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/orders/data/data_sources/receipt_picker_data_source.dart';
import 'package:hika_app/features/orders/domain/entities/receipt.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';

class _MockImagePicker extends Mock implements ImagePicker {}

void main() {
  const path = '/cache/receipt.jpg';

  late _MockImagePicker picker;

  setUp(() {
    picker = _MockImagePicker();
  });

  ReceiptPickerDataSource on(TargetPlatform platform) =>
      ReceiptPickerDataSource(picker, platform: platform);

  void answerPick(Future<XFile?> Function() answer) {
    when(
      () => picker.pickImage(
        source: any(named: 'source'),
        maxWidth: any(named: 'maxWidth'),
        maxHeight: any(named: 'maxHeight'),
        imageQuality: any(named: 'imageQuality'),
        requestFullMetadata: any(named: 'requestFullMetadata'),
      ),
    ).thenAnswer((_) => answer());
  }

  setUpAll(() {
    registerFallbackValue(ImageSource.gallery);
  });

  group('ReceiptPickerDataSource', () {
    group('pick', () {
      test('should ask the gallery with the size quality and no metadata when the source is the gallery', () async {
        // Arrange
        answerPick(() async => XFile(path));

        // Act
        await on(TargetPlatform.android).pick(ReceiptSource.gallery);

        // Assert
        verify(
          () => picker.pickImage(
            source: ImageSource.gallery,
            maxWidth: 1440,
            maxHeight: 3200,
            imageQuality: 80,
            requestFullMetadata: false,
          ),
        ).called(1);
      });

      test('should ask the camera when the source is the camera', () async {
        // Arrange
        answerPick(() async => XFile(path));

        // Act
        await on(TargetPlatform.android).pick(ReceiptSource.camera);

        // Assert
        verify(
          () => picker.pickImage(
            source: ImageSource.camera,
            maxWidth: 1440,
            maxHeight: 3200,
            imageQuality: 80,
            requestFullMetadata: false,
          ),
        ).called(1);
      });

      test('should return the path when a picture is chosen', () async {
        // Arrange
        answerPick(() async => XFile(path));

        // Act
        final result = await on(TargetPlatform.android)
            .pick(ReceiptSource.gallery);

        // Assert
        expect(result, path);
      });

      test(
        'should return null when the picker is closed without one',
        () async {
          // Arrange
          answerPick(() async => null);

          // Act
          final result = await on(TargetPlatform.android)
              .pick(ReceiptSource.gallery);

          // Assert
          expect(result, isNull);
        },
      );

      test('should pass the error through when the picker throws', () {
        // Arrange
        final error = PlatformException(code: 'camera_access_denied');
        answerPick(() => Future.error(error));

        // Act
        final result = on(TargetPlatform.android).pick(ReceiptSource.camera);

        // Assert
        expect(result, throwsA(same(error)));
      });
    });

    group('recoverLost', () {
      test('should return null without asking when the phone is iOS', () async {
        // Act
        final result = await on(TargetPlatform.iOS).recoverLost();

        // Assert
        expect(result, isNull);
        verifyNever(picker.retrieveLostData);
      });

      test('should return the path when Android kept a picture', () async {
        // Arrange
        when(picker.retrieveLostData).thenAnswer(
          (_) async =>
              LostDataResponse(file: XFile(path), type: RetrieveType.image),
        );

        // Act
        final result = await on(TargetPlatform.android).recoverLost();

        // Assert
        expect(result, path);
      });

      test('should return null when Android kept nothing', () async {
        // Arrange
        when(picker.retrieveLostData)
            .thenAnswer((_) async => LostDataResponse.empty());

        // Act
        final result = await on(TargetPlatform.android).recoverLost();

        // Assert
        expect(result, isNull);
      });

      test('should throw the kept error when the lost choice failed', () {
        // Arrange
        final error = PlatformException(code: 'camera_access_denied');
        when(picker.retrieveLostData).thenAnswer(
          (_) async =>
              LostDataResponse(exception: error, type: RetrieveType.image),
        );

        // Act
        final result = on(TargetPlatform.android).recoverLost();

        // Assert
        expect(result, throwsA(same(error)));
      });

      test('should pass the error through when asking throws', () {
        // Arrange
        final error = PlatformException(code: 'no_activity');
        when(picker.retrieveLostData).thenAnswer((_) => Future.error(error));

        // Act
        final result = on(TargetPlatform.android).recoverLost();

        // Assert
        expect(result, throwsA(same(error)));
      });
    });
  });
}
