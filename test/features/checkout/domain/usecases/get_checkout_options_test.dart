import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_options.dart';
import 'package:hika_app/features/checkout/domain/repositories/checkout_repository.dart';
import 'package:hika_app/features/checkout/domain/usecases/get_checkout_options.dart';
import 'package:mocktail/mocktail.dart';

class _MockCheckoutRepository extends Mock implements CheckoutRepository {}

void main() {
  late _MockCheckoutRepository mockRepository;
  late GetCheckoutOptions useCase;

  final options = CheckoutOptions(
    place: PlaceState.none,
    asap: const AsapEnded(),
    days: const [],
    transfers: const [],
  );

  setUp(() {
    mockRepository = _MockCheckoutRepository();
    useCase = GetCheckoutOptions(mockRepository);
  });

  group('GetCheckoutOptions', () {
    test(
      'should pass the method and area through and return the options',
      () async {
        // Arrange
        when(
          () => mockRepository.options(
            method: CheckoutMethod.delivery,
            areaId: 'area-c',
          ),
        ).thenAnswer((_) async => ApiSuccess(options));

        // Act
        final result = await useCase((
          method: CheckoutMethod.delivery,
          areaId: 'area-c',
          fresh: false,
        ));

        // Assert
        expect(result, ApiSuccess<CheckoutOptions>(options));
        verify(
          () => mockRepository.options(
            method: CheckoutMethod.delivery,
            areaId: 'area-c',
          ),
        ).called(1);
      },
    );

    test('should send a null area when there is none', () async {
      // Arrange
      when(() => mockRepository.options(method: CheckoutMethod.pickup))
          .thenAnswer((_) async => ApiSuccess(options));

      // Act
      await useCase((
        method: CheckoutMethod.pickup,
        areaId: null,
        fresh: false,
      ));

      // Assert
      verify(() => mockRepository.options(method: CheckoutMethod.pickup))
          .called(1);
    });

    test('should ask for a fresh answer when fresh is set', () async {
      // Arrange
      when(
        () =>
            mockRepository.options(method: CheckoutMethod.pickup, fresh: true),
      ).thenAnswer((_) async => ApiSuccess(options));

      // Act
      await useCase((method: CheckoutMethod.pickup, areaId: null, fresh: true));

      // Assert
      verify(
        () =>
            mockRepository.options(method: CheckoutMethod.pickup, fresh: true),
      ).called(1);
    });

    test('should pass the failure through when the repository fails', () async {
      // Arrange
      when(() => mockRepository.options(method: CheckoutMethod.pickup))
          .thenAnswer((_) async => const ApiFailure(NetworkFailure()));

      // Act
      final result = await useCase((
        method: CheckoutMethod.pickup,
        areaId: null,
        fresh: false,
      ));

      // Assert
      expect(result, const ApiFailure<CheckoutOptions>(NetworkFailure()));
    });
  });
}
