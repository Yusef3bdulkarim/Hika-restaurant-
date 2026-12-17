import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/offers/domain/entities/promo_code.dart';
import 'package:hika_app/features/offers/domain/repositories/promo_codes_repository.dart';
import 'package:hika_app/features/offers/domain/usecases/watch_promo_codes.dart';
import 'package:mocktail/mocktail.dart';

class _MockPromoCodesRepository extends Mock implements PromoCodesRepository {}

void main() {
  late _MockPromoCodesRepository mockRepository;
  late WatchPromoCodes useCase;

  setUp(() {
    mockRepository = _MockPromoCodesRepository();
    useCase = WatchPromoCodes(mockRepository);
  });

  group('WatchPromoCodes', () {
    test('should forward the repository stream when called', () async {
      // Arrange
      final results = <ApiResult<List<PromoCode>>>[
        ApiSuccess([
          PromoCode(
            code: 'FETEER15',
            value: const AmountOff(15),
            endsAt: DateTime(2026, 12, 20),
          ),
        ]),
        const ApiFailure(NetworkFailure()),
      ];
      when(() => mockRepository.watchCodes())
          .thenAnswer((_) => Stream.fromIterable(results));

      // Act
      final values = await useCase().toList();

      // Assert
      expect(values, results);
      verify(() => mockRepository.watchCodes()).called(1);
    });
  });
}
