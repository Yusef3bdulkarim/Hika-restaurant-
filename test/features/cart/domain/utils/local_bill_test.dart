import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:hika_app/features/cart/domain/entities/bill_rules.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/cart/domain/utils/local_bill.dart';
import 'package:hika_app/features/cart/domain/utils/price_lines.dart';
import 'package:hika_app/features/offers/domain/entities/promo_code.dart';

typedef _Json = Map<String, dynamic>;

// The cases the server runs too (functions/test/unit/cart/bill.test.ts). The
// expected bill is written once, in the file, as `previewCart` answers it.
final _cases = [
  for (final json in jsonDecode(
    File('functions/test/fixtures/bill-cases.json').readAsStringSync(),
  ) as List<Object?>)
    json! as _Json,
];

CartPreview _billOf(_Json input) => localBill(
  lines: [
    for (final line in input['lines'] as List<Object?>) _line(line! as _Json),
  ],
  promoCode: (input['code'] as _Json?)?['code'] as String?,
  rules: _rules(input),
  useBalance: input['useBalance'] as bool,
  freeDeliveryMinOrder: input['freeDeliveryMinOrder'] as int?,
  delivery: switch (input['delivery']) {
    null => null,
    final json => _delivery(json as _Json),
  },
  now: DateTime.parse(input['now'] as String),
);

PricedLine _line(_Json json) {
  final price = json['price'] as _Json;
  int unitPrice() => price['unitPrice'] as int;
  return (
    key: json['key'] as String,
    qty: json['qty'] as int,
    status: switch (price['status'] as String) {
      'ok' => LineOk(unitPrice: unitPrice()),
      'priceChanged' => LinePriceChanged(
        unitPrice: unitPrice(),
        oldUnitPrice: price['oldUnitPrice'] as int,
      ),
      'soldOut' => LineSoldOut(unitPrice: unitPrice()),
      'mealPartOut' => LineMealPartOut(
        unitPrice: unitPrice(),
        outItemId: price['outItemId'] as String,
      ),
      'removed' => const LineRemoved(),
      final status => throw FormatException('Unknown line status', status),
    },
    offerSaving: json['type'] == 'meal' ? 0 : price['offerSaving'] as int,
  );
}

/// What the last answer told the phone about the account of the case.
BillRules _rules(_Json input) {
  final loyalty = input['loyalty'] as _Json;
  final balance = input['balance'] as int;
  return BillRules(
    balance: balance == 0
        ? null
        : BalanceRule(
            available: balance,
            minUse: loyalty['minBalanceUse'] as int,
          ),
    earn: loyalty['pointsPaused'] as bool
        ? null
        : EarnRate(
            rate: loyalty['bronzeRate'] as int,
            pointsPerPound: loyalty['pointsPerPound'] as int,
          ),
    code: switch (input['code']) {
      null => null,
      final json => _checkedCode(json as _Json),
    },
  );
}

CheckedCode _checkedCode(_Json json) {
  final code = json['code'] as String;
  final rule = json['rule'] as _Json?;
  if (rule == null) return RefusedCode(CodeNotFound(code: code));
  if (json['used'] as bool) return RefusedCode(CodeUsed(code: code));
  final value = rule['value'] as int;
  return GoodCode(
    code: code,
    rule: CodeRule(
      value: switch (rule['type'] as String) {
        'percent' => PercentOff(
          value,
          maxDiscount: rule['maxDiscount'] as int?,
        ),
        'amount' => AmountOff(value),
        final type => throw FormatException('Unknown code type', type),
      },
      minOrder: rule['minOrder'] as int?,
      endsAt: DateTime.parse(rule['endsAt'] as String),
    ),
  );
}

({String areaId, DeliveryArea? area}) _delivery(_Json json) {
  final areaId = json['areaId'] as String;
  final area = json['area'] as _Json?;
  return (
    areaId: areaId,
    area: area == null
        ? null
        : DeliveryArea(
            id: areaId,
            name: 'وسط البلد',
            group: AreaGroup.city,
            fee: switch (area['fee'] as int?) {
              null => const FeeByPhone(minutes: 30),
              final fee => FixedFee(amount: fee, minutes: 30),
            },
            isOpen: area['open'] as bool,
            center: const GeoLocation(lat: 30, lng: 31),
            limitKm: 3,
          ),
  );
}

/// [bill] as `previewCart` answers it, to compare it with the file whole.
_Json _answerOf(CartPreview bill) => {
  'lines': [
    for (final MapEntry(:key, value: status) in bill.lines.entries)
      _lineAnswer(key, status),
  ],
  'subtotal': bill.subtotal,
  'code': switch (bill.code) {
    null => null,
    CodeApplied(:final code, :final discount) => {
      'code': code,
      'state': 'applied',
      'discount': discount,
    },
    CodeBelowMin(:final code, :final minOrder, :final left) => {
      'code': code,
      'state': 'belowMin',
      'minOrder': minOrder,
      'left': left,
    },
    CodeNotFound(:final code) => {'code': code, 'state': 'notFound'},
    CodeExpired(:final code, :final endsAt) => {
      'code': code,
      'state': 'expired',
      'endsAt': endsAt.toUtc().toIso8601String(),
    },
    CodeUsed(:final code) => {'code': code, 'state': 'used'},
  },
  'codeRule': switch (bill.codeRule) {
    null => null,
    CodeRule(:final value, :final minOrder, :final endsAt) => {
      ...switch (value) {
        PercentOff(:final percent, :final maxDiscount) => {
          'type': 'percent',
          'value': percent,
          'maxDiscount': maxDiscount,
        },
        AmountOff(:final amount) => {
          'type': 'amount',
          'value': amount,
          'maxDiscount': null,
        },
      },
      'minOrder': minOrder,
      'endsAt': endsAt.toUtc().toIso8601String(),
    },
  },
  'freeDelivery': switch (bill.freeDelivery) {
    null => null,
    FreeDelivery(:final minOrder, :final left) => {
      'minOrder': minOrder,
      'left': left,
    },
  },
  'balance': switch (bill.balance) {
    null => null,
    BalanceState(
      :final available,
      :final minUse,
      :final applied,
      :final left,
    ) =>
      {
        'available': available,
        'minUse': minUse,
        'applied': applied,
        'left': left,
      },
  },
  'points': switch (bill.points) {
    null => null,
    Points(:final points, :final value) => {'points': points, 'value': value},
  },
  'earn': switch (bill.earn) {
    null => null,
    EarnRate(:final rate, :final pointsPerPound) => {
      'rate': rate,
      'pointsPerPound': pointsPerPound,
    },
  },
  'deliveryFee': bill.deliveryFee,
  'delivery': switch (bill.delivery) {
    null => null,
    DeliveryPriced(:final areaId, :final fee, :final isFree) => {
      'areaId': areaId,
      'state': 'ok',
      'fee': fee,
      'free': isFree,
    },
    DeliveryByPhone(:final areaId) => {'areaId': areaId, 'state': 'byPhone'},
    DeliveryClosed(:final areaId) => {'areaId': areaId, 'state': 'closed'},
    DeliveryAreaMissing(:final areaId) => {
      'areaId': areaId,
      'state': 'missing',
    },
  },
  'savings': bill.savings,
  'total': bill.total,
};

_Json _lineAnswer(String key, LineStatus status) {
  final (name, unitPrice, oldUnitPrice, outItemId) = switch (status) {
    LineOk(:final unitPrice) => ('ok', unitPrice, null, null),
    LinePriceChanged(:final unitPrice, :final oldUnitPrice) => (
      'priceChanged',
      unitPrice,
      oldUnitPrice,
      null,
    ),
    LineSoldOut(:final unitPrice) => ('soldOut', unitPrice, null, null),
    LineMealPartOut(:final unitPrice, :final outItemId) => (
      'mealPartOut',
      unitPrice,
      null,
      outItemId,
    ),
    LineRemoved() => ('removed', null, null, null),
  };
  return {
    'key': key,
    'status': name,
    'unitPrice': unitPrice,
    'oldUnitPrice': oldUnitPrice,
    'outItemId': outItemId,
  };
}

void main() {
  group('localBill', () {
    group('the cases shared with the server', () {
      for (final {'name': String name, 'input': _Json input, 'bill': _Json bill}
          in _cases) {
        test('should give the bill of the file when the case is: $name', () {
          // Act
          final result = _billOf(input);

          // Assert
          expect(_answerOf(result), bill);
        });
      }
    });

    // What only the phone meets: the server always knows the account and
    // always checks the code.
    group('the rules of the phone', () {
      final now = DateTime.utc(2026, 12, 18, 12);
      final rule = CodeRule(
        value: const AmountOff(50),
        minOrder: null,
        endsAt: DateTime.utc(2026, 12, 31),
      );

      BillRules rulesOf(CheckedCode? code) => BillRules(
        balance: const BalanceRule(available: 100, minUse: 50),
        earn: const EarnRate(rate: 3, pointsPerPound: 20),
        code: code,
      );

      CartPreview bill({String? promoCode, BillRules? rules, DateTime? at}) =>
          localBill(
            lines: const [
              (
                key: 'a',
                qty: 1,
                status: LineOk(unitPrice: 445),
                offerSaving: 0,
              ),
            ],
            promoCode: promoCode,
            rules: rules,
            useBalance: true,
            freeDeliveryMinOrder: null,
            delivery: null,
            now: at ?? now,
          );

      test('should have no balance and no points when there are no rules', () {
        // Act
        final result = bill();

        // Assert
        expect(
          (result.balance, result.points, result.earn, result.total),
          (null, null, null, 445),
        );
      });

      test('should be the bill with no code when the code was not checked', () {
        // Act
        final result = bill(promoCode: 'HIKA', rules: rulesOf(null));

        // Assert
        expect(result, bill(rules: rulesOf(null)));
        expect((result.code, result.codeRule), (null, null));
      });

      test('should be the bill with no code when there are no rules yet', () {
        // Act
        final result = bill(promoCode: 'HIKA');

        // Assert
        expect(result, bill());
      });

      test('should take nothing off when the rule is of another code', () {
        // Act
        final result = bill(
          promoCode: 'HIKA',
          rules: rulesOf(GoodCode(code: 'OTHER', rule: rule)),
        );

        // Assert
        expect(result, bill(rules: rulesOf(null)));
      });

      test('should take nothing off when the code left the cart', () {
        // Act
        final result = bill(
          rules: rulesOf(GoodCode(code: 'HIKA', rule: rule)),
        );

        // Assert
        expect(result, bill(rules: rulesOf(null)));
      });

      test('should keep the refusal when the server said the code ended', () {
        // Arrange
        final refusal = CodeExpired(
          code: 'HIKA',
          endsAt: DateTime.utc(2026, 12),
        );

        // Act
        final result = bill(
          promoCode: 'HIKA',
          rules: rulesOf(RefusedCode(refusal)),
        );

        // Assert
        expect((result.code, result.codeRule), (refusal, null));
      });

      test('should end the code at its instant when the times are local', () {
        // Arrange
        final localRule = CodeRule(
          value: rule.value,
          minOrder: null,
          endsAt: now.toLocal(),
        );

        // Act
        final result = bill(
          promoCode: 'HIKA',
          rules: rulesOf(GoodCode(code: 'HIKA', rule: localRule)),
        );

        // Assert
        expect(result.code, CodeExpired(code: 'HIKA', endsAt: now.toLocal()));
      });
    });
  });
}
