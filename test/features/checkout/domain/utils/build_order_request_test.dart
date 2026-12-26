import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/features/address/domain/entities/delivery_place.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_options.dart';
import 'package:hika_app/features/checkout/domain/entities/order_request.dart';
import 'package:hika_app/features/checkout/domain/utils/build_order_request.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';

const _open = AsapOk(minutes: 45);
const _address = AddressPlace(addressId: 'home', areaId: 'city-a');
const _phone = '01012345678';

final _pizza = ItemLine(
  itemId: 'pizza',
  name: 'بيتزا',
  qty: 2,
  unitPrice: 170,
  note: 'بدون بصل',
);
final _feteer = ItemLine(itemId: 'feteer', name: 'فطير', qty: 1, unitPrice: 90);
final _meal = MealLine(
  mealId: 'family',
  name: 'وجبة عائلية',
  picks: const [
    MealPick(itemId: 'pizza'),
    MealPick(itemId: 'cola'),
  ],
  qty: 1,
  unitPrice: 300,
);
final _cola = ItemLine(itemId: 'cola', name: 'كولا', qty: 3, unitPrice: 15);

final _slot = TimeSlot(
  start: DateTime.utc(2026, 12, 22, 8),
  from: 10 * 60,
  to: 11 * 60,
);

CheckoutOptions _options({
  PlaceState place = PlaceState.ok,
  AsapState asap = _open,
  List<TimeSlot> slots = const [],
}) => CheckoutOptions(
  place: place,
  asap: asap,
  days: [
    SlotDay(day: SlotDayKind.today, date: DateTime(2026, 12, 22), slots: slots),
  ],
);

CheckoutDraft _draft({
  CheckoutMethod method = CheckoutMethod.delivery,
  DeliveryPlace place = _address,
  TimeChoice time = const AsapChoice(),
  String? phone = _phone,
  PaymentMethod payment = PaymentMethod.cash,
}) => CheckoutDraft(
  method: method,
  place: place,
  time: time,
  phone: phone,
  payment: payment,
);

/// A bill with every line of [cart] ok at its own price, unless [lines] says
/// otherwise.
CartPreview _preview({
  Map<String, LineStatus>? lines,
  CodeState? code,
  BalanceState? balance,
  int? deliveryFee = 25,
}) => CartPreview(
  lines:
      lines ??
      {
        _pizza.key: const LineOk(unitPrice: 170),
        _feteer.key: const LineOk(unitPrice: 90),
      },
  subtotal: 0,
  code: code,
  codeRule: null,
  freeDelivery: null,
  balance: balance,
  points: null,
  earn: null,
  deliveryFee: deliveryFee,
  delivery: null,
  savings: 0,
  total: 0,
);

OrderRequest _build({
  Cart? cart,
  CartPreview? preview,
  CheckoutDraft? draft,
  CheckoutOptions? options,
}) => buildOrderRequest(
  id: 'order-1',
  cart: cart ?? Cart(lines: [_pizza, _feteer]),
  preview: preview ?? _preview(),
  draft: draft ?? _draft(),
  options: options ?? _options(),
);

void main() {
  group('buildOrderRequest', () {
    group('lines', () {
      test('should send a changed price at the new one', () {
        final request = _build(
          preview: _preview(
            lines: {
              _pizza.key: const LinePriceChanged(
                unitPrice: 180,
                oldUnitPrice: 170,
              ),
              _feteer.key: const LineOk(unitPrice: 90),
            },
          ),
        );

        expect(request.lines.first.unitPrice, 180);
        expect(request.lines.first.qty, 2);
      });

      test('should not send a sold out line', () {
        final request = _build(
          preview: _preview(
            lines: {
              _pizza.key: const LineSoldOut(unitPrice: 170),
              _feteer.key: const LineOk(unitPrice: 90),
            },
          ),
        );

        expect(request.lines, [_feteer]);
      });

      test('should not send a meal whose part is out', () {
        final request = _build(
          cart: Cart(lines: [_meal, _feteer]),
          preview: _preview(
            lines: {
              _meal.key: const LineMealPartOut(
                unitPrice: 300,
                outItemId: 'cola',
              ),
              _feteer.key: const LineOk(unitPrice: 90),
            },
          ),
        );

        expect(request.lines, [_feteer]);
      });

      test('should not send a removed line', () {
        final request = _build(
          preview: _preview(
            lines: {
              _pizza.key: const LineRemoved(),
              _feteer.key: const LineOk(unitPrice: 90),
            },
          ),
        );

        expect(request.lines, [_feteer]);
      });

      test('should not send a line that is missing from the bill', () {
        final request = _build(cart: Cart(lines: [_pizza, _feteer, _cola]));

        expect(request.lines, [_pizza, _feteer]);
      });

      test('should keep the cart order and the notes', () {
        final request = _build(
          cart: Cart(lines: [_cola, _pizza, _meal]),
          preview: _preview(
            lines: {
              _meal.key: const LineOk(unitPrice: 300),
              _pizza.key: const LinePriceChanged(
                unitPrice: 180,
                oldUnitPrice: 170,
              ),
              _cola.key: const LineOk(unitPrice: 15),
            },
          ),
        );

        expect(request.lines.map((line) => line.key), [
          _cola.key,
          _pizza.key,
          _meal.key,
        ]);
        expect(request.lines[1].note, 'بدون بصل');
      });
    });

    group('promo code', () {
      test('should send the code with its discount when it is applied', () {
        final request = _build(
          cart: Cart(lines: [_pizza, _feteer], promoCode: 'HIKA10'),
          preview: _preview(
            code: const CodeApplied(code: 'HIKA10', discount: 20),
          ),
        );

        expect(request.promoCode, 'HIKA10');
        expect(request.seen.discount, 20);
      });

      test(
        'should send no code with discount 0 when it is below its minimum',
        () {
          final request = _build(
            cart: Cart(lines: [_pizza, _feteer], promoCode: 'HIKA10'),
            preview: _preview(
              code: const CodeBelowMin(code: 'HIKA10', minOrder: 500, left: 80),
            ),
          );

          expect(request.promoCode, isNull);
          expect(request.seen.discount, 0);
        },
      );

      test('should send no code with discount 0 when it is expired', () {
        final request = _build(
          cart: Cart(lines: [_pizza, _feteer], promoCode: 'HIKA10'),
          preview: _preview(
            code: CodeExpired(
              code: 'HIKA10',
              endsAt: DateTime.utc(2026, 12, 5),
            ),
          ),
        );

        expect(request.promoCode, isNull);
        expect(request.seen.discount, 0);
      });

      for (final (name, code) in [
        ('it was not found', const CodeNotFound(code: 'HIKA10')),
        ('it was used before', const CodeUsed(code: 'HIKA10')),
      ]) {
        test('should send no code with discount 0 when $name', () {
          final request = _build(
            cart: Cart(lines: [_pizza, _feteer], promoCode: 'HIKA10'),
            preview: _preview(code: code),
          );

          expect(request.promoCode, isNull);
          expect(request.seen.discount, 0);
        });
      }

      test('should send the code with discount 0 when it was not checked '
          'yet', () {
        final request = _build(
          cart: Cart(lines: [_pizza, _feteer], promoCode: 'HIKA10'),
          preview: _preview(),
        );

        expect(request.promoCode, 'HIKA10');
        expect(request.seen.discount, 0);
      });

      test('should send no code with discount 0 when the cart has none', () {
        final request = _build();

        expect(request.promoCode, isNull);
        expect(request.seen.discount, 0);
      });
    });

    group('balance', () {
      test('should use the balance with its amount when the bill used it', () {
        final request = _build(
          preview: _preview(
            balance: const BalanceState(
              available: 30,
              minUse: 10,
              applied: 17,
              left: 13,
            ),
          ),
        );

        expect(request.useBalance, isTrue);
        expect(request.seen.balance, 17);
      });

      test('should not use the balance when it is on but too low', () {
        final request = _build(
          preview: _preview(
            balance: const BalanceState(
              available: 5,
              minUse: 10,
              applied: 0,
              left: 5,
            ),
          ),
        );

        expect(request.useBalance, isFalse);
        expect(request.seen.balance, 0);
      });

      test('should not use the balance when there is none', () {
        final request = _build();

        expect(request.useBalance, isFalse);
        expect(request.seen.balance, 0);
      });
    });

    group('delivery fee and time', () {
      test('should send the fee the bill showed', () {
        final request = _build(preview: _preview(deliveryFee: 30));

        expect(request.seen.deliveryFee, 30);
      });

      test('should send fee 0 when the delivery is free', () {
        final request = _build(preview: _preview(deliveryFee: 0));

        expect(request.seen.deliveryFee, 0);
      });

      test(
        'should send no fee and as soon as possible when the area is by phone',
        () {
          final request = _build(
            preview: _preview(deliveryFee: null),
            draft: _draft(time: SlotChoice(_slot)),
            options: _options(place: PlaceState.byPhone),
          );

          expect(request.seen.deliveryFee, isNull);
          expect(request.time, const AsapChoice());
        },
      );

      for (final (state, asap) in const [
        ('closed by its hours', AsapClosed(opensAt: 11 * 60)),
        ('closed by hand', AsapClosed(opensAt: null)),
      ]) {
        for (final (choice, time) in [
          ('nothing chosen', const NoTime(lost: null)),
          ('a lost time', const NoTime(lost: TimeLostReason.closed)),
          ('a kept slot', SlotChoice(_slot)),
        ]) {
          test('should send as soon as possible when a by phone area is $state '
              'with $choice', () {
            final request = _build(
              preview: _preview(deliveryFee: null),
              draft: _draft(time: time),
              options: _options(place: PlaceState.byPhone, asap: asap),
            );

            expect(request.time, const AsapChoice());
          });
        }
      }

      test('should keep a slot on a priced area', () {
        final request = _build(
          draft: _draft(time: SlotChoice(_slot)),
          options: _options(slots: [_slot]),
        );

        expect(request.time, SlotChoice(_slot));
      });

      test('should send as soon as possible when it was chosen', () {
        final request = _build();

        expect(request.time, const AsapChoice());
      });
    });

    group('address and method', () {
      test('should send the address id and delivery for a saved address', () {
        final request = _build();

        expect(request.method, CheckoutMethod.delivery);
        expect(request.addressId, 'home');
      });

      test('should send no address and no fee for a pickup', () {
        final request = _build(
          draft: _draft(method: CheckoutMethod.pickup, place: const NoPlace()),
          preview: _preview(deliveryFee: null),
        );

        expect(request.method, CheckoutMethod.pickup);
        expect(request.addressId, isNull);
        expect(request.seen.deliveryFee, isNull);
      });

      test('should throw ArgumentError when a delivery has only an area', () {
        expect(
          () => _build(draft: _draft(place: const AreaPlace('city-a'))),
          throwsArgumentError,
        );
      });
    });

    group('phone and payment', () {
      test('should clean Arabic digits and spaces from the phone', () {
        final request = _build(draft: _draft(phone: '٠١٠ ١٢٣٤ ٥٦٧٨'));

        expect(request.phone, '01012345678');
      });

      test('should throw ArgumentError when the phone breaks the rules', () {
        expect(() => _build(draft: _draft(phone: '0123')), throwsArgumentError);
      });

      test('should not put the phone in the error when it is bad', () {
        expect(
          () => _build(draft: _draft(phone: '0123 bad')),
          throwsA(
            isA<ArgumentError>().having(
              (error) => error.toString(),
              'message',
              isNot(contains('0123')),
            ),
          ),
        );
      });

      test('should send the chosen payment', () {
        final request = _build(
          draft: _draft(payment: PaymentMethod.vodafoneCash),
        );

        expect(request.payment, PaymentMethod.vodafoneCash);
      });
    });

    group('blocked draft', () {
      test('should throw ArgumentError when no time is chosen', () {
        expect(
          () => _build(draft: _draft(time: const NoTime(lost: null))),
          throwsArgumentError,
        );
      });

      test('should throw ArgumentError when every line is out', () {
        expect(
          () => _build(
            preview: _preview(
              lines: {
                _pizza.key: const LineSoldOut(unitPrice: 170),
                _feteer.key: const LineRemoved(),
              },
            ),
          ),
          throwsArgumentError,
        );
      });

      test('should throw ArgumentError when the phone is missing', () {
        expect(() => _build(draft: _draft(phone: null)), throwsArgumentError);
      });

      test('should name the block in the error', () {
        expect(
          () => _build(draft: _draft(place: const NoPlace())),
          throwsA(
            isA<ArgumentError>().having(
              (error) => error.message,
              'message',
              contains('noAddress'),
            ),
          ),
        );
      });
    });

    test('should carry the id', () {
      final request = _build();

      expect(request.id, 'order-1');
    });
  });
}
