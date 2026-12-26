import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/delivery_place.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
import 'package:hika_app/features/app_config/domain/entities/opening_hours.dart';
import 'package:hika_app/features/auth/domain/usecases/get_account_phone.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_options.dart';
import 'package:hika_app/features/checkout/domain/entities/order_change.dart';
import 'package:hika_app/features/checkout/domain/entities/order_request.dart';
import 'package:hika_app/features/checkout/domain/entities/place_order_result.dart';
import 'package:hika_app/features/checkout/domain/utils/build_order_request.dart';
import 'package:hika_app/features/checkout/domain/utils/checkout_times.dart';
import 'package:hika_app/features/checkout/domain/utils/draft_rules.dart';
import 'package:hika_app/features/checkout/presentation/bloc/checkout_bloc.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';
import 'package:mocktail/mocktail.dart';

class _MockGetAccountPhone extends Mock implements GetAccountPhone {}

const _uid = 'u1';
const _phone = '01012345678';
const _otherPhone = '01111111111';
const _home = AddressPlace(addressId: 'home', areaId: 'city-a');
const _work = AddressPlace(addressId: 'work', areaId: 'city-a');
const _far = AddressPlace(addressId: 'far', areaId: 'village-d');
const _fresh = NoTime(lost: null);
const CartBillView _cartBill = (
  cart: Cart.empty,
  useBalance: false,
  bill: null,
  pickupBill: null,
);

CartBillView _view(
  Cart cart, {
  CartPreview? bill,
  CartPreview? pickupBill,
  bool useBalance = false,
}) => (cart: cart, useBalance: useBalance, bill: bill, pickupBill: pickupBill);

ItemLine _pizza(int qty, {int unitPrice = 100}) =>
    ItemLine(itemId: 'i1', name: 'بيتزا', qty: qty, unitPrice: unitPrice);
final _feteer = ItemLine(itemId: 'i2', name: 'فطير', qty: 1, unitPrice: 80);
final _cart1 = Cart(lines: [_pizza(1), _feteer]);
final _cart2 = Cart(lines: [_pizza(2), _feteer]);

CartPreview _preview(int total, [Map<String, LineStatus> lines = const {}]) =>
    CartPreview(
      lines: lines,
      subtotal: total,
      code: null,
      codeRule: null,
      freeDelivery: null,
      balance: null,
      points: null,
      earn: null,
      deliveryFee: null,
      delivery: null,
      savings: 0,
      total: total,
    );

/// The bills of the cart: with the delivery fee in, and for a pickup.
final _deliveryBill = _preview(200);
final _pickupBill = _preview(180);

/// The bills of the cart after it changed.
final _deliveryBill2 = _preview(300);
final _pickupBill2 = _preview(280);

/// Marks a helper argument that was not passed.
const Object _unset = Object();

/// 12:00 م of 22 Dec 2026 in Cairo (UTC+2).
final _noon = DateTime.utc(2026, 12, 22, 10);

/// Open from 11:00 ص to 11:00 م, a pickup in 20 minutes.
AppConfig _config({
  OpeningHours? hours = const OpeningHours(opens: 11 * 60, closes: 23 * 60),
  bool closedNow = false,
  int? pickupMinutes = 20,
}) => AppConfig(
  minSupportedVersion: '1.0.0',
  latestVersion: '1.0.0',
  isUnderMaintenance: false,
  openingHours: hours,
  closedNow: closedNow,
  pickupMinutes: pickupMinutes,
);

DeliveryArea _area({
  String id = 'city-a',
  bool isOpen = true,
  AreaFee fee = const FixedFee(amount: 20, minutes: 45),
}) => DeliveryArea(
  id: id,
  name: 'المدينة',
  group: AreaGroup.city,
  fee: fee,
  isOpen: isOpen,
  center: const GeoLocation(lat: 27.1, lng: 29.2),
  limitKm: 3,
);

final _byPhoneArea = _area(fee: const FeeByPhone(minutes: null));
final _farArea = _area(
  id: 'village-d',
  fee: const FixedFee(amount: 40, minutes: 90),
);

CheckoutArea _live(DeliveryArea area) => (area: area, isPending: false);

/// No place is chosen, or the area is gone.
const CheckoutArea _noArea = (area: null, isPending: false);
const CheckoutArea _pendingArea = (area: null, isPending: true);

/// A Cairo slot at [hour] o'clock on 22 Dec 2026 (UTC+2).
TimeSlot _slot(int hour) => TimeSlot(
  start: DateTime.utc(2026, 12, 22, hour - 2),
  from: hour * 60,
  to: hour * 60 + 30,
);

/// What can be chosen for [place] in [area], or for a pickup.
CheckoutOptions _options({
  CheckoutMethod method = CheckoutMethod.delivery,
  DeliveryPlace place = _home,
  DeliveryArea? area,
  bool isGone = false,
  AppConfig? config,
  DateTime? now,
}) => checkoutOptionsOf(
  config: config ?? _config(),
  method: method,
  delivery: switch (place.areaId) {
    final areaId? => (areaId: areaId, area: isGone ? null : area ?? _area()),
    null => null,
  },
  now: now ?? _noon,
)!;

CheckoutDraft _draft({
  CheckoutMethod method = CheckoutMethod.delivery,
  DeliveryPlace place = _home,
  TimeChoice time = const AsapChoice(),
  String? phone,
  PaymentMethod payment = PaymentMethod.cash,
}) => CheckoutDraft(
  method: method,
  place: place,
  time: time,
  phone: phone,
  payment: payment,
);

({CheckoutOutcome kind, int seq}) _outcome(
  CheckoutOutcome kind, [
  int seq = 1,
]) => (kind: kind, seq: seq);

CheckoutState _loading(CheckoutDraft draft) => CheckoutState(draft: draft);

CheckoutState _ready(CheckoutDraft draft, CheckoutOptions options) =>
    CheckoutState(draft: draft, options: options, times: CheckoutLoad.ready);

CheckoutState _without(CheckoutDraft draft, CheckoutLoad times) =>
    CheckoutState(draft: draft, times: times);

void main() {
  late _MockGetAccountPhone mockGetAccountPhone;

  /// The clock of the phone.
  late DateTime now;

  /// The first slot of the city at noon, gone half an hour later.
  final slot13 = _slot(13);
  final slot14 = _slot(14);
  final halfPastNoon = _noon.add(const Duration(minutes: 30));
  final cityOptions = _options();
  final cityOptionsLater = _options(now: halfPastNoon);
  final pickupOptions = _options(method: CheckoutMethod.pickup);

  setUp(() {
    now = _noon;
    mockGetAccountPhone = _MockGetAccountPhone();
    // The account phone gets no answer unless the test gives one.
    when(() => mockGetAccountPhone(any()))
        .thenAnswer((_) => Completer<ApiResult<String>>().future);
  });

  CheckoutBloc buildBloc() =>
      CheckoutBloc(mockGetAccountPhone, clock: () => now);

  void stubPhone(ApiResult<String> result) {
    when(() => mockGetAccountPhone(_uid)).thenAnswer((_) async => result);
  }

  /// The account phone comes only when the completer is completed.
  Completer<ApiResult<String>> stubPhoneSlow() {
    final answer = Completer<ApiResult<String>>();
    when(() => mockGetAccountPhone(_uid)).thenAnswer((_) => answer.future);
    return answer;
  }

  CheckoutStarted started({
    DeliveryPlace place = _home,
    CheckoutArea? area,
    CheckoutMethod method = CheckoutMethod.delivery,
    CartBillView cartBill = _cartBill,
  }) => CheckoutStarted(
    uid: _uid,
    place: place,
    area: area ?? (place is NoPlace ? _noArea : _live(_area())),
    method: method,
    cartBill: cartBill,
  );

  /// Starts the page, with the config right after it as the page sends it,
  /// and waits for the times: two states.
  Future<void> startedAnswered(
    CheckoutBloc bloc, {
    DeliveryPlace place = _home,
    CheckoutArea? area,
    CheckoutMethod method = CheckoutMethod.delivery,
    CartBillView cartBill = _cartBill,
    AppConfig? config,
  }) async {
    bloc
      ..add(
        started(place: place, area: area, method: method, cartBill: cartBill),
      )
      ..add(CheckoutConfigChanged(config ?? _config()));
    await bloc.stream.firstWhere((s) => s.times != CheckoutLoad.loading);
  }

  /// Starts on [method] with the bills of the cart, then waits for the times.
  Future<void> startedPriced(
    CheckoutBloc bloc, {
    CheckoutMethod method = CheckoutMethod.delivery,
  }) => startedAnswered(
    bloc,
    method: method,
    cartBill: _view(_cart1, bill: _deliveryBill, pickupBill: _pickupBill),
  );

  /// The delivery state with the cart's bill, the times ready. Pass
  /// `bill: null` for none.
  CheckoutState delivered({Cart? cart, Object? bill = _unset}) =>
      _ready(_draft(), cityOptions).copyWith(
        cart: cart ?? _cart1,
        bill: identical(bill, _unset) ? _deliveryBill : bill,
      );

  /// The pickup state with [bill], the times ready.
  CheckoutState pickedUp({Cart? cart, CartPreview? bill}) => _ready(
    _draft(method: CheckoutMethod.pickup),
    pickupOptions,
  ).copyWith(cart: cart ?? _cart1, bill: bill ?? _pickupBill);

  group('CheckoutBloc', () {
    test('should start loading with an empty delivery draft', () {
      // Arrange
      final bloc = buildBloc();
      addTearDown(bloc.close);

      // Assert
      expect(bloc.state, const CheckoutState());
      expect(bloc.state.draft.method, CheckoutMethod.delivery);
      expect(bloc.state.draft.place, const NoPlace());
      expect(bloc.state.draft.time, _fresh);
      expect(bloc.state.times, CheckoutLoad.loading);
    });

    group('CheckoutStarted', () {
      blocTest<CheckoutBloc, CheckoutState>(
        'should have the delivery times and a settled draft as soon as the '
        'config is here',
        build: buildBloc,
        act: startedAnswered,
        expect: () => [
          _loading(_draft(time: _fresh)),
          _ready(_draft(), cityOptions),
        ],
        verify: (bloc) {
          final options = bloc.state.options!;
          expect(options.asap, const AsapOk(minutes: 45));
          expect(options.days.first.slots.first, slot13);
        },
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should have the pickup times when started on pickup',
        build: buildBloc,
        act: (bloc) => startedAnswered(bloc, method: CheckoutMethod.pickup),
        skip: 1,
        expect: () => [
          _ready(_draft(method: CheckoutMethod.pickup), pickupOptions),
        ],
        verify: (bloc) =>
            expect(bloc.state.options!.asap, const AsapOk(minutes: 20)),
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should wait for the area then have its times when it is not here',
        build: buildBloc,
        act: (bloc) => bloc
          ..add(started(area: _pendingArea))
          ..add(CheckoutConfigChanged(_config()))
          ..add(CheckoutPlaceChanged(place: _home, area: _live(_area()))),
        expect: () => [
          _loading(_draft(time: _fresh)),
          _ready(_draft(), cityOptions),
        ],
      );
    });

    group('config', () {
      blocTest<CheckoutBloc, CheckoutState>(
        'should wait while the config is on its way',
        build: buildBloc,
        act: (bloc) => bloc
          ..add(started())
          ..add(const CheckoutConfigAsked()),
        expect: () => [_loading(_draft(time: _fresh))],
      );

      for (final (name, method, config) in [
        ('the config could not be read', CheckoutMethod.delivery, null),
        ('there are no hours', CheckoutMethod.delivery, _config(hours: null)),
        (
          'a pickup has no minutes',
          CheckoutMethod.pickup,
          _config(pickupMinutes: null),
        ),
      ]) {
        blocTest<CheckoutBloc, CheckoutState>(
          'should show failed when $name',
          build: buildBloc,
          act: (bloc) => bloc
            ..add(started(method: method))
            ..add(CheckoutConfigChanged(config)),
          skip: 1,
          expect: () => [
            _without(_draft(method: method, time: _fresh), CheckoutLoad.failed),
          ],
        );
      }

      blocTest<CheckoutBloc, CheckoutState>(
        'should wait then have the times when a broken config is read again',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc, config: _config(hours: null));
          bloc
            ..add(const CheckoutConfigAsked())
            ..add(CheckoutConfigChanged(_config()));
        },
        skip: 2,
        expect: () => [
          _loading(_draft(time: _fresh)),
          _ready(_draft(), cityOptions),
        ],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should have the new times in one state when the config changes',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc.add(CheckoutConfigChanged(_config(closedNow: true)));
        },
        skip: 2,
        expect: () => [
          _ready(
            _draft(time: const NoTime(lost: TimeLostReason.closed)),
            _options(config: _config(closedNow: true)),
          ),
        ],
      );
    });

    group('CheckoutMethodChosen', () {
      blocTest<CheckoutBloc, CheckoutState>(
        'should have the pickup times in the same state when pickup is chosen',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc.add(const CheckoutMethodChosen(CheckoutMethod.pickup));
        },
        skip: 2,
        expect: () => [
          _ready(_draft(method: CheckoutMethod.pickup), pickupOptions),
        ],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should do nothing when the same method is chosen',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc.add(const CheckoutMethodChosen(CheckoutMethod.delivery));
        },
        skip: 2,
        expect: () => <CheckoutState>[],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should keep the address and have its times when back to delivery',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc
            ..add(const CheckoutMethodChosen(CheckoutMethod.pickup))
            ..add(const CheckoutMethodChosen(CheckoutMethod.delivery));
        },
        skip: 3,
        expect: () => [_ready(_draft(), cityOptions)],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should keep a slot that pickup has too',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc
            ..add(CheckoutTimeChosen(SlotChoice(slot14)))
            ..add(const CheckoutMethodChosen(CheckoutMethod.pickup));
        },
        skip: 3,
        expect: () => [
          _ready(
            _draft(method: CheckoutMethod.pickup, time: SlotChoice(slot14)),
            pickupOptions,
          ),
        ],
      );
    });

    group('CheckoutPlaceChanged', () {
      blocTest<CheckoutBloc, CheckoutState>(
        'should have the times of the new area in the same state',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc.add(CheckoutPlaceChanged(place: _far, area: _live(_farArea)));
        },
        skip: 2,
        expect: () => [
          _ready(_draft(place: _far), _options(place: _far, area: _farArea)),
        ],
        verify: (bloc) =>
            expect(bloc.state.options!.asap, const AsapOk(minutes: 90)),
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should wait for the live data of another area then have its times',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc
            ..add(const CheckoutPlaceChanged(place: _far, area: _pendingArea))
            ..add(CheckoutPlaceChanged(place: _far, area: _live(_farArea)));
        },
        skip: 2,
        expect: () => [
          _loading(_draft(place: _far)),
          _ready(_draft(place: _far), _options(place: _far, area: _farArea)),
        ],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should keep the last live area when its live data fails later',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc.add(
            const CheckoutPlaceChanged(place: _home, area: _pendingArea),
          );
        },
        skip: 2,
        expect: () => <CheckoutState>[],
        verify: (bloc) => expect(bloc.state, _ready(_draft(), cityOptions)),
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should keep the times when another address of the same area is '
        'chosen',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc.add(CheckoutPlaceChanged(place: _work, area: _live(_area())));
        },
        skip: 2,
        expect: () => [_ready(_draft(place: _work), cityOptions)],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should show the area closed when the live area closed',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc.add(
            CheckoutPlaceChanged(
              place: _home,
              area: _live(_area(isOpen: false)),
            ),
          );
        },
        skip: 2,
        expect: () => [_ready(_draft(), _options(area: _area(isOpen: false)))],
        verify: (bloc) => expect(bloc.state.options!.place, PlaceState.closed),
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should show the area missing when it was removed',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc.add(const CheckoutPlaceChanged(place: _home, area: _noArea));
        },
        skip: 2,
        expect: () => [_ready(_draft(), _options(isGone: true))],
        verify: (bloc) => expect(bloc.state.options!.place, PlaceState.missing),
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should have the new times when the minutes of the live area changed',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc.add(
            CheckoutPlaceChanged(
              place: _home,
              area: _live(_area(fee: const FixedFee(amount: 20, minutes: 60))),
            ),
          );
        },
        skip: 2,
        expect: () => [
          _ready(
            _draft(),
            _options(area: _area(fee: const FixedFee(amount: 20, minutes: 60))),
          ),
        ],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should change nothing when the same place comes with the same live '
        'area',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc.add(CheckoutPlaceChanged(place: _home, area: _live(_area())));
        },
        skip: 2,
        expect: () => <CheckoutState>[],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should keep the place and the pickup times when it changes on pickup',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc, method: CheckoutMethod.pickup);
          bloc.add(const CheckoutPlaceChanged(place: _far, area: _pendingArea));
        },
        skip: 2,
        expect: () => [
          _ready(
            _draft(method: CheckoutMethod.pickup, place: _far),
            pickupOptions,
          ),
        ],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should have the new live area on the way back to delivery when it '
        'changed while on pickup',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc, method: CheckoutMethod.pickup);
          bloc
            ..add(CheckoutPlaceChanged(place: _home, area: _live(_byPhoneArea)))
            ..add(const CheckoutMethodChosen(CheckoutMethod.delivery));
        },
        skip: 2,
        expect: () => [_ready(_draft(), _options(area: _byPhoneArea))],
      );
    });

    group('CheckoutTimesAsked', () {
      blocTest<CheckoutBloc, CheckoutState>(
        'should work the times out for the moment they are asked at',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          now = halfPastNoon;
          bloc.add(const CheckoutTimesAsked());
        },
        skip: 2,
        expect: () => [_ready(_draft(), cityOptionsLater)],
      );
    });

    group('lost choice', () {
      blocTest<CheckoutBloc, CheckoutState>(
        'should keep the reason until the customer chooses when the slot '
        'went',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc.add(CheckoutTimeChosen(SlotChoice(slot13)));
          await pumpEventQueue();
          now = halfPastNoon;
          bloc.add(const CheckoutTimesAsked());
          await pumpEventQueue();
          now = _noon;
          bloc
            ..add(const CheckoutTimesAsked())
            ..add(const CheckoutTimeChosen(AsapChoice()));
        },
        skip: 2,
        expect: () => [
          _ready(_draft(time: SlotChoice(slot13)), cityOptions),
          _ready(
            _draft(time: const NoTime(lost: TimeLostReason.slotGone)),
            cityOptionsLater,
          ),
          _ready(
            _draft(time: const NoTime(lost: TimeLostReason.slotGone)),
            cityOptions,
          ),
          _ready(_draft(), cityOptions),
        ],
      );
    });

    group('CheckoutTimeChosen', () {
      blocTest<CheckoutBloc, CheckoutState>(
        'should choose the slot and keep the transfer',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc
            ..add(const CheckoutPaymentChosen(PaymentMethod.vodafoneCash))
            ..add(CheckoutTimeChosen(SlotChoice(slot14)));
        },
        skip: 3,
        expect: () => [
          _ready(
            _draft(
              time: SlotChoice(slot14),
              payment: PaymentMethod.vodafoneCash,
            ),
            cityOptions,
          ),
        ],
      );
    });

    group('CheckoutPaymentChosen', () {
      blocTest<CheckoutBloc, CheckoutState>(
        'should choose the transfer when it is possible',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc.add(const CheckoutPaymentChosen(PaymentMethod.instapay));
        },
        skip: 2,
        expect: () => [
          _ready(_draft(payment: PaymentMethod.instapay), cityOptions),
        ],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should stay on cash when the area pays by phone',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc, area: _live(_byPhoneArea));
          bloc.add(const CheckoutPaymentChosen(PaymentMethod.instapay));
        },
        skip: 2,
        expect: () => <CheckoutState>[],
        verify: (bloc) => expect(bloc.state.draft.payment, PaymentMethod.cash),
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should fall back to cash by itself when the area is by phone now',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc
            ..add(const CheckoutPaymentChosen(PaymentMethod.vodafoneCash))
            ..add(
              CheckoutPlaceChanged(place: _home, area: _live(_byPhoneArea)),
            );
        },
        skip: 3,
        expect: () => [_ready(_draft(), _options(area: _byPhoneArea))],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should choose the transfer again when a fixed fee area comes after '
        'a by phone one',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc, area: _live(_byPhoneArea));
          bloc
            ..add(CheckoutPlaceChanged(place: _home, area: _live(_area())))
            ..add(const CheckoutPaymentChosen(PaymentMethod.instapay));
        },
        skip: 3,
        expect: () => [
          _ready(_draft(payment: PaymentMethod.instapay), cityOptions),
        ],
        verify: (bloc) => expect(bloc.state.transferBlock, isNull),
      );
    });

    group('CheckoutCartBillChanged', () {
      blocTest<CheckoutBloc, CheckoutState>(
        'should open on the bill of the cart',
        build: buildBloc,
        act: startedPriced,
        expect: () => [
          _loading(_draft(time: _fresh))
              .copyWith(cart: _cart1, bill: _deliveryBill),
          delivered(),
        ],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should open on the pickup bill of the cart when started on pickup',
        build: buildBloc,
        act: (bloc) => startedPriced(bloc, method: CheckoutMethod.pickup),
        skip: 1,
        expect: () => [pickedUp()],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should have no bill until the cart has one when the area is not here',
        build: buildBloc,
        act: (bloc) async {
          await startedPriced(bloc);
          bloc
            ..add(
              CheckoutCartBillChanged(_view(_cart1, pickupBill: _pickupBill)),
            )
            ..add(
              CheckoutCartBillChanged(
                _view(_cart1, bill: _deliveryBill2, pickupBill: _pickupBill),
              ),
            );
        },
        skip: 2,
        expect: () => [delivered(bill: null), delivered(bill: _deliveryBill2)],
      );

      for (final (method, state) in [
        (
          CheckoutMethod.delivery,
          () => delivered(cart: _cart2, bill: _deliveryBill2),
        ),
        (
          CheckoutMethod.pickup,
          () => pickedUp(cart: _cart2, bill: _pickupBill2),
        ),
      ]) {
        blocTest<CheckoutBloc, CheckoutState>(
          'should show the new bill in one state when the cart changes on '
          '${method.name}',
          build: buildBloc,
          act: (bloc) async {
            await startedPriced(bloc, method: method);
            bloc.add(
              CheckoutCartBillChanged(
                _view(_cart2, bill: _deliveryBill2, pickupBill: _pickupBill2),
              ),
            );
          },
          skip: 2,
          expect: () => [state()],
        );
      }

      blocTest<CheckoutBloc, CheckoutState>(
        'should show the bill of the method in one state when it moves to '
        'pickup and back',
        build: buildBloc,
        act: (bloc) async {
          await startedPriced(bloc);
          bloc
            ..add(const CheckoutMethodChosen(CheckoutMethod.pickup))
            ..add(const CheckoutMethodChosen(CheckoutMethod.delivery));
        },
        skip: 2,
        expect: () => [pickedUp(), delivered()],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should show the latest delivery bill on the way back when it came on '
        'pickup',
        build: buildBloc,
        act: (bloc) async {
          await startedPriced(bloc, method: CheckoutMethod.pickup);
          bloc
            ..add(
              CheckoutCartBillChanged(
                _view(_cart1, bill: _deliveryBill2, pickupBill: _pickupBill),
              ),
            )
            ..add(const CheckoutMethodChosen(CheckoutMethod.delivery));
        },
        skip: 2,
        expect: () => [delivered(bill: _deliveryBill2)],
      );
    });

    group('account phone', () {
      blocTest<CheckoutBloc, CheckoutState>(
        'should make the account phone the phone of the draft when it arrives',
        build: buildBloc,
        act: (bloc) async {
          final answer = stubPhoneSlow();
          await startedAnswered(bloc);
          answer.complete(const ApiSuccess(_phone));
        },
        skip: 2,
        expect: () => [
          _ready(
            _draft(phone: _phone),
            cityOptions,
          ).copyWith(accountPhone: const AccountPhoneKnown(_phone)),
        ],
        verify: (_) => verify(() => mockGetAccountPhone(_uid)).called(1),
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should keep a phone chosen before the account phone arrives',
        build: buildBloc,
        act: (bloc) async {
          final answer = stubPhoneSlow();
          await startedAnswered(bloc);
          bloc.add(const CheckoutPhoneChosen(_otherPhone));
          await Future<void>.delayed(Duration.zero);
          answer.complete(const ApiSuccess(_phone));
        },
        skip: 3,
        expect: () => [
          _ready(
            _draft(phone: _otherPhone),
            cityOptions,
          ).copyWith(accountPhone: const AccountPhoneKnown(_phone)),
        ],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should tell there is no account phone when the account has no '
        'profile',
        setUp: () {
          stubPhone(const ApiFailure(NotFoundFailure()));
        },
        build: buildBloc,
        act: startedAnswered,
        skip: 2,
        expect: () => [
          _ready(
            _draft(),
            cityOptions,
          ).copyWith(accountPhone: const AccountPhoneNone()),
        ],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should tell the account phone is unknown when it could not be read',
        setUp: () {
          stubPhone(const ApiFailure(ServerFailure()));
        },
        build: buildBloc,
        act: startedAnswered,
        skip: 2,
        expect: () => [
          _ready(
            _draft(),
            cityOptions,
          ).copyWith(accountPhone: const AccountPhoneUnknown()),
        ],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should know the account phone when asked again after the phone step',
        build: buildBloc,
        act: (bloc) async {
          stubPhone(const ApiFailure(NotFoundFailure()));
          await startedAnswered(bloc);
          await bloc.stream.firstWhere(
            (s) => s.accountPhone == const AccountPhoneNone(),
          );
          stubPhone(const ApiSuccess(_phone));
          bloc.add(const CheckoutPhoneAsked());
        },
        skip: 3,
        expect: () => [
          _ready(_draft(), cityOptions),
          _ready(
            _draft(phone: _phone),
            cityOptions,
          ).copyWith(accountPhone: const AccountPhoneKnown(_phone)),
        ],
        verify: (_) => verify(() => mockGetAccountPhone(_uid)).called(2),
      );
    });

    group('CheckoutPhoneChosen', () {
      blocTest<CheckoutBloc, CheckoutState>(
        'should set the phone of the draft at once',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc.add(const CheckoutPhoneChosen(_otherPhone));
        },
        skip: 2,
        expect: () => [_ready(_draft(phone: _otherPhone), cityOptions)],
      );
    });

    group('address missing', () {
      blocTest<CheckoutBloc, CheckoutState>(
        'should mark the address when a slot is asked with no place',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc.add(const CheckoutSlotWithoutPlace());
        },
        skip: 2,
        expect: () => [
          _ready(_draft(), cityOptions).copyWith(isAddressMissing: true),
        ],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should take the mark off when a saved address is chosen',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc
            ..add(const CheckoutSlotWithoutPlace())
            ..add(CheckoutPlaceChanged(place: _work, area: _live(_area())));
        },
        skip: 3,
        expect: () => [_ready(_draft(place: _work), cityOptions)],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should keep the mark when only an area is chosen',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc, place: const NoPlace());
          bloc
            ..add(const CheckoutSlotWithoutPlace())
            ..add(
              CheckoutPlaceChanged(
                place: const AreaPlace('city-a'),
                area: _live(_area()),
              ),
            );
        },
        skip: 3,
        expect: () => [
          _ready(
            _draft(place: const AreaPlace('city-a')),
            cityOptions,
          ).copyWith(isAddressMissing: true),
        ],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should take the mark off when pickup is chosen',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc
            ..add(const CheckoutSlotWithoutPlace())
            ..add(const CheckoutMethodChosen(CheckoutMethod.pickup));
        },
        skip: 3,
        expect: () => [
          _ready(_draft(method: CheckoutMethod.pickup), pickupOptions),
        ],
      );
    });

    group('CheckoutConfirmTapped', () {
      /// The cart priced line by line: nothing is out.
      final pricedBill = _preview(180, {
        _pizza(1).key: const LineOk(unitPrice: 100),
        _feteer.key: const LineOk(unitPrice: 80),
      });

      /// Starts on delivery with the priced cart and waits for the times.
      Future<void> startedBilled(
        CheckoutBloc bloc, {
        DeliveryPlace place = _home,
        CheckoutArea? area,
        AppConfig? config,
      }) => startedAnswered(
        bloc,
        place: place,
        area: area,
        config: config,
        cartBill: _view(_cart1, bill: pricedBill, pickupBill: pricedBill),
      );

      /// The delivery state with the priced cart, the times ready.
      CheckoutState billed(CheckoutDraft draft, CheckoutOptions options) =>
          _ready(draft, options).copyWith(cart: _cart1, bill: pricedBill);

      /// 10:30 م: as soon as possible does not reach the closing any more.
      final lateEvening = DateTime.utc(2026, 12, 22, 20, 30);

      /// 9:00 ص: closed until 11:00 ص.
      final beforeOpening = DateTime.utc(2026, 12, 22, 7);

      /// The delivery state with the priced cart, the times not here.
      CheckoutState unTimed(CheckoutLoad times) => _without(
        _draft(time: _fresh, phone: _phone),
        times,
      ).copyWith(cart: _cart1, bill: pricedBill);

      blocTest<CheckoutBloc, CheckoutState>(
        'should do nothing while the times are on their way',
        build: buildBloc,
        act: (bloc) async {
          bloc
            ..add(
              started(
                area: _pendingArea,
                cartBill: _view(_cart1, bill: pricedBill),
              ),
            )
            ..add(CheckoutConfigChanged(_config()))
            ..add(const CheckoutConfirmTapped());
        },
        skip: 1,
        expect: () => <CheckoutState>[],
        verify: (bloc) => expect(bloc.state.outcome, isNull),
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should do nothing while the bill has no area to take its fee from',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(
            bloc,
            cartBill: _view(_cart1, pickupBill: pricedBill),
          );
          bloc
            ..add(const CheckoutPhoneChosen(_phone))
            ..add(const CheckoutConfirmTapped());
        },
        skip: 3,
        expect: () => <CheckoutState>[],
        verify: (bloc) {
          expect(bloc.state.isBusy, isTrue);
          expect(bloc.state.outcome, isNull);
        },
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should do nothing when the cart is empty',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc, cartBill: _view(Cart.empty));
          bloc
            ..add(const CheckoutPhoneChosen(_phone))
            ..add(const CheckoutConfirmTapped());
        },
        skip: 3,
        expect: () => <CheckoutState>[],
        verify: (bloc) => expect(bloc.state.outcome, isNull),
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should mark the address and point to it first when there is no '
        'address and no phone',
        build: buildBloc,
        act: (bloc) async {
          await startedBilled(bloc, place: const NoPlace());
          bloc.add(const CheckoutConfirmTapped());
        },
        skip: 2,
        expect: () => [
          billed(
            _draft(place: const NoPlace()),
            _options(place: const NoPlace()),
          ).copyWith(
            isAddressMissing: true,
            outcome: _outcome(CheckoutOutcome.addressMissing),
          ),
        ],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should point to the place when the area is closed',
        build: buildBloc,
        act: (bloc) async {
          await startedBilled(bloc, area: _live(_area(isOpen: false)));
          bloc.add(const CheckoutConfirmTapped());
        },
        skip: 2,
        expect: () => [
          billed(
            _draft(),
            _options(area: _area(isOpen: false)),
          ).copyWith(outcome: _outcome(CheckoutOutcome.choosePlace)),
        ],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should point to the time when none is chosen',
        setUp: () => now = lateEvening,
        build: buildBloc,
        act: (bloc) async {
          await startedBilled(bloc);
          bloc.add(const CheckoutConfirmTapped());
        },
        skip: 2,
        expect: () => [
          billed(
            _draft(time: const NoTime(lost: TimeLostReason.asapEnded)),
            _options(now: lateEvening),
          ).copyWith(outcome: _outcome(CheckoutOutcome.chooseTime)),
        ],
      );

      for (final (name, choice, config, lost) in [
        (
          'the slot went at the tap',
          SlotChoice(slot14),
          null,
          TimeLostReason.slotGone,
        ),
        (
          'as soon as possible ended at the tap',
          const AsapChoice(),
          null,
          TimeLostReason.asapEnded,
        ),
        (
          'the last order passed at the tap',
          const AsapChoice(),
          _config(
            hours: const OpeningHours(
              opens: 11 * 60,
              closes: 23 * 60,
              lastOrder: 22 * 60,
            ),
          ),
          TimeLostReason.closed,
        ),
      ]) {
        blocTest<CheckoutBloc, CheckoutState>(
          'should tell the lost time and send nothing when $name',
          build: buildBloc,
          act: (bloc) async {
            await startedBilled(bloc, config: config);
            bloc
              ..add(const CheckoutPhoneChosen(_phone))
              ..add(CheckoutTimeChosen(choice));
            await pumpEventQueue();
            now = lateEvening;
            bloc.add(const CheckoutConfirmTapped());
          },
          verify: (bloc) => expect(
            bloc.state,
            billed(
              _draft(
                time: NoTime(lost: lost),
                phone: _phone,
              ),
              _options(now: lateEvening, config: config),
            ).copyWith(outcome: _outcome(CheckoutOutcome.timeLost)),
          ),
        );
      }

      blocTest<CheckoutBloc, CheckoutState>(
        'should point to the time on the next tap after it was lost',
        build: buildBloc,
        act: (bloc) async {
          await startedBilled(bloc);
          now = lateEvening;
          bloc
            ..add(const CheckoutConfirmTapped())
            ..add(const CheckoutPhoneChosen(_phone));
          await pumpEventQueue();
          bloc.add(const CheckoutConfirmTapped());
        },
        verify: (bloc) =>
            expect(bloc.state.outcome, _outcome(CheckoutOutcome.chooseTime, 2)),
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should confirm with the times of the tap when the choice is still '
        'there',
        build: buildBloc,
        act: (bloc) async {
          await startedBilled(bloc);
          bloc.add(const CheckoutPhoneChosen(_phone));
          await pumpEventQueue();
          now = halfPastNoon;
          bloc.add(const CheckoutConfirmTapped());
        },
        skip: 3,
        expect: () => [
          billed(_draft(phone: _phone), cityOptionsLater),
          billed(
            _draft(phone: _phone),
            cityOptionsLater,
          ).copyWith(outcome: _outcome(CheckoutOutcome.confirmed)),
        ],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should point to the phone when none is there',
        build: buildBloc,
        act: (bloc) async {
          await startedBilled(bloc);
          bloc.add(const CheckoutConfirmTapped());
        },
        skip: 2,
        expect: () => [
          billed(
            _draft(),
            cityOptions,
          ).copyWith(outcome: _outcome(CheckoutOutcome.addPhone)),
        ],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should do nothing when every item is out',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(
            bloc,
            cartBill: _view(
              _cart1,
              bill: _preview(0, {
                _pizza(1).key: const LineSoldOut(unitPrice: 100),
                _feteer.key: const LineSoldOut(unitPrice: 80),
              }),
            ),
          );
          bloc
            ..add(const CheckoutPhoneChosen(_phone))
            ..add(const CheckoutConfirmTapped());
        },
        skip: 3,
        expect: () => <CheckoutState>[],
        verify: (bloc) => expect(bloc.state.outcome, isNull),
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should confirm once when the by phone area is closed',
        setUp: () => now = beforeOpening,
        build: buildBloc,
        act: (bloc) async {
          await startedBilled(bloc, area: _live(_byPhoneArea));
          bloc
            ..add(const CheckoutPhoneChosen(_phone))
            ..add(const CheckoutConfirmTapped());
        },
        skip: 3,
        expect: () => [
          billed(
            _draft(time: _fresh, phone: _phone),
            _options(area: _byPhoneArea, now: beforeOpening),
          ).copyWith(outcome: _outcome(CheckoutOutcome.confirmed)),
        ],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should confirm when everything is there',
        build: buildBloc,
        act: (bloc) async {
          await startedBilled(bloc);
          bloc
            ..add(const CheckoutPhoneChosen(_phone))
            ..add(const CheckoutConfirmTapped());
        },
        skip: 3,
        expect: () => [
          billed(
            _draft(phone: _phone),
            cityOptions,
          ).copyWith(outcome: _outcome(CheckoutOutcome.confirmed)),
        ],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should give two states when the same outcome comes twice',
        build: buildBloc,
        act: (bloc) async {
          await startedBilled(bloc);
          bloc.add(const CheckoutConfirmTapped());
          await Future<void>.delayed(Duration.zero);
          bloc.add(const CheckoutConfirmTapped());
        },
        skip: 2,
        expect: () => [
          billed(
            _draft(),
            cityOptions,
          ).copyWith(outcome: _outcome(CheckoutOutcome.addPhone)),
          billed(
            _draft(),
            cityOptions,
          ).copyWith(outcome: _outcome(CheckoutOutcome.addPhone, 2)),
        ],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should ask for the config and tell failed when there are still no '
        'times',
        build: buildBloc,
        act: (bloc) async {
          await startedBilled(bloc, config: _config(hours: null));
          bloc
            ..add(const CheckoutPhoneChosen(_phone))
            ..add(const CheckoutConfirmTapped());
          await pumpEventQueue();
          bloc.add(CheckoutConfigChanged(_config(hours: null)));
        },
        skip: 3,
        expect: () => [
          unTimed(CheckoutLoad.loading)
              .copyWith(outcome: _outcome(CheckoutOutcome.retryTimes)),
          unTimed(CheckoutLoad.failed)
              .copyWith(outcome: _outcome(CheckoutOutcome.retryTimes)),
          unTimed(CheckoutLoad.failed)
              .copyWith(outcome: _outcome(CheckoutOutcome.failed, 2)),
        ],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should not confirm by itself when the times come after the tap',
        build: buildBloc,
        act: (bloc) async {
          await startedBilled(bloc, config: _config(hours: null));
          bloc
            ..add(const CheckoutPhoneChosen(_phone))
            ..add(const CheckoutConfirmTapped());
          await pumpEventQueue();
          bloc.add(CheckoutConfigChanged(_config()));
        },
        skip: 4,
        expect: () => [
          billed(
            _draft(phone: _phone),
            cityOptions,
          ).copyWith(outcome: _outcome(CheckoutOutcome.retryTimes)),
        ],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should tell nothing about the ask when the method changes while it '
        'waits',
        build: buildBloc,
        act: (bloc) async {
          await startedBilled(bloc, config: _config(hours: null));
          bloc
            ..add(const CheckoutPhoneChosen(_phone))
            ..add(const CheckoutConfirmTapped());
          await pumpEventQueue();
          bloc
            ..add(const CheckoutMethodChosen(CheckoutMethod.pickup))
            ..add(CheckoutConfigChanged(_config(hours: null)));
          await pumpEventQueue();
        },
        verify: (bloc) {
          expect(bloc.state.times, CheckoutLoad.failed);
          expect(bloc.state.outcome, _outcome(CheckoutOutcome.retryTimes));
        },
      );
    });

    group('CheckoutAnswerReceived', () {
      // The design's bill (M5-16-Checkout): a 170 pizza, a 150 shrimp roll
      // and a 125 feteer make 445, HIKA20 takes 50 off, 25 fee, 17 of
      // balance used: 403.
      final sausage = ItemLine(
        itemId: 'pizza-sausage',
        name: 'بيتزا السجق',
        qty: 1,
        unitPrice: 170,
      );
      final shrimp = ItemLine(
        itemId: 'shrimp-roll',
        name: 'صاروخ الجمبري',
        qty: 1,
        unitPrice: 150,
      );
      final mixed = ItemLine(
        itemId: 'feteer-mixed',
        name: 'فطير مشكل',
        qty: 1,
        unitPrice: 125,
      );
      final designCart = Cart(
        lines: [sausage, shrimp, mixed],
        promoCode: 'HIKA20',
      );
      const codeOk = CodeApplied(code: 'HIKA20', discount: 50);
      const codeUsed = CodeUsed(code: 'HIKA20');
      const balanceOk = BalanceState(
        available: 17,
        minUse: 15,
        applied: 17,
        left: 0,
      );
      const lowBalance = BalanceState(
        available: 5,
        minUse: 15,
        applied: 0,
        left: 5,
      );

      Map<String, LineStatus> okLines() => {
        sausage.key: const LineOk(unitPrice: 170),
        shrimp.key: const LineOk(unitPrice: 150),
        mixed.key: const LineOk(unitPrice: 125),
      };

      CartPreview designPreview({
        required int total,
        Map<String, LineStatus>? lines,
        int subtotal = 445,
        CodeState? code = codeOk,
        BalanceState? balance = balanceOk,
        int? deliveryFee = 25,
        CartDelivery? delivery = const DeliveryPriced(
          areaId: 'city-a',
          fee: 25,
          isFree: false,
        ),
      }) => CartPreview(
        lines: lines ?? okLines(),
        subtotal: subtotal,
        code: code,
        codeRule: null,
        freeDelivery: null,
        balance: balance,
        points: null,
        earn: null,
        deliveryFee: deliveryFee,
        delivery: delivery,
        savings: 0,
        total: total,
      );

      final designView = _view(
        designCart,
        bill: designPreview(total: 403),
        pickupBill: designPreview(
          total: 378,
          deliveryFee: null,
          delivery: null,
        ),
      );

      /// What the cart sends once it uses the rules of an answer that refused
      /// the code.
      final codelessView = _view(
        designCart,
        bill: designPreview(total: 453, code: codeUsed),
        pickupBill: designPreview(
          total: 428,
          code: codeUsed,
          deliveryFee: null,
          delivery: null,
        ),
      );

      OrderChanged changed(
        CartPreview preview, {
        TimeLostReason? time,
        TransferLostReason? transferOff,
      }) =>
          OrderChanged(preview: preview, time: time, transferOff: transferOff);

      final priceAnswer = changed(
        designPreview(
          total: 413,
          subtotal: 455,
          lines: {
            ...okLines(),
            sausage.key: const LinePriceChanged(
              unitPrice: 180,
              oldUnitPrice: 170,
            ),
          },
        ),
      );
      final outAnswer = changed(
        designPreview(
          total: 253,
          subtotal: 295,
          lines: {...okLines(), shrimp.key: const LineSoldOut(unitPrice: 150)},
        ),
      );
      final feeAnswer = changed(
        designPreview(
          total: 398,
          deliveryFee: 20,
          delivery: const DeliveryPriced(
            areaId: 'city-a',
            fee: 20,
            isFree: false,
          ),
        ),
      );
      final codeAnswer = changed(designPreview(total: 453, code: codeUsed));
      final balanceAnswer = changed(
        designPreview(total: 420, balance: lowBalance),
      );

      /// What the order sending builds from the page on a tap.
      OrderRequest requestOf(CheckoutState state) => buildOrderRequest(
        id: 'order-1',
        cart: state.cart,
        preview: state.bill!,
        draft: state.draft,
        options: state.options!,
      );

      /// Opens on [method] with [cartBill], the design cart by default, and a
      /// phone, with the [time] and [payment] chosen.
      Future<CheckoutBloc> opened({
        CartBillView? cartBill,
        CheckoutMethod method = CheckoutMethod.delivery,
        TimeChoice? time,
        PaymentMethod? payment,
      }) async {
        final bloc = buildBloc();
        addTearDown(bloc.close);
        await startedAnswered(
          bloc,
          method: method,
          cartBill: cartBill ?? designView,
        );
        bloc.add(const CheckoutPhoneChosen(_phone));
        if (time != null) bloc.add(CheckoutTimeChosen(time));
        if (payment != null) bloc.add(CheckoutPaymentChosen(payment));
        await pumpEventQueue();
        return bloc;
      }

      /// The request of the page is sent and [answer] comes back for it.
      Future<void> answered(CheckoutBloc bloc, OrderChanged answer) async {
        bloc.add(
          CheckoutAnswerReceived(
            request: requestOf(bloc.state),
            answer: answer,
          ),
        );
        await pumpEventQueue();
      }

      Future<void> added(CheckoutBloc bloc, CheckoutEvent event) async {
        bloc.add(event);
        await pumpEventQueue();
      }

      group('the bill', () {
        for (final (name, answer, total, changes) in [
          (
            'a price changed',
            priceAnswer,
            413,
            <OrderChange>[
              PriceChanged(key: sausage.key, oldPrice: 170, newPrice: 180),
            ],
          ),
          (
            'an item is out',
            outAnswer,
            253,
            <OrderChange>[LineOut(key: shrimp.key)],
          ),
          (
            'the fee changed',
            feeAnswer,
            398,
            <OrderChange>[const FeeChanged(oldFee: 25, newFee: 20)],
          ),
          (
            'the code is lost',
            codeAnswer,
            453,
            <OrderChange>[const CodeLost(state: codeUsed)],
          ),
          (
            'the balance is too low',
            balanceAnswer,
            420,
            <OrderChange>[const BalanceChanged(state: lowBalance)],
          ),
        ]) {
          test('should show the total $total of the answer with its change '
              'when $name', () async {
            // Arrange
            final bloc = await opened();

            // Act
            await answered(bloc, answer);

            // Assert
            expect(bloc.state.bill, answer.preview);
            expect(bloc.state.bill!.total, total);
            expect(bloc.state.changes, changes);
          });
        }

        test('should keep the times when only a price changed', () async {
          // Arrange
          final bloc = await opened();

          // Act
          await answered(bloc, priceAnswer);

          // Assert
          expect(bloc.state.times, CheckoutLoad.ready);
          expect(bloc.state.options, cityOptions);
        });

        for (final method in CheckoutMethod.values) {
          test('should keep the bill and the alerts of the answer when the '
              'cart uses its rules on ${method.name}', () async {
            // Arrange
            final bloc = await opened(method: method);
            await answered(bloc, codeAnswer);

            // Act
            await added(bloc, CheckoutCartBillChanged(codelessView));

            // Assert
            expect(bloc.state.bill, codeAnswer.preview);
            expect(bloc.state.changes, isNotEmpty);
          });
        }

        test('should show the cart bill and drop the alerts when the balance '
            'switch moves', () async {
          // Arrange
          final bloc = await opened();
          await answered(bloc, priceAnswer);
          final unused = designPreview(total: 420, balance: null);

          // Act
          await added(
            bloc,
            CheckoutCartBillChanged(
              _view(designCart, bill: unused, useBalance: true),
            ),
          );

          // Assert
          expect(bloc.state.bill, unused);
          expect(bloc.state.changes, isEmpty);
        });

        test('should keep the bill of the answer for another address in the '
            'same area', () async {
          // Arrange
          final bloc = await opened();
          await answered(bloc, priceAnswer);

          // Act
          await added(
            bloc,
            CheckoutPlaceChanged(place: _work, area: _live(_area())),
          );

          // Assert
          expect(bloc.state.bill, priceAnswer.preview);
        });

        test('should follow the cart bill for another area', () async {
          // Arrange
          final bloc = await opened();
          await answered(bloc, codeAnswer);
          await added(bloc, CheckoutCartBillChanged(codelessView));
          final farBill = designPreview(total: 468, code: codeUsed);

          // Act
          await added(
            bloc,
            CheckoutPlaceChanged(place: _far, area: _live(_farArea)),
          );
          await added(
            bloc,
            CheckoutCartBillChanged(_view(designCart, bill: farBill)),
          );

          // Assert
          expect(bloc.state.bill, farBill);
        });

        test('should follow the cart bill again when the area the answer '
            'said is closed opens', () async {
          // Arrange
          final bloc = await opened();
          await answered(
            bloc,
            changed(
              designPreview(
                total: 378,
                deliveryFee: null,
                delivery: const DeliveryClosed(areaId: 'city-a'),
              ),
            ),
          );

          // Act
          await added(
            bloc,
            CheckoutPlaceChanged(place: _home, area: _live(_area())),
          );

          // Assert
          expect(bloc.state.bill, designView.bill);
        });

        test('should put the answer in place of the pickup bill', () async {
          // Arrange
          final bloc = await opened(method: CheckoutMethod.pickup);
          final pickupPrice = changed(
            designPreview(
              total: 388,
              subtotal: 455,
              deliveryFee: null,
              delivery: null,
              lines: {
                ...okLines(),
                sausage.key: const LinePriceChanged(
                  unitPrice: 180,
                  oldUnitPrice: 170,
                ),
              },
            ),
          );

          // Act
          await answered(bloc, pickupPrice);

          // Assert
          expect(bloc.state.bill, pickupPrice.preview);
        });
      });

      group('the times', () {
        for (final (reason, time) in [
          (TimeLostReason.asapEnded, null),
          (TimeLostReason.closed, null),
          (TimeLostReason.slotGone, SlotChoice(slot13)),
        ]) {
          final refused = changed(designPreview(total: 403), time: reason);
          final lost = _draft(
            time: NoTime(lost: reason),
            phone: _phone,
          );

          test('should take the loss at once and hide the times until the '
              'config is read when the answer is ${reason.name}', () async {
            // Arrange
            final bloc = await opened(time: time);

            // Act
            await answered(bloc, refused);

            // Assert
            expect(bloc.state.draft, lost);
            expect(bloc.state.options, isNull);
            expect(bloc.state.times, CheckoutLoad.loading);
            expect(bloc.state.bill, refused.preview);
            expect(bloc.state.changes, [TimeLost(reason)]);
          });

          test('should keep the loss and the alerts with the times back when '
              'the config is the same after ${reason.name}', () async {
            // Arrange
            final bloc = await opened(time: time);
            await answered(bloc, refused);

            // Act
            await added(bloc, CheckoutConfigChanged(_config()));

            // Assert
            expect(bloc.state.options, cityOptions);
            expect(bloc.state.draft, lost);
            expect(bloc.state.changes, [TimeLost(reason)]);
          });
        }

        final closedAnswer = changed(
          designPreview(total: 403),
          time: TimeLostReason.closed,
        );

        test(
          'should show closed by hand when the new config says it',
          () async {
            // Arrange
            final bloc = await opened();
            await answered(bloc, closedAnswer);

            // Act
            await added(bloc, CheckoutConfigChanged(_config(closedNow: true)));

            // Assert
            expect(bloc.state.options!.asap, const AsapClosed(opensAt: null));
            expect(bloc.state.options!.days.first.slots, isEmpty);
          },
        );

        test('should keep the times hidden when they are asked before the '
            'config is read', () async {
          // Arrange
          final bloc = await opened();
          await answered(bloc, closedAnswer);

          // Act
          await added(bloc, const CheckoutTimesAsked());

          // Assert
          expect(bloc.state.options, isNull);
          expect(bloc.state.times, CheckoutLoad.loading);
        });

        test('should let the customer choose the time again after the config '
            'was read', () async {
          // Arrange
          final bloc = await opened();
          await answered(bloc, closedAnswer);
          await added(bloc, CheckoutConfigChanged(_config()));

          // Act
          await added(bloc, const CheckoutTimeChosen(AsapChoice()));

          // Assert
          expect(bloc.state.draft.time, const AsapChoice());
        });

        for (final (name, payment, answer, options, change) in [
          (
            'the area closed',
            null,
            changed(
              designPreview(
                total: 378,
                deliveryFee: null,
                delivery: const DeliveryClosed(areaId: 'city-a'),
              ),
            ),
            _options(area: _area(isOpen: false)),
            const AreaClosedNow(),
          ),
          (
            'the area is gone',
            null,
            changed(
              designPreview(
                total: 378,
                deliveryFee: null,
                delivery: const DeliveryAreaMissing(areaId: 'city-a'),
              ),
            ),
            _options(isGone: true),
            const AreaGone(),
          ),
          (
            'the fee is told by phone now',
            PaymentMethod.vodafoneCash,
            changed(
              designPreview(
                total: 378,
                deliveryFee: null,
                delivery: const DeliveryByPhone(areaId: 'city-a'),
              ),
              transferOff: TransferLostReason.byPhone,
            ),
            _options(area: _byPhoneArea),
            const FeeByPhoneNow(),
          ),
          (
            'the transfer is lost',
            PaymentMethod.instapay,
            changed(
              designPreview(total: 403),
              transferOff: TransferLostReason.methodOff,
            ),
            cityOptions,
            const TransferLost(TransferLostReason.methodOff),
          ),
        ]) {
          test('should have the times of the answer in the same state when '
              '$name', () async {
            // Arrange
            final bloc = await opened(payment: payment);

            // Act
            final next = bloc.stream.first;
            await answered(bloc, answer);

            // Assert
            final state = await next;
            expect(state.options, options);
            expect(state.times, CheckoutLoad.ready);
            expect(state.draft, _draft(phone: _phone));
            expect(state.changes.first, change);
          });
        }

        test('should follow the live area again when it comes after the '
            'answer', () async {
          // Arrange
          final bloc = await opened();
          await answered(
            bloc,
            changed(
              designPreview(
                total: 378,
                deliveryFee: null,
                delivery: const DeliveryClosed(areaId: 'city-a'),
              ),
            ),
          );

          // Act
          await added(
            bloc,
            CheckoutPlaceChanged(place: _home, area: _live(_area())),
          );

          // Assert
          expect(bloc.state.options, cityOptions);
        });
      });

      group('the next tap', () {
        test('should send the new prices without the lines that are '
            'out', () async {
          // Arrange
          final bloc = await opened();
          await answered(
            bloc,
            changed(
              designPreview(
                total: 263,
                subtotal: 305,
                lines: {
                  ...okLines(),
                  sausage.key: const LinePriceChanged(
                    unitPrice: 180,
                    oldUnitPrice: 170,
                  ),
                  shrimp.key: const LineSoldOut(unitPrice: 150),
                },
              ),
            ),
          );

          // Act
          await added(bloc, const CheckoutConfirmTapped());

          // Assert
          expect(bloc.state.outcome, _outcome(CheckoutOutcome.confirmed));
          final request = requestOf(bloc.state);
          expect(request.lines, [sausage.withUnitPrice(180), mixed]);
          expect(
            request.seen,
            const SeenBill(discount: 50, deliveryFee: 25, balance: 17),
          );
        });

        test('should send the new numbers of the bill', () async {
          // Arrange
          final bloc = await opened();
          await answered(bloc, feeAnswer);

          // Act
          await added(bloc, const CheckoutConfirmTapped());

          // Assert
          expect(bloc.state.outcome, _outcome(CheckoutOutcome.confirmed));
          expect(
            requestOf(bloc.state).seen,
            const SeenBill(discount: 50, deliveryFee: 20, balance: 17),
          );
        });

        test('should count a line that is not in the bill as not '
            'billed', () async {
          // Arrange
          final bloc = await opened();
          await answered(
            bloc,
            changed(
              designPreview(
                total: 278,
                subtotal: 320,
                lines: {
                  sausage.key: const LineOk(unitPrice: 170),
                  shrimp.key: const LineOk(unitPrice: 150),
                },
              ),
            ),
          );

          // Act
          await added(bloc, const CheckoutConfirmTapped());

          // Assert
          expect(bloc.state.billedLines, [sausage, shrimp]);
          expect(requestOf(bloc.state).lines, [sausage, shrimp]);
        });

        test('should send the code with no discount seen when it was not '
            'checked yet', () async {
          // Arrange
          final bloc = await opened(
            cartBill: _view(
              designCart,
              bill: designPreview(total: 453, code: null),
            ),
          );

          // Act
          await added(bloc, const CheckoutConfirmTapped());

          // Assert
          expect(bloc.state.outcome, _outcome(CheckoutOutcome.confirmed));
          final request = requestOf(bloc.state);
          expect(request.promoCode, 'HIKA20');
          expect(request.seen.discount, 0);
        });

        test('should send the code with its discount after the answer said it '
            'is good', () async {
          // Arrange
          final bloc = await opened(
            cartBill: _view(
              designCart,
              bill: designPreview(total: 453, code: null),
            ),
          );

          // Act
          await answered(bloc, changed(designPreview(total: 403)));

          // Assert
          expect(bloc.state.changes, const [DiscountChanged(discount: 50)]);
          final request = requestOf(bloc.state);
          expect(request.promoCode, 'HIKA20');
          expect(request.seen.discount, 50);
        });

        test('should not send a code the answer refused', () async {
          // Arrange
          final bloc = await opened();

          // Act
          await answered(bloc, codeAnswer);

          // Assert
          expect(requestOf(bloc.state).promoCode, isNull);
        });

        test('should not send a refused code when the answer to an order with '
            'no code says nothing of it', () async {
          // Arrange
          final bloc = await opened(cartBill: codelessView);

          // Act
          await answered(
            bloc,
            changed(
              designPreview(
                total: 448,
                code: null,
                deliveryFee: 20,
                delivery: const DeliveryPriced(
                  areaId: 'city-a',
                  fee: 20,
                  isFree: false,
                ),
              ),
            ),
          );

          // Assert
          expect(requestOf(bloc.state).promoCode, isNull);
        });

        test('should block the button when every item is out', () async {
          // Arrange
          final bloc = await opened();
          await answered(
            bloc,
            changed(
              designPreview(
                total: 25,
                subtotal: 0,
                code: null,
                balance: null,
                lines: {
                  sausage.key: const LineSoldOut(unitPrice: 170),
                  shrimp.key: const LineSoldOut(unitPrice: 150),
                  mixed.key: const LineSoldOut(unitPrice: 125),
                },
              ),
            ),
          );

          // Act
          await added(bloc, const CheckoutConfirmTapped());

          // Assert
          expect(bloc.state.block, ConfirmBlock.allOut);
          expect(bloc.state.outcome, isNull);
          expect(bloc.state.changes, hasLength(5));
        });
      });

      group('the alerts', () {
        final transferAnswer = changed(
          designPreview(total: 403),
          transferOff: TransferLostReason.methodOff,
        );

        /// Paid with InstaPay, and the answer says it is off.
        Future<CheckoutBloc> transferLost() async {
          final bloc = await opened(payment: PaymentMethod.instapay);
          await answered(bloc, transferAnswer);
          return bloc;
        }

        test('should keep the method that was sent when the transfer is '
            'lost', () async {
          // Arrange + Act
          final bloc = await transferLost();

          // Assert
          expect(bloc.state.sentPayment, PaymentMethod.instapay);
          expect(bloc.state.draft.payment, PaymentMethod.cash);
        });

        test('should keep the method that was sent and the alerts when a '
            'time is chosen', () async {
          // Arrange
          final bloc = await transferLost();

          // Act
          await added(bloc, const CheckoutTimeChosen(AsapChoice()));

          // Assert
          expect(bloc.state.sentPayment, PaymentMethod.instapay);
          expect(bloc.state.changes, isNotEmpty);
        });

        test('should drop the method that was sent with the alerts when the '
            'method changes', () async {
          // Arrange
          final bloc = await transferLost();

          // Act
          await added(bloc, const CheckoutMethodChosen(CheckoutMethod.pickup));

          // Assert
          expect(bloc.state.changes, isEmpty);
          expect(bloc.state.sentPayment, isNull);
        });

        test('should drop the method that was sent with the alerts on the '
            'next tap', () async {
          // Arrange
          final bloc = await transferLost();

          // Act
          await added(bloc, const CheckoutConfirmTapped());

          // Assert
          expect(bloc.state.changes, isEmpty);
          expect(bloc.state.sentPayment, isNull);
        });

        test('should drop the alerts on the next tap', () async {
          // Arrange
          final bloc = await opened();
          await answered(bloc, priceAnswer);

          // Act
          await added(bloc, const CheckoutConfirmTapped());

          // Assert
          expect(bloc.state.changes, isEmpty);
        });

        test(
          'should keep the alerts on a tap while the config is read',
          () async {
            // Arrange
            final bloc = await opened();
            await answered(
              bloc,
              changed(
                designPreview(total: 403),
                time: TimeLostReason.asapEnded,
              ),
            );

            // Act
            await added(bloc, const CheckoutConfirmTapped());

            // Assert
            expect(bloc.state.changes, isNotEmpty);
            expect(bloc.state.outcome, isNull);
          },
        );

        test('should drop the alerts when the method changes', () async {
          // Arrange
          final bloc = await opened();
          await answered(bloc, priceAnswer);

          // Act
          await added(bloc, const CheckoutMethodChosen(CheckoutMethod.pickup));

          // Assert
          expect(bloc.state.changes, isEmpty);
        });

        test('should drop the alerts when the address changes', () async {
          // Arrange
          final bloc = await opened();
          await answered(bloc, priceAnswer);

          // Act
          await added(
            bloc,
            CheckoutPlaceChanged(place: _work, area: _live(_area())),
          );

          // Assert
          expect(bloc.state.changes, isEmpty);
        });

        test('should drop the alerts and follow the cart when it '
            'changes', () async {
          // Arrange
          final bloc = await opened();
          await answered(bloc, priceAnswer);
          final smaller = Cart(lines: [sausage, mixed], promoCode: 'HIKA20');

          // Act
          await added(
            bloc,
            CheckoutCartBillChanged(_view(smaller, bill: _deliveryBill)),
          );

          // Assert
          expect(bloc.state.changes, isEmpty);
          expect(bloc.state.cart, smaller);
          expect(bloc.state.bill, _deliveryBill);
        });

        test('should replace the alerts of the first answer with those of '
            'the second', () async {
          // Arrange
          final bloc = await opened();
          await answered(bloc, priceAnswer);

          // Act
          await answered(
            bloc,
            changed(
              designPreview(
                total: 408,
                subtotal: 455,
                lines: {
                  ...okLines(),
                  sausage.key: const LineOk(unitPrice: 180),
                },
                deliveryFee: 20,
                delivery: const DeliveryPriced(
                  areaId: 'city-a',
                  fee: 20,
                  isFree: false,
                ),
              ),
            ),
          );

          // Assert
          expect(bloc.state.changes, const [
            FeeChanged(oldFee: 25, newFee: 20),
          ]);
          expect(bloc.state.bill!.total, 408);
        });
      });

      for (final (from, to) in [
        (CheckoutMethod.delivery, CheckoutMethod.pickup),
        (CheckoutMethod.pickup, CheckoutMethod.delivery),
      ]) {
        test('should show the cart bill with the new rules, the refused code '
            'not back, when the method changes to ${to.name}', () async {
          // Arrange
          final bloc = await opened(method: from);
          await answered(bloc, codeAnswer);
          await added(bloc, CheckoutCartBillChanged(codelessView));

          // Act
          await added(bloc, CheckoutMethodChosen(to));

          // Assert
          expect(bloc.state.bill, switch (to) {
            CheckoutMethod.delivery => codelessView.bill,
            CheckoutMethod.pickup => codelessView.pickupBill,
          });
          expect(requestOf(bloc.state).promoCode, isNull);
        });
      }

      group('CheckoutBillOutdated', () {
        for (final method in CheckoutMethod.values) {
          test('should follow the cart bill again when the bill of the answer '
              'is outdated on ${method.name}', () async {
            // Arrange
            final bloc = await opened(method: method);
            await answered(bloc, codeAnswer);
            await added(bloc, CheckoutCartBillChanged(codelessView));

            // Act: the code and the balance are back in the cart.
            await added(bloc, const CheckoutBillOutdated());
            await added(bloc, CheckoutCartBillChanged(designView));

            // Assert
            expect(bloc.state.bill, switch (method) {
              CheckoutMethod.delivery => designView.bill,
              CheckoutMethod.pickup => designView.pickupBill,
            });
          });
        }

        test('should change nothing when the bill is the one of the '
            'cart', () async {
          // Arrange
          final bloc = await opened();
          final before = bloc.state;

          // Act
          await added(bloc, const CheckoutBillOutdated());

          // Assert
          expect(bloc.state, before);
        });
      });
    });

    blocTest<CheckoutBloc, CheckoutState>(
      'should emit nothing when it is closed while the account phone is read',
      build: buildBloc,
      act: (bloc) async {
        final answer = stubPhoneSlow();
        await startedAnswered(bloc);
        await bloc.close();
        answer.complete(const ApiSuccess(_phone));
      },
      skip: 2,
      expect: () => <CheckoutState>[],
    );
  });

  group('CheckoutState', () {
    test('should block nothing while the times are not here', () {
      // Arrange
      final state = CheckoutState(draft: _draft(time: _fresh));

      // Assert
      expect(state.block, isNull);
      expect(state.transferBlock, isNull);
    });

    test('should tell the first block and the transfer block of the draft', () {
      // Arrange
      final state = _ready(_draft(), _options(area: _byPhoneArea));

      // Assert
      expect(state.block, ConfirmBlock.noPhone);
      expect(state.transferBlock, TransferLostReason.byPhone);
    });

    for (final (name, time) in [
      ('as soon as possible', const AsapChoice()),
      ('the first slot', SlotChoice(slot13)),
      ('a later slot', SlotChoice(slot14)),
    ]) {
      test('should not block the transfer when $name is chosen', () {
        // Arrange
        final state = _ready(_draft(time: time), cityOptions);

        // Assert
        expect(state.transferBlock, isNull);
      });
    }

    test('should be busy while the times load', () {
      // Arrange
      final state = CheckoutState(draft: _draft(), bill: _deliveryBill);

      // Assert
      expect(state.isBusy, isTrue);
    });

    test('should be busy while there is no bill', () {
      // Arrange
      final state = delivered(bill: null);

      // Assert
      expect(state.isBusy, isTrue);
    });

    test('should not be busy when the cart is empty', () {
      // Arrange
      final state = _ready(_draft(), cityOptions);

      // Assert
      expect(state.isBusy, isFalse);
    });

    test('should not be busy when the times and the bill are here', () {
      // Arrange
      final state = CheckoutState(
        draft: _draft(),
        times: CheckoutLoad.ready,
        bill: _deliveryBill,
      );

      // Assert
      expect(state.isBusy, isFalse);
    });

    group('billedLines', () {
      final mealPart = ItemLine(
        itemId: 'i3',
        name: 'وجبة',
        qty: 1,
        unitPrice: 150,
      );
      final gone = ItemLine(itemId: 'i4', name: 'قديم', qty: 1, unitPrice: 50);
      final cart = Cart(lines: [_pizza(1), _feteer, mealPart, gone]);

      test('should list the billed lines at the billed price of the bill', () {
        // Arrange
        final state = CheckoutState(
          cart: cart,
          bill: _preview(120, {
            _pizza(1).key: const LinePriceChanged(
              unitPrice: 120,
              oldUnitPrice: 100,
            ),
            _feteer.key: const LineSoldOut(unitPrice: 80),
            mealPart.key: const LineMealPartOut(unitPrice: 150, outItemId: 'x'),
            gone.key: const LineRemoved(),
          }),
        );

        // Assert
        expect(state.billedLines, [_pizza(1, unitPrice: 120)]);
      });

      test('should list every line while there is no bill', () {
        // Arrange
        final state = CheckoutState(cart: cart);

        // Assert
        expect(state.billedLines, cart.lines);
      });
    });

    test('should not show the account phone when printed', () {
      // Arrange
      const phone = AccountPhoneKnown('01012345678');

      // Assert
      expect(phone.toString(), isNot(contains('0101')));
    });
  });
}
