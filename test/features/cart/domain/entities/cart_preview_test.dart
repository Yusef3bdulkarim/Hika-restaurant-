import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/cart/domain/entities/bill_rules.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/offers/domain/entities/promo_code.dart';

void main() {
  CartPreview preview({
    Map<String, LineStatus> lines = const {},
    CodeState? code,
    CodeRule? codeRule,
    FreeDelivery? freeDelivery,
    BalanceState? balance,
    Points? points,
    EarnRate? earn,
    int? deliveryFee,
    CartDelivery? delivery,
    int total = 325,
  }) => CartPreview(
    lines: lines,
    subtotal: 325,
    code: code,
    codeRule: codeRule,
    freeDelivery: freeDelivery,
    balance: balance,
    points: points,
    earn: earn,
    deliveryFee: deliveryFee,
    delivery: delivery,
    savings: 0,
    total: total,
  );

  BalanceState balance({int available = 50, int applied = 0}) => BalanceState(
    available: available,
    minUse: 20,
    applied: applied,
    left: available - applied,
  );

  CodeRule codeRule({
    PromoValue value = const PercentOff(20, maxDiscount: 50),
    int? minOrder = 200,
    int endMonth = 12,
  }) => CodeRule(
    value: value,
    minOrder: minOrder,
    endsAt: DateTime.utc(2026, endMonth),
  );

  group('LineStatus', () {
    group('isBilled', () {
      test('should be true when the line is ok', () {
        // Arrange
        const status = LineOk(unitPrice: 170);

        // Assert
        expect(status.isBilled, isTrue);
      });

      test('should be true when the price changed', () {
        // Arrange
        const status = LinePriceChanged(unitPrice: 180, oldUnitPrice: 170);

        // Assert
        expect(status.isBilled, isTrue);
      });

      test('should be false when the line is sold out', () {
        // Arrange
        const status = LineSoldOut(unitPrice: 170);

        // Assert
        expect(status.isBilled, isFalse);
      });

      test('should be false when a meal part is out', () {
        // Arrange
        const status = LineMealPartOut(unitPrice: 350, outItemId: 'rocket');

        // Assert
        expect(status.isBilled, isFalse);
      });

      test('should be false when the line is removed', () {
        // Arrange
        const status = LineRemoved();

        // Assert
        expect(status.isBilled, isFalse);
      });
    });

    group('equality', () {
      test('should not be equal when the status differs at one price', () {
        // Assert
        expect(
          const LineOk(unitPrice: 170),
          isNot(const LineSoldOut(unitPrice: 170)),
        );
      });

      test('should not be equal when the old price differs', () {
        // Assert
        expect(
          const LinePriceChanged(unitPrice: 180, oldUnitPrice: 170),
          isNot(const LinePriceChanged(unitPrice: 180, oldUnitPrice: 160)),
        );
      });

      test('should not be equal when the item that is out differs', () {
        // Assert
        expect(
          const LineMealPartOut(unitPrice: 350, outItemId: 'rocket'),
          isNot(const LineMealPartOut(unitPrice: 350, outItemId: 'cola')),
        );
      });
    });
  });

  group('CodeState', () {
    group('equality', () {
      test('should not be equal when the state differs for one code', () {
        // Assert
        expect(
          const CodeNotFound(code: 'HIKA20'),
          isNot(const CodeUsed(code: 'HIKA20')),
        );
      });

      test('should not be equal when the discount differs', () {
        // Assert
        expect(
          const CodeApplied(code: 'HIKA20', discount: 40),
          isNot(const CodeApplied(code: 'HIKA20', discount: 50)),
        );
      });

      test('should not be equal when the amount left differs', () {
        // Assert
        expect(
          const CodeBelowMin(code: 'HIKA20', minOrder: 200, left: 30),
          isNot(const CodeBelowMin(code: 'HIKA20', minOrder: 200, left: 10)),
        );
      });

      test('should not be equal when the end date differs', () {
        // Assert
        expect(
          CodeExpired(code: 'HIKA20', endsAt: DateTime.utc(2026, 12)),
          isNot(CodeExpired(code: 'HIKA20', endsAt: DateTime.utc(2026, 11))),
        );
      });
    });
  });

  group('BalanceState', () {
    group('canUse', () {
      test('should be false when the balance is below the minimum', () {
        // Assert
        expect(balance(available: 19).canUse, isFalse);
      });

      test('should be true when the balance is exactly the minimum', () {
        // Assert
        expect(balance(available: 20).canUse, isTrue);
      });

      test('should be true when the balance is above the minimum', () {
        // Assert
        expect(balance(available: 21).canUse, isTrue);
      });
    });
  });

  group('CartDelivery', () {
    group('equality', () {
      DeliveryPriced priced({
        String areaId = 'city-c',
        int fee = 25,
        bool isFree = false,
      }) => DeliveryPriced(areaId: areaId, fee: fee, isFree: isFree);

      test('should be equal when every value is the same', () {
        // Assert
        expect(priced(), priced());
      });

      for (final (field, other) in [
        ('area', priced(areaId: 'city-b')),
        ('fee', priced(fee: 35)),
        ('free delivery', priced(isFree: true)),
      ]) {
        test('should not be equal when the $field differs', () {
          // Assert
          expect(other, isNot(priced()));
        });
      }

      test('should not be equal when the state differs for one area', () {
        // Assert
        expect(
          const DeliveryClosed(areaId: 'city-c'),
          isNot(const DeliveryAreaMissing(areaId: 'city-c')),
        );
      });
    });
  });

  group('CartPreview', () {
    group('lines', () {
      test('should keep the order they were given in', () {
        // Act
        final result = preview(
          lines: const {
            'pizza': LineOk(unitPrice: 170),
            'feteer': LineRemoved(),
            'meal': LineSoldOut(unitPrice: 350),
          },
        );

        // Assert
        expect(result.lines.keys, ['pizza', 'feteer', 'meal']);
      });

      test('should not be changeable from outside', () {
        // Arrange
        final result = preview(lines: {'pizza': const LineOk(unitPrice: 170)});

        // Act + Assert
        expect(
          () => result.lines['pizza'] = const LineRemoved(),
          throwsUnsupportedError,
        );
      });

      test('should not follow later changes of the given map', () {
        // Arrange
        final source = <String, LineStatus>{
          'pizza': const LineOk(unitPrice: 170),
        };
        final result = preview(lines: source);

        // Act
        source.clear();

        // Assert
        expect(result.lines, {'pizza': const LineOk(unitPrice: 170)});
      });
    });

    group('footerStrip', () {
      test('should be no strip when there is no free delivery', () {
        // Assert
        expect(preview().footerStrip, const NoStrip());
      });

      test('should give the amount left and the progress when below it', () {
        // Arrange
        final result = preview(
          freeDelivery: const FreeDelivery(minOrder: 400, left: 75),
        );

        // Assert
        expect(
          result.footerStrip,
          const FreeDeliveryLeft(left: 75, progress: 0.8125),
        );
      });

      test('should be reached when nothing is left', () {
        // Arrange
        final result = preview(
          freeDelivery: const FreeDelivery(minOrder: 400, left: 0),
        );

        // Assert
        expect(result.footerStrip, const FreeDeliveryReached());
      });
    });

    group('changedPrices', () {
      test('should have the new price of only the price changed lines', () {
        // Arrange
        final result = preview(
          lines: const {
            'ok': LineOk(unitPrice: 170),
            'up': LinePriceChanged(unitPrice: 180, oldUnitPrice: 170),
            'soldOut': LineSoldOut(unitPrice: 90),
            'partOut': LineMealPartOut(unitPrice: 350, outItemId: 'rocket'),
            'removed': LineRemoved(),
            'down': LinePriceChanged(unitPrice: 60, oldUnitPrice: 75),
          },
        );

        // Assert
        expect(result.changedPrices, {'up': 180, 'down': 60});
      });

      test('should be empty when no price changed', () {
        // Arrange
        final result = preview(lines: const {'ok': LineOk(unitPrice: 170)});

        // Assert
        expect(result.changedPrices, isEmpty);
      });
    });

    group('equality', () {
      test('should be equal when every value is the same', () {
        // Arrange
        CartPreview full() => preview(
          lines: const {'pizza': LineOk(unitPrice: 170)},
          code: CodeExpired(code: 'HIKA20', endsAt: DateTime.utc(2026, 12)),
          freeDelivery: const FreeDelivery(minOrder: 400, left: 75),
          balance: balance(),
          codeRule: codeRule(),
          points: const Points(points: 160, value: 16),
          earn: const EarnRate(rate: 5, pointsPerPound: 10),
        );

        // Assert
        expect(full(), full());
      });

      test('should not be equal when a line status differs', () {
        // Assert
        expect(
          preview(lines: const {'pizza': LineOk(unitPrice: 170)}),
          isNot(preview(lines: const {'pizza': LineSoldOut(unitPrice: 170)})),
        );
      });

      test('should not be equal when the code differs', () {
        // Assert
        expect(preview(code: const CodeUsed(code: 'HIKA20')), isNot(preview()));
      });

      for (final (field, other) in [
        ('value', codeRule(value: const PercentOff(20))),
        ('least order', codeRule(minOrder: null)),
        ('end', codeRule(endMonth: 11)),
      ]) {
        test(
          'should not be equal when the $field of the code rule differs',
          () {
            // Assert
            expect(
              preview(codeRule: other),
              isNot(preview(codeRule: codeRule())),
            );
          },
        );
      }

      test('should not be equal when the free delivery differs', () {
        // Assert
        expect(
          preview(freeDelivery: const FreeDelivery(minOrder: 400, left: 75)),
          isNot(
            preview(freeDelivery: const FreeDelivery(minOrder: 500, left: 75)),
          ),
        );
      });

      test('should not be equal when the balance differs', () {
        // Assert
        expect(
          preview(balance: balance(applied: 50)),
          isNot(preview(balance: balance())),
        );
      });

      test('should not be equal when the points differ', () {
        // Assert
        expect(
          preview(points: const Points(points: 160, value: 16)),
          isNot(preview(points: const Points(points: 320, value: 16))),
        );
      });

      for (final (field, other) in [
        ('rate', const EarnRate(rate: 3, pointsPerPound: 10)),
        ('points of a pound', const EarnRate(rate: 5, pointsPerPound: 20)),
      ]) {
        test('should not be equal when the $field differs', () {
          // Assert
          expect(
            preview(earn: other),
            isNot(preview(earn: const EarnRate(rate: 5, pointsPerPound: 10))),
          );
        });
      }

      test('should not be equal when the delivery fee differs', () {
        // Assert
        expect(preview(deliveryFee: 25), isNot(preview()));
      });

      test('should not be equal when the delivery differs', () {
        // Assert
        expect(
          preview(delivery: const DeliveryClosed(areaId: 'city-c')),
          isNot(preview()),
        );
      });

      test('should not be equal when the total differs', () {
        // Assert
        expect(preview(total: 300), isNot(preview()));
      });
    });
  });
}
