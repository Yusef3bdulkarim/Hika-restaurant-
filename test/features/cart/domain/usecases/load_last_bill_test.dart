import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_bill.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/cart/domain/repositories/cart_pricing_repository.dart';
import 'package:hika_app/features/cart/domain/usecases/load_last_bill.dart';
import 'package:mocktail/mocktail.dart';

class _MockCartPricingRepository extends Mock
    implements CartPricingRepository {}

void main() {
  late _MockCartPricingRepository mockRepository;
  late LoadLastBill useCase;

  ItemLine feteer({int qty = 1}) => ItemLine(
    itemId: 'feteer-cheese',
    name: 'فطير جبنة',
    qty: qty,
    unitPrice: 90,
  );
  ItemLine pizza({int qty = 1}) => ItemLine(
    itemId: 'pizza-margherita',
    name: 'بيتزا مارجريتا',
    qty: qty,
    unitPrice: 120,
  );
  final meal = MealLine(
    mealId: 'meal-family',
    name: 'وجبة العيلة',
    picks: const [MealPick(itemId: 'rocket')],
    qty: 1,
    unitPrice: 350,
  );

  CartPreview preview(Map<String, LineStatus> lines) => CartPreview(
    lines: lines,
    subtotal: 500,
    code: null,
    codeRule: null,
    freeDelivery: null,
    balance: null,
    points: null,
    earn: null,
    deliveryFee: null,
    delivery: null,
    savings: 0,
    total: 500,
  );

  void stubLast(PricedCart? last) =>
      when(() => mockRepository.lastPreview('uid-1'))
          .thenAnswer((_) async => ApiSuccess(last));

  Future<ApiResult<CartBill>> load(
    Cart cart, {
    bool useBalance = false,
    String? areaId,
  }) => useCase((
    uid: 'uid-1',
    cart: cart,
    useBalance: useBalance,
    areaId: areaId,
  ));

  setUp(() {
    mockRepository = _MockCartPricingRepository();
    useCase = LoadLastBill(mockRepository);
  });

  group('LoadLastBill', () {
    test(
      'should return the full bill when the cart and balance are the same',
      () async {
        // Arrange
        final last = preview({feteer().key: const LineOk(unitPrice: 90)});
        stubLast(
          PricedCart(
            cart: Cart(lines: [feteer()], promoCode: 'HIKA10'),
            useBalance: true,
            areaId: null,
            preview: last,
          ),
        );

        // Act
        final result = await load(
          Cart(lines: [feteer()], promoCode: 'HIKA10'),
          useBalance: true,
        );

        // Assert
        expect(result, ApiSuccess<CartBill>(FullBill(preview: last)));
      },
    );

    test(
      'should return the local bill when the balance choice differs',
      () async {
        // Arrange
        final cart = Cart(lines: [feteer()]);
        stubLast(
          PricedCart(
            cart: cart,
            useBalance: true,
            areaId: null,
            preview: preview({feteer().key: const LineOk(unitPrice: 90)}),
          ),
        );

        // Act
        final result = await load(cart);

        // Assert
        expect(
          result,
          ApiSuccess<CartBill>(LocalBill(subtotal: 90, unavailable: const {})),
        );
      },
    );

    test('should return the full bill when the area is the same too', () async {
      // Arrange
      final cart = Cart(lines: [feteer()]);
      final last = preview({feteer().key: const LineOk(unitPrice: 90)});
      stubLast(
        PricedCart(
          cart: cart,
          useBalance: false,
          areaId: 'city-c',
          preview: last,
        ),
      );

      // Act
      final result = await load(cart, areaId: 'city-c');

      // Assert
      expect(result, ApiSuccess<CartBill>(FullBill(preview: last)));
    });

    for (final (name, priced, asked) in const [
      ('another area is chosen', 'city-c', 'village-a'),
      ('an area is chosen after a bill with none', null, 'city-c'),
      ('no area is chosen after a bill with one', 'city-c', null),
    ]) {
      test('should return the local bill when $name', () async {
        // Arrange
        final cart = Cart(lines: [feteer(qty: 2), meal]);
        stubLast(
          PricedCart(
            cart: cart,
            useBalance: false,
            areaId: priced,
            preview: preview({
              feteer().key: const LineOk(unitPrice: 90),
              meal.key: const LineSoldOut(unitPrice: 350),
            }),
          ),
        );

        // Act
        final result = await load(cart, areaId: asked);

        // Assert
        expect(
          result,
          ApiSuccess<CartBill>(
            LocalBill(
              subtotal: 180,
              unavailable: {meal.key: const LineSoldOut(unitPrice: 350)},
            ),
          ),
        );
      });
    }

    test(
      'should sum the lines on the device when a quantity changed',
      () async {
        // Arrange
        stubLast(
          PricedCart(
            cart: Cart(lines: [feteer(), pizza()]),
            useBalance: false,
            areaId: null,
            preview: preview({
              feteer().key: const LineOk(unitPrice: 90),
              pizza().key: const LinePriceChanged(
                unitPrice: 130,
                oldUnitPrice: 120,
              ),
            }),
          ),
        );

        // Act
        final result = await load(Cart(lines: [feteer(qty: 3), pizza()]));

        // Assert
        expect(
          result,
          ApiSuccess<CartBill>(
            LocalBill(subtotal: 3 * 90 + 120, unavailable: const {}),
          ),
        );
      },
    );

    for (final (name, status) in const [
      ('is sold out', LineSoldOut(unitPrice: 350)),
      (
        'has a meal part out',
        LineMealPartOut(unitPrice: 350, outItemId: 'rocket'),
      ),
      ('is removed', LineRemoved()),
    ]) {
      test('should leave out and list a line when it $name', () async {
        // Arrange
        stubLast(
          PricedCart(
            cart: Cart(lines: [feteer(), meal]),
            useBalance: false,
            areaId: null,
            preview: preview({
              feteer().key: const LineOk(unitPrice: 90),
              meal.key: status,
            }),
          ),
        );

        // Act
        final result = await load(Cart(lines: [feteer(qty: 2), meal]));

        // Assert
        expect(
          result,
          ApiSuccess<CartBill>(
            LocalBill(subtotal: 180, unavailable: {meal.key: status}),
          ),
        );
      });
    }

    test('should ignore a stored line when it left the cart', () async {
      // Arrange
      stubLast(
        PricedCart(
          cart: Cart(lines: [feteer(), meal]),
          useBalance: false,
          areaId: null,
          preview: preview({
            feteer().key: const LineOk(unitPrice: 90),
            meal.key: const LineRemoved(),
          }),
        ),
      );

      // Act
      final result = await load(Cart(lines: [feteer()]));

      // Assert
      expect(
        result,
        ApiSuccess<CartBill>(LocalBill(subtotal: 90, unavailable: const {})),
      );
    });

    test('should sum all the lines when nothing is stored', () async {
      // Arrange
      stubLast(null);

      // Act
      final result = await load(Cart(lines: [feteer(qty: 2), pizza()]));

      // Assert
      expect(
        result,
        ApiSuccess<CartBill>(LocalBill(subtotal: 300, unavailable: const {})),
      );
    });

    test('should sum all the lines when the read fails', () async {
      // Arrange
      when(() => mockRepository.lastPreview('uid-1'))
          .thenAnswer((_) async => const ApiFailure(CacheFailure()));

      // Act
      final result = await load(Cart(lines: [feteer(qty: 2), pizza()]));

      // Assert
      expect(
        result,
        ApiSuccess<CartBill>(LocalBill(subtotal: 300, unavailable: const {})),
      );
    });
  });
}
