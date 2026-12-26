import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/cart/domain/entities/bill_rules.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/offers/domain/entities/promo_code.dart';

void main() {
  final endsAt = DateTime(2026, 12, 31, 22);
  final rule = CodeRule(
    value: const PercentOff(20, maxDiscount: 50),
    minOrder: 200,
    endsAt: endsAt,
  );

  CartPreview answer({
    BalanceState? balance,
    EarnRate? earn,
    CodeState? code,
    CodeRule? codeRule,
  }) => CartPreview(
    lines: const {'a': LineOk(unitPrice: 300)},
    subtotal: 300,
    code: code,
    codeRule: codeRule,
    freeDelivery: null,
    balance: balance,
    points: null,
    earn: earn,
    deliveryFee: null,
    delivery: null,
    savings: 0,
    total: 300,
  );

  group('BillRules', () {
    group('fromAnswer', () {
      test('should have no rules when the answer has none', () {
        // Act
        final rules = BillRules.fromAnswer(answer());

        // Assert
        expect(rules, const BillRules(balance: null, earn: null, code: null));
      });

      test('should keep the whole balance when the bill used some of it', () {
        // Act
        final rules = BillRules.fromAnswer(
          answer(
            balance: const BalanceState(
              available: 100,
              minUse: 15,
              applied: 60,
              left: 40,
            ),
          ),
        );

        // Assert
        expect(rules.balance, const BalanceRule(available: 100, minUse: 15));
      });

      test('should keep the points rate when the points are not paused', () {
        // Arrange
        const earn = EarnRate(rate: 3, pointsPerPound: 20);

        // Act
        final rules = BillRules.fromAnswer(answer(earn: earn));

        // Assert
        expect(rules.earn, earn);
      });

      for (final (name, code) in <(String, CodeState)>[
        ('applied', const CodeApplied(code: 'HIKA20', discount: 50)),
        (
          'below its minimum',
          const CodeBelowMin(code: 'HIKA20', minOrder: 200, left: 35),
        ),
      ]) {
        test('should keep the code with its rule when it is $name', () {
          // Act
          final rules = BillRules.fromAnswer(
            answer(code: code, codeRule: rule),
          );

          // Assert
          expect(rules.code, GoodCode(code: 'HIKA20', rule: rule));
        });
      }

      for (final (name, refusal) in <(String, CodeRefusal)>[
        ('not found', const CodeNotFound(code: 'HIKA20')),
        ('expired', CodeExpired(code: 'HIKA20', endsAt: endsAt)),
        ('used', const CodeUsed(code: 'HIKA20')),
      ]) {
        test('should keep the refusal when the code is $name', () {
          // Act
          final rules = BillRules.fromAnswer(answer(code: refusal));

          // Assert
          expect(rules.code, RefusedCode(refusal));
        });
      }
    });
  });
}
