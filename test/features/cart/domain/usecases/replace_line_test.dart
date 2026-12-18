import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/repositories/cart_repository.dart';
import 'package:hika_app/features/cart/domain/usecases/replace_line.dart';
import 'package:mocktail/mocktail.dart';

class _MockCartRepository extends Mock implements CartRepository {}

void main() {
  late _MockCartRepository mockRepository;
  late ReplaceLine useCase;

  ItemLine line({String? note, int qty = 1}) => ItemLine(
    itemId: 'feteer-cheese',
    name: 'فطير جبنة',
    qty: qty,
    unitPrice: 90,
    note: note,
  );

  setUp(() {
    mockRepository = _MockCartRepository();
    useCase = ReplaceLine(mockRepository);
  });

  group('ReplaceLine', () {
    test(
      'should save the new cart and return it when the save works',
      () async {
        // Arrange
        final edited = line(note: 'من غير زيتون', qty: 2);
        final expected = Cart(lines: [edited], promoCode: 'HIKA20');
        when(() => mockRepository.save('uid-1', expected))
            .thenAnswer((_) async => const ApiSuccess(null));

        // Act
        final result = await useCase((
          uid: 'uid-1',
          cart: Cart(lines: [line()], promoCode: 'HIKA20'),
          oldKey: line().key,
          line: edited,
        ));

        // Assert
        expect(
          result,
          ApiSuccess<CartReplace>((
            cart: expected,
            merged: false,
            capped: false,
          )),
        );
        verify(() => mockRepository.save('uid-1', expected)).called(1);
      },
    );

    test(
      'should return merged true when the new line joins another line',
      () async {
        // Arrange
        final other = line(note: 'من غير زيتون', qty: 3);
        final expected = Cart(lines: [other.withQty(5)]);
        when(() => mockRepository.save('uid-1', expected))
            .thenAnswer((_) async => const ApiSuccess(null));

        // Act
        final result = await useCase((
          uid: 'uid-1',
          cart: Cart(lines: [line(), other]),
          oldKey: line().key,
          line: other.withQty(2),
        ));

        // Assert
        expect(
          result,
          ApiSuccess<CartReplace>((
            cart: expected,
            merged: true,
            capped: false,
          )),
        );
      },
    );

    test(
      'should return capped true when the merged quantity passes the max',
      () async {
        // Arrange
        final other = line(note: 'من غير زيتون', qty: 18);
        final expected = Cart(lines: [other.withQty(maxLineQty)]);
        when(() => mockRepository.save('uid-1', expected))
            .thenAnswer((_) async => const ApiSuccess(null));

        // Act
        final result = await useCase((
          uid: 'uid-1',
          cart: Cart(lines: [line(), other]),
          oldKey: line().key,
          line: other.withQty(5),
        ));

        // Assert
        expect(
          result,
          ApiSuccess<CartReplace>((cart: expected, merged: true, capped: true)),
        );
      },
    );

    test('should pass the failure through when the save fails', () async {
      // Arrange
      when(() => mockRepository.save('uid-1', Cart(lines: [line(qty: 2)])))
          .thenAnswer((_) async => const ApiFailure(CacheFailure()));

      // Act
      final result = await useCase((
        uid: 'uid-1',
        cart: Cart(lines: [line()]),
        oldKey: line().key,
        line: line(qty: 2),
      ));

      // Assert
      expect(result, const ApiFailure<CartReplace>(CacheFailure()));
    });
  });
}
