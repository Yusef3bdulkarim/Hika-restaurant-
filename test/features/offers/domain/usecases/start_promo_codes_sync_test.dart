import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/offers/domain/repositories/promo_codes_repository.dart';
import 'package:hika_app/features/offers/domain/usecases/start_promo_codes_sync.dart';
import 'package:mocktail/mocktail.dart';

class _MockPromoCodesRepository extends Mock implements PromoCodesRepository {}

void main() {
  late _MockPromoCodesRepository mockRepository;
  late StartPromoCodesSync useCase;

  setUp(() {
    mockRepository = _MockPromoCodesRepository();
    useCase = StartPromoCodesSync(mockRepository);
  });

  group('StartPromoCodesSync', () {
    test('should call startSync on the repository when called', () {
      // Arrange
      when(() => mockRepository.startSync()).thenReturn(null);

      // Act
      useCase();

      // Assert
      verify(() => mockRepository.startSync()).called(1);
      verifyNoMoreInteractions(mockRepository);
    });
  });
}
