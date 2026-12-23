import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/repositories/cart_repository.dart';
import 'package:hika_app/features/cart/domain/usecases/return_lines.dart';
import 'package:mocktail/mocktail.dart';

class _MockCartRepository extends Mock implements CartRepository {}

void main() {
  late _MockCartRepository mockRepository;
  late ReturnLines useCase;

  ItemLine cheese({int qty = 1, int unitPrice = 90, String? note}) => ItemLine(
    itemId: 'feteer-cheese',
    name: 'فطير جبنة',
    qty: qty,
    unitPrice: unitPrice,
    note: note,
  );

  ItemLine pizza({int qty = 1}) => ItemLine(
    itemId: 'pizza-mix',
    name: 'بيتزا مشكل',
    qty: qty,
    unitPrice: 150,
  );

  final meal = MealLine(
    mealId: 'meal-family',
    name: 'وجبة العيلة',
    picks: const [MealPick(itemId: 'pizza-mix')],
    qty: 1,
    unitPrice: 300,
  );

  void stubSave(ApiResult<void> result) {
    when(() => mockRepository.save(any(), any()))
        .thenAnswer((_) async => result);
  }

  setUpAll(() => registerFallbackValue(Cart.empty));

  setUp(() {
    mockRepository = _MockCartRepository();
    useCase = ReturnLines(mockRepository);
  });

  group('ReturnLines', () {
    test('should save the lines and the code when the cart is empty', () async {
      // Arrange
      stubSave(const ApiSuccess(null));
      final expected = Cart(lines: [cheese(), pizza()], promoCode: 'HIKA20');

      // Act
      final result = await useCase((
        uid: 'uid-1',
        cart: Cart.empty,
        lines: [cheese(), pizza()],
        promoCode: 'HIKA20',
        onlyIfEmpty: true,
      ));

      // Assert
      expect(result, ApiSuccess<Cart?>(expected));
      verify(() => mockRepository.save('uid-1', expected)).called(1);
    });

    test(
      'should keep the order and the notes of the lines when they come back',
      () async {
        // Arrange
        stubSave(const ApiSuccess(null));
        final noted = cheese(note: 'من غير بصل');
        final lines = [meal, noted, pizza(qty: 3)];

        // Act
        final result = await useCase((
          uid: 'uid-1',
          cart: Cart.empty,
          lines: lines,
          promoCode: null,
          onlyIfEmpty: true,
        ));

        // Assert
        expect(result, ApiSuccess<Cart?>(Cart(lines: lines)));
      },
    );

    test('should return null without a save when the cart has lines and '
        'onlyIfEmpty is true', () async {
      // Arrange
      final cart = Cart(lines: [pizza()]);

      // Act
      final result = await useCase((
        uid: 'uid-1',
        cart: cart,
        lines: [cheese()],
        promoCode: 'HIKA20',
        onlyIfEmpty: true,
      ));

      // Assert
      expect(result, const ApiSuccess<Cart?>(null));
      verifyZeroInteractions(mockRepository);
    });

    test(
      'should add new lines after the cart lines when forced into a cart with '
      'lines',
      () async {
        // Arrange
        stubSave(const ApiSuccess(null));

        // Act
        final result = await useCase((
          uid: 'uid-1',
          cart: Cart(lines: [pizza()]),
          lines: [cheese(), meal],
          promoCode: null,
          onlyIfEmpty: false,
        ));

        // Assert
        expect(
          result,
          ApiSuccess<Cart?>(Cart(lines: [pizza(), cheese(), meal])),
        );
      },
    );

    test('should join the same line up to the max with the order price when '
        'forced', () async {
      // Arrange
      stubSave(const ApiSuccess(null));

      // Act
      final result = await useCase((
        uid: 'uid-1',
        cart: Cart(lines: [cheese(qty: 15, unitPrice: 95), pizza()]),
        lines: [cheese(qty: 8)],
        promoCode: null,
        onlyIfEmpty: false,
      ));

      // Assert
      expect(
        result,
        ApiSuccess<Cart?>(
          Cart(
            lines: [
              cheese(qty: maxLineQty),
              pizza(),
            ],
          ),
        ),
      );
    });

    test(
      'should keep the cart code when forced into a cart with lines',
      () async {
        // Arrange
        stubSave(const ApiSuccess(null));

        // Act
        final result = await useCase((
          uid: 'uid-1',
          cart: Cart(lines: [pizza()], promoCode: 'FETEER15'),
          lines: [cheese()],
          promoCode: 'HIKA20',
          onlyIfEmpty: false,
        ));

        // Assert
        expect(
          result,
          ApiSuccess<Cart?>(
            Cart(lines: [pizza(), cheese()], promoCode: 'FETEER15'),
          ),
        );
      },
    );

    test('should not return the code when forced into a cart with lines and no '
        'code', () async {
      // Arrange
      stubSave(const ApiSuccess(null));

      // Act
      final result = await useCase((
        uid: 'uid-1',
        cart: Cart(lines: [pizza()]),
        lines: [cheese()],
        promoCode: 'HIKA20',
        onlyIfEmpty: false,
      ));

      // Assert
      expect(result, ApiSuccess<Cart?>(Cart(lines: [pizza(), cheese()])));
    });

    test('should keep the cart code when the empty cart has one', () async {
      // Arrange
      stubSave(const ApiSuccess(null));

      // Act
      final result = await useCase((
        uid: 'uid-1',
        cart: Cart(promoCode: 'FETEER15'),
        lines: [cheese()],
        promoCode: 'HIKA20',
        onlyIfEmpty: true,
      ));

      // Assert
      expect(
        result,
        ApiSuccess<Cart?>(Cart(lines: [cheese()], promoCode: 'FETEER15')),
      );
    });

    test('should pass the failure through when the save fails', () async {
      // Arrange
      stubSave(const ApiFailure(CacheFailure()));

      // Act
      final result = await useCase((
        uid: 'uid-1',
        cart: Cart.empty,
        lines: [cheese()],
        promoCode: null,
        onlyIfEmpty: true,
      ));

      // Assert
      expect(result, const ApiFailure<Cart?>(CacheFailure()));
    });
  });
}
