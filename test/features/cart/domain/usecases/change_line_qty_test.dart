import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/repositories/cart_repository.dart';
import 'package:hika_app/features/cart/domain/usecases/change_line_qty.dart';
import 'package:mocktail/mocktail.dart';

class _MockCartRepository extends Mock implements CartRepository {}

void main() {
  late _MockCartRepository mockRepository;
  late ChangeLineQty useCase;

  ItemLine line({int qty = 1}) => ItemLine(
    itemId: 'feteer-cheese',
    name: 'فطير جبنة',
    qty: qty,
    unitPrice: 90,
  );

  setUp(() {
    mockRepository = _MockCartRepository();
    useCase = ChangeLineQty(mockRepository);
  });

  group('ChangeLineQty', () {
    test(
      'should save the new cart and return it when the save works',
      () async {
        // Arrange
        final expected = Cart(lines: [line(qty: 3)]);
        when(() => mockRepository.save('uid-1', expected))
            .thenAnswer((_) async => const ApiSuccess(null));

        // Act
        final result = await useCase((
          uid: 'uid-1',
          cart: Cart(lines: [line()]),
          key: line().key,
          qty: 3,
        ));

        // Assert
        expect(result, ApiSuccess(expected));
        verify(() => mockRepository.save('uid-1', expected)).called(1);
      },
    );

    test('should pass the failure through when the save fails', () async {
      // Arrange
      when(() => mockRepository.save('uid-1', Cart.empty))
          .thenAnswer((_) async => const ApiFailure(CacheFailure()));

      // Act
      final result = await useCase((
        uid: 'uid-1',
        cart: Cart(lines: [line()]),
        key: line().key,
        qty: 0,
      ));

      // Assert
      expect(result, const ApiFailure<Cart>(CacheFailure()));
    });
  });
}
