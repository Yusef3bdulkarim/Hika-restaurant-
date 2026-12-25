import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/orders/domain/entities/receipt.dart';
import 'package:hika_app/features/orders/domain/repositories/receipt_repository.dart';
import 'package:hika_app/features/orders/domain/repositories/transfer_repository.dart';
import 'package:hika_app/features/orders/domain/usecases/upload_receipt.dart';
import 'package:mocktail/mocktail.dart';

class _MockTransferRepository extends Mock implements TransferRepository {}

class _MockReceiptRepository extends Mock implements ReceiptRepository {}

const _picture = ReceiptPicture(path: '/cache/r.jpg', type: ReceiptType.jpeg);
const _params = (uid: 'uid-1', orderId: 'o1', picture: _picture);

void main() {
  late _MockTransferRepository mockTransferRepository;
  late _MockReceiptRepository mockReceiptRepository;
  late UploadReceipt useCase;

  void stubUpload(String file, Stream<ApiResult<double>> stream) {
    when(
      () => mockReceiptRepository.upload(
        uid: 'uid-1',
        orderId: 'o1',
        file: file,
        picture: _picture,
      ),
    ).thenAnswer((_) => stream);
  }

  setUpAll(() => registerFallbackValue(_picture));

  setUp(() {
    mockTransferRepository = _MockTransferRepository();
    mockReceiptRepository = _MockReceiptRepository();
    useCase = UploadReceipt(mockTransferRepository, mockReceiptRepository);
  });

  group('UploadReceipt', () {
    test(
      'should emit the progress then UploadDone last when the upload succeeds',
      () async {
        // Arrange
        when(() => mockTransferRepository.startUpload('o1'))
            .thenAnswer((_) async => const ApiSuccess('1.jpg'));
        stubUpload(
          '1.jpg',
          Stream.fromIterable(const [
            ApiSuccess(0.0),
            ApiSuccess(0.5),
            ApiSuccess(1.0),
          ]),
        );

        // Act
        final steps = await useCase(_params).toList();

        // Assert
        expect(steps, const <ApiResult<UploadStep>>[
          ApiSuccess(UploadProgress(0)),
          ApiSuccess(UploadProgress(0.5)),
          ApiSuccess(UploadProgress(1)),
          ApiSuccess(UploadDone('1.jpg')),
        ]);
      },
    );

    test(
      'should ask for the name before it uploads under that name when called',
      () async {
        // Arrange
        when(() => mockTransferRepository.startUpload('o1'))
            .thenAnswer((_) async => const ApiSuccess('1.jpg'));
        stubUpload('1.jpg', const Stream.empty());

        // Act
        await useCase(_params).toList();

        // Assert
        verifyInOrder([
          () => mockTransferRepository.startUpload('o1'),
          () => mockReceiptRepository.upload(
            uid: 'uid-1',
            orderId: 'o1',
            file: '1.jpg',
            picture: _picture,
          ),
        ]);
      },
    );

    test('should emit the failure of the name and upload nothing when no name is given', () async {
      // Arrange
      const failure = ValidationFailure({'order': 'holdOver'});
      when(() => mockTransferRepository.startUpload('o1'))
          .thenAnswer((_) async => const ApiFailure(failure));

      // Act
      final steps = await useCase(_params).toList();

      // Assert
      expect(steps, const <ApiResult<UploadStep>>[ApiFailure(failure)]);
      verifyNever(
        () => mockReceiptRepository.upload(
          uid: any(named: 'uid'),
          orderId: any(named: 'orderId'),
          file: any(named: 'file'),
          picture: any(named: 'picture'),
        ),
      );
    });

    test('should emit one failure then end when the upload fails', () async {
      // Arrange
      final upload = StreamController<ApiResult<double>>();
      addTearDown(upload.close);
      when(() => mockTransferRepository.startUpload('o1'))
          .thenAnswer((_) async => const ApiSuccess('1.jpg'));
      stubUpload('1.jpg', upload.stream);
      upload
        ..add(const ApiSuccess(0.2))
        ..add(const ApiFailure(NetworkFailure()))
        ..add(const ApiSuccess(0.4));

      // Act
      final steps = await useCase(_params).toList();

      // Assert
      expect(steps, const <ApiResult<UploadStep>>[
        ApiSuccess(UploadProgress(0.2)),
        ApiFailure(NetworkFailure()),
      ]);
    });

    test(
      'should stop the upload when the subscription is cancelled in the middle',
      () async {
        // Arrange
        var isUploadStopped = false;
        final upload = StreamController<ApiResult<double>>(
          onCancel: () => isUploadStopped = true,
        );
        when(() => mockTransferRepository.startUpload('o1'))
            .thenAnswer((_) async => const ApiSuccess('1.jpg'));
        stubUpload('1.jpg', upload.stream);
        final firstStep = Completer<void>();
        final subscription = useCase(_params).listen((_) {
          if (!firstStep.isCompleted) firstStep.complete();
        });
        upload.add(const ApiSuccess(0.3));
        await firstStep.future;

        // Act
        await subscription.cancel();

        // Assert
        expect(isUploadStopped, isTrue);
      },
    );

    test('should upload nothing when the subscription is cancelled while the name is asked', () async {
      // Arrange
      final name = Completer<ApiResult<String>>();
      when(() => mockTransferRepository.startUpload('o1'))
          .thenAnswer((_) => name.future);
      final subscription = useCase(_params).listen((_) {});
      await Future<void>.delayed(Duration.zero);

      // Act
      await subscription.cancel();
      name.complete(const ApiSuccess('1.jpg'));
      await Future<void>.delayed(Duration.zero);

      // Assert
      verifyNever(
        () => mockReceiptRepository.upload(
          uid: any(named: 'uid'),
          orderId: any(named: 'orderId'),
          file: any(named: 'file'),
          picture: any(named: 'picture'),
        ),
      );
    });

    test('should ask for a new name when called again', () async {
      // Arrange
      final names = ['1.jpg', '2.jpg'];
      when(() => mockTransferRepository.startUpload('o1'))
          .thenAnswer((_) async => ApiSuccess(names.removeAt(0)));
      stubUpload('1.jpg', const Stream.empty());
      stubUpload('2.jpg', const Stream.empty());

      // Act
      await useCase(_params).toList();
      final steps = await useCase(_params).toList();

      // Assert
      expect(steps, const <ApiResult<UploadStep>>[
        ApiSuccess(UploadDone('2.jpg')),
      ]);
      verify(() => mockTransferRepository.startUpload('o1')).called(2);
    });
  });
}
