import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/orders/domain/entities/kept_transfer.dart';
import 'package:hika_app/features/orders/domain/entities/receipt.dart';
import 'package:hika_app/features/orders/domain/repositories/kept_transfer_repository.dart';
import 'package:hika_app/features/orders/domain/repositories/receipt_repository.dart';
import 'package:hika_app/features/orders/domain/usecases/load_kept_transfer.dart';
import 'package:mocktail/mocktail.dart';

class _MockKeptTransferRepository extends Mock
    implements KeptTransferRepository {}

class _MockReceiptRepository extends Mock implements ReceiptRepository {}

const _picture = ReceiptPicture(path: '/cache/r.jpg', type: ReceiptType.jpeg);

KeptTransfer _kept({ReceiptPicture? picture = _picture, String? file}) =>
    KeptTransfer(
      orderId: 'o1',
      picture: picture,
      file: file,
      sender: '01012345678',
    );

void main() {
  late _MockKeptTransferRepository mockKeptTransferRepository;
  late _MockReceiptRepository mockReceiptRepository;
  late LoadKeptTransfer useCase;

  setUpAll(() => registerFallbackValue(_picture));

  setUp(() {
    mockKeptTransferRepository = _MockKeptTransferRepository();
    mockReceiptRepository = _MockReceiptRepository();
    useCase = LoadKeptTransfer(
      mockKeptTransferRepository,
      mockReceiptRepository,
    );
  });

  group('LoadKeptTransfer', () {
    test('should return null when nothing is kept', () async {
      // Arrange
      when(() => mockKeptTransferRepository.load('uid-1'))
          .thenAnswer((_) async => const ApiSuccess(null));

      // Act
      final result = await useCase('uid-1');

      // Assert
      expect(result, const ApiSuccess<KeptTransfer?>(null));
    });

    test('should return the kept transfer when it has no picture', () async {
      // Arrange
      final kept = _kept(picture: null);
      when(() => mockKeptTransferRepository.load('uid-1'))
          .thenAnswer((_) async => ApiSuccess(kept));

      // Act
      final result = await useCase('uid-1');

      // Assert
      expect(result, ApiSuccess<KeptTransfer?>(kept));
      verifyNever(() => mockReceiptRepository.isStillThere(any()));
    });

    test('should keep the picture when it is still on the phone', () async {
      // Arrange
      final kept = _kept();
      when(() => mockKeptTransferRepository.load('uid-1'))
          .thenAnswer((_) async => ApiSuccess(kept));
      when(() => mockReceiptRepository.isStillThere(_picture))
          .thenAnswer((_) async => true);

      // Act
      final result = await useCase('uid-1');

      // Assert
      expect(result, ApiSuccess<KeptTransfer?>(kept));
    });

    test(
      'should leave the picture out when it is gone and was not uploaded',
      () async {
        // Arrange
        when(() => mockKeptTransferRepository.load('uid-1'))
            .thenAnswer((_) async => ApiSuccess(_kept()));
        when(() => mockReceiptRepository.isStillThere(_picture))
            .thenAnswer((_) async => false);

        // Act
        final result = await useCase('uid-1');

        // Assert
        expect(result, ApiSuccess<KeptTransfer?>(_kept(picture: null)));
      },
    );

    test(
      'should keep the transfer as it is when the picture is gone but uploaded',
      () async {
        // Arrange
        final kept = _kept(file: '1.jpg');
        when(() => mockKeptTransferRepository.load('uid-1'))
            .thenAnswer((_) async => ApiSuccess(kept));
        when(() => mockReceiptRepository.isStillThere(_picture))
            .thenAnswer((_) async => false);

        // Act
        final result = await useCase('uid-1');

        // Assert
        expect(result, ApiSuccess<KeptTransfer?>(kept));
      },
    );

    test('should pass the failure through when the load fails', () async {
      // Arrange
      when(() => mockKeptTransferRepository.load('uid-1'))
          .thenAnswer((_) async => const ApiFailure(CacheFailure()));

      // Act
      final result = await useCase('uid-1');

      // Assert
      expect(result, const ApiFailure<KeptTransfer?>(CacheFailure()));
    });
  });
}
