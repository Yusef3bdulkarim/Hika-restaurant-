import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/checkout/domain/repositories/sent_order_repository.dart';
import 'package:hika_app/features/checkout/domain/usecases/forget_sent_order.dart';
import 'package:mocktail/mocktail.dart';

class _MockSentOrderRepository extends Mock implements SentOrderRepository {}

void main() {
  late _MockSentOrderRepository mockRepository;
  late ForgetSentOrder useCase;

  setUp(() {
    mockRepository = _MockSentOrderRepository();
    useCase = ForgetSentOrder(mockRepository);
  });

  group('ForgetSentOrder', () {
    test('should remove the kept order of the uid', () async {
      // Arrange
      when(() => mockRepository.remove('uid-1'))
          .thenAnswer((_) async => const ApiSuccess(null));

      // Act
      final result = await useCase('uid-1');

      // Assert
      expect(result, const ApiSuccess<void>(null));
      verify(() => mockRepository.remove('uid-1')).called(1);
    });

    test('should pass the failure through when the remove fails', () async {
      // Arrange
      when(() => mockRepository.remove('uid-1'))
          .thenAnswer((_) async => const ApiFailure(CacheFailure()));

      // Act
      final result = await useCase('uid-1');

      // Assert
      expect(result, const ApiFailure<void>(CacheFailure()));
    });
  });
}
