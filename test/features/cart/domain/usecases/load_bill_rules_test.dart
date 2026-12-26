import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/cart/domain/entities/bill_rules.dart';
import 'package:hika_app/features/cart/domain/repositories/cart_pricing_repository.dart';
import 'package:hika_app/features/cart/domain/usecases/load_bill_rules.dart';
import 'package:mocktail/mocktail.dart';

class _MockCartPricingRepository extends Mock
    implements CartPricingRepository {}

void main() {
  late _MockCartPricingRepository mockRepository;
  late LoadBillRules useCase;

  setUp(() {
    mockRepository = _MockCartPricingRepository();
    useCase = LoadBillRules(mockRepository);
  });

  group('LoadBillRules', () {
    test('should return the kept rules when there are some', () async {
      // Arrange
      const rules = BillRules(
        balance: BalanceRule(available: 100, minUse: 15),
        earn: EarnRate(rate: 3, pointsPerPound: 20),
        code: null,
      );
      when(() => mockRepository.lastRules('uid-1'))
          .thenAnswer((_) async => const ApiSuccess(rules));

      // Act
      final result = await useCase('uid-1');

      // Assert
      expect(result, const ApiSuccess<BillRules?>(rules));
    });

    test('should return no rules when none are kept', () async {
      // Arrange
      when(() => mockRepository.lastRules('uid-1'))
          .thenAnswer((_) async => const ApiSuccess(null));

      // Act
      final result = await useCase('uid-1');

      // Assert
      expect(result, const ApiSuccess<BillRules?>(null));
    });

    test('should return no rules when the read fails', () async {
      // Arrange
      when(() => mockRepository.lastRules('uid-1'))
          .thenAnswer((_) async => const ApiFailure(CacheFailure()));

      // Act
      final result = await useCase('uid-1');

      // Assert
      expect(result, const ApiSuccess<BillRules?>(null));
    });
  });
}
