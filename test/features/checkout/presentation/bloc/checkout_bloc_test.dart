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
import 'package:hika_app/features/cart/domain/entities/cart_bill.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/cart/domain/usecases/load_last_bill.dart';
import 'package:hika_app/features/cart/domain/usecases/preview_cart.dart';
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

class _MockPreviewCart extends Mock implements PreviewCart {}

class _MockLoadLastBill extends Mock implements LoadLastBill {}

class _MockGetAccountPhone extends Mock implements GetAccountPhone {}

typedef _BillParams = ({
  String uid,
  Cart cart,
  bool useBalance,
  String? areaId,
});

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
  load: CheckoutLoad.loading,
);

CartBillView _view(
  Cart cart, {
  CartBill? bill,
  CheckoutLoad load = CheckoutLoad.ready,
  bool useBalance = false,
}) => (cart: cart, useBalance: useBalance, bill: bill, load: load);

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

/// The bill of the cart, with the delivery fee in.
final _deliveryBill = FullBill(preview: _preview(200));
final _pickupBill = FullBill(preview: _preview(180));
final _pickupBill2 = FullBill(preview: _preview(280));
final _localBill = LocalBill(
  subtotal: 100,
  unavailable: {_feteer.key: const LineSoldOut(unitPrice: 80)},
);

/// Marks a helper argument that was not passed.
const Object _unset = Object();

_BillParams _pickupBillOf(Cart cart, {bool useBalance = false}) =>
    (uid: _uid, cart: cart, useBalance: useBalance, areaId: null);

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
  late _MockPreviewCart mockPreviewCart;
  late _MockLoadLastBill mockLoadLastBill;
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

  setUpAll(() {
    registerFallbackValue(_pickupBillOf(Cart.empty));
  });

  setUp(() {
    now = _noon;
    mockPreviewCart = _MockPreviewCart();
    mockLoadLastBill = _MockLoadLastBill();
    mockGetAccountPhone = _MockGetAccountPhone();
    // The account phone gets no answer unless the test gives one.
    when(() => mockGetAccountPhone(any()))
        .thenAnswer((_) => Completer<ApiResult<String>>().future);
  });

  CheckoutBloc buildBloc() => CheckoutBloc(
    mockPreviewCart,
    mockLoadLastBill,
    mockGetAccountPhone,
    clock: () => now,
  );

  void stubPhone(ApiResult<String> result) {
    when(() => mockGetAccountPhone(_uid)).thenAnswer((_) async => result);
  }

  /// The account phone comes only when the completer is completed.
  Completer<ApiResult<String>> stubPhoneSlow() {
    final answer = Completer<ApiResult<String>>();
    when(() => mockGetAccountPhone(_uid)).thenAnswer((_) => answer.future);
    return answer;
  }

  void stubPreview(Cart cart, ApiResult<CartPreview> result) {
    when(() => mockPreviewCart(_pickupBillOf(cart)))
        .thenAnswer((_) async => result);
  }

  /// The server prices [cart] only when the completer is completed.
  Completer<ApiResult<CartPreview>> stubPreviewSlow(Cart cart) {
    final answer = Completer<ApiResult<CartPreview>>();
    when(() => mockPreviewCart(_pickupBillOf(cart)))
        .thenAnswer((_) => answer.future);
    return answer;
  }

  void stubLastBill(Cart cart, CartBill bill) {
    when(() => mockLoadLastBill(_pickupBillOf(cart)))
        .thenAnswer((_) async => ApiSuccess(bill));
  }

  CheckoutStarted started({
    DeliveryPlace place = _home,
    CheckoutArea? area,
    CheckoutMethod method = CheckoutMethod.delivery,
    CartBillView cartBill = _cartBill,
    bool online = true,
  }) => CheckoutStarted(
    uid: _uid,
    place: place,
    area: area ?? (place is NoPlace ? _noArea : _live(_area())),
    method: method,
    cartBill: cartBill,
    online: online,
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
    bool online = true,
  }) async {
    bloc
      ..add(
        started(
          place: place,
          area: area,
          method: method,
          cartBill: cartBill,
          online: online,
        ),
      )
      ..add(CheckoutConfigChanged(config ?? _config()));
    await bloc.stream.firstWhere((s) => s.times != CheckoutLoad.loading);
  }

  /// Starts on delivery with the priced cart and the city times, then waits
  /// for them.
  Future<void> startedPriced(CheckoutBloc bloc) =>
      startedAnswered(bloc, cartBill: _view(_cart1, bill: _deliveryBill));

  /// The delivery state with the cart's bill, the times ready. Pass
  /// `bill: null` for none.
  CheckoutState delivered({
    Cart? cart,
    Object? bill = _unset,
    CheckoutLoad pricing = CheckoutLoad.ready,
  }) => _ready(_draft(), cityOptions).copyWith(
    cart: cart ?? _cart1,
    bill: identical(bill, _unset) ? _deliveryBill : bill as CartBill?,
    pricing: pricing,
  );

  /// The pickup state with [bill], the times ready.
  CheckoutState pickedUp({
    Cart? cart,
    CartBill? bill,
    CheckoutLoad pricing = CheckoutLoad.ready,
  }) => _ready(
    _draft(method: CheckoutMethod.pickup),
    pickupOptions,
  ).copyWith(cart: cart ?? _cart1, bill: bill, pricing: pricing);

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
        'should have the times when started offline',
        build: buildBloc,
        act: (bloc) => startedAnswered(bloc, online: false),
        skip: 1,
        expect: () => [_ready(_draft(), cityOptions)],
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

      blocTest<CheckoutBloc, CheckoutState>(
        'should have the pickup times when the method changes while known '
        'offline',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc
            ..add(const CheckoutOnlineChanged(false))
            ..add(const CheckoutMethodChosen(CheckoutMethod.pickup));
        },
        skip: 2,
        expect: () => [
          _ready(_draft(method: CheckoutMethod.pickup), pickupOptions),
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

      blocTest<CheckoutBloc, CheckoutState>(
        'should have the times when known offline',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          now = halfPastNoon;
          bloc
            ..add(const CheckoutOnlineChanged(false))
            ..add(const CheckoutTimesAsked());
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
        'should open on the bill of the cart with no pricing call',
        build: buildBloc,
        act: startedPriced,
        expect: () => [
          _loading(_draft(time: _fresh)).copyWith(
            cart: _cart1,
            bill: _deliveryBill,
            pricing: CheckoutLoad.ready,
          ),
          delivered(),
        ],
        verify: (_) {
          verifyNever(() => mockPreviewCart(any()));
          verifyNever(() => mockLoadLastBill(any()));
        },
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should follow the cart through loading offline and failed on '
        'delivery',
        build: buildBloc,
        act: (bloc) async {
          await startedPriced(bloc);
          bloc
            ..add(
              CheckoutCartBillChanged(
                _view(_cart2, load: CheckoutLoad.loading),
              ),
            )
            ..add(
              CheckoutCartBillChanged(
                _view(_cart2, bill: _localBill, load: CheckoutLoad.offline),
              ),
            )
            ..add(
              CheckoutCartBillChanged(
                _view(_cart2, bill: _localBill, load: CheckoutLoad.failed),
              ),
            )
            ..add(CheckoutCartBillChanged(_view(_cart2, bill: _pickupBill2)));
        },
        skip: 2,
        expect: () => [
          delivered(cart: _cart2, bill: null, pricing: CheckoutLoad.loading),
          delivered(
            cart: _cart2,
            bill: _localBill,
            pricing: CheckoutLoad.offline,
          ),
          delivered(
            cart: _cart2,
            bill: _localBill,
            pricing: CheckoutLoad.failed,
          ),
          delivered(cart: _cart2, bill: _pickupBill2),
        ],
        verify: (_) => verifyNever(() => mockPreviewCart(any())),
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should keep a cart bill that comes on pickup for the way back',
        setUp: () {
          stubPreview(_cart1, ApiSuccess(_pickupBill.preview));
        },
        build: buildBloc,
        act: (bloc) async {
          await startedPriced(bloc);
          bloc.add(const CheckoutMethodChosen(CheckoutMethod.pickup));
          await bloc.stream.firstWhere(
            (s) => s.pricing == CheckoutLoad.ready && s.options != null,
          );
          bloc
            ..add(CheckoutCartBillChanged(_view(_cart1, bill: _pickupBill2)))
            ..add(const CheckoutMethodChosen(CheckoutMethod.delivery));
        },
        skip: 4,
        expect: () => [delivered(bill: _pickupBill2)],
        verify: (_) => verify(() => mockPreviewCart(any())).called(1),
      );
    });

    group('pickup bill', () {
      blocTest<CheckoutBloc, CheckoutState>(
        'should price the cart once with no area when pickup is chosen',
        setUp: () {
          stubPreview(_cart1, ApiSuccess(_pickupBill.preview));
        },
        build: buildBloc,
        act: (bloc) async {
          await startedPriced(bloc);
          bloc.add(const CheckoutMethodChosen(CheckoutMethod.pickup));
        },
        skip: 2,
        expect: () => [
          pickedUp(pricing: CheckoutLoad.loading),
          pickedUp(bill: _pickupBill),
        ],
        verify: (_) {
          verify(() => mockPreviewCart(_pickupBillOf(_cart1))).called(1);
          verifyNever(() => mockLoadLastBill(any()));
        },
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should show the bill of the cart at once when back to delivery and '
        'the kept pickup bill when pickup again',
        setUp: () {
          stubPreview(_cart1, ApiSuccess(_pickupBill.preview));
        },
        build: buildBloc,
        act: (bloc) async {
          await startedPriced(bloc);
          bloc.add(const CheckoutMethodChosen(CheckoutMethod.pickup));
          await bloc.stream.firstWhere(
            (s) => s.pricing == CheckoutLoad.ready && s.options != null,
          );
          bloc.add(const CheckoutMethodChosen(CheckoutMethod.delivery));
          await bloc.stream.firstWhere((s) => s.options == cityOptions);
          bloc.add(const CheckoutMethodChosen(CheckoutMethod.pickup));
        },
        skip: 4,
        expect: () => [delivered(), pickedUp(bill: _pickupBill)],
        verify: (_) => verify(() => mockPreviewCart(any())).called(1),
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should price again when the cart changed while on pickup',
        setUp: () {
          stubPreview(_cart1, ApiSuccess(_pickupBill.preview));
          stubPreview(_cart2, ApiSuccess(_pickupBill2.preview));
        },
        build: buildBloc,
        act: (bloc) async {
          await startedPriced(bloc);
          bloc.add(const CheckoutMethodChosen(CheckoutMethod.pickup));
          await bloc.stream.firstWhere(
            (s) => s.pricing == CheckoutLoad.ready && s.options != null,
          );
          bloc.add(CheckoutCartBillChanged(_view(_cart2, bill: _deliveryBill)));
        },
        skip: 4,
        expect: () => [
          pickedUp(cart: _cart2, pricing: CheckoutLoad.loading),
          pickedUp(cart: _cart2, bill: _pickupBill2),
        ],
        verify: (_) {
          verify(() => mockPreviewCart(_pickupBillOf(_cart1))).called(1);
          verify(() => mockPreviewCart(_pickupBillOf(_cart2))).called(1);
        },
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should not use the kept pickup bill when the balance choice changed',
        setUp: () {
          stubPreview(_cart1, ApiSuccess(_pickupBill.preview));
          when(() => mockPreviewCart(_pickupBillOf(_cart1, useBalance: true)))
              .thenAnswer((_) async => ApiSuccess(_pickupBill2.preview));
        },
        build: buildBloc,
        act: (bloc) async {
          await startedPriced(bloc);
          bloc.add(const CheckoutMethodChosen(CheckoutMethod.pickup));
          await bloc.stream.firstWhere(
            (s) => s.pricing == CheckoutLoad.ready && s.options != null,
          );
          bloc.add(const CheckoutMethodChosen(CheckoutMethod.delivery));
          await bloc.stream.firstWhere((s) => s.options == cityOptions);
          bloc
            ..add(
              CheckoutCartBillChanged(
                _view(_cart1, bill: _deliveryBill, useBalance: true),
              ),
            )
            ..add(const CheckoutMethodChosen(CheckoutMethod.pickup));
        },
        skip: 5,
        expect: () => [
          pickedUp(pricing: CheckoutLoad.loading),
          pickedUp(bill: _pickupBill2),
        ],
        verify: (_) => verify(
          () => mockPreviewCart(_pickupBillOf(_cart1, useBalance: true)),
        ).called(1),
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should keep the bill of the cart when a pickup answer comes after '
        'back to delivery',
        build: buildBloc,
        act: (bloc) async {
          final answer = stubPreviewSlow(_cart1);
          await startedPriced(bloc);
          bloc.add(const CheckoutMethodChosen(CheckoutMethod.pickup));
          await bloc.stream.firstWhere((s) => s.options == pickupOptions);
          bloc.add(const CheckoutMethodChosen(CheckoutMethod.delivery));
          await bloc.stream.firstWhere((s) => s.options == cityOptions);
          answer.complete(ApiSuccess(_pickupBill.preview));
          await Future<void>.delayed(Duration.zero);
        },
        skip: 3,
        expect: () => [delivered()],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should show the last answer only when the method changed twice',
        build: buildBloc,
        act: (bloc) async {
          final first = stubPreviewSlow(_cart1);
          await startedPriced(bloc);
          bloc.add(const CheckoutMethodChosen(CheckoutMethod.pickup));
          await bloc.stream.firstWhere((s) => s.options == pickupOptions);
          bloc.add(const CheckoutMethodChosen(CheckoutMethod.delivery));
          await bloc.stream.firstWhere((s) => s.options == cityOptions);
          final second = stubPreviewSlow(_cart1);
          bloc.add(const CheckoutMethodChosen(CheckoutMethod.pickup));
          await bloc.stream.firstWhere((s) => s.options == pickupOptions);
          first.complete(ApiSuccess(_pickupBill.preview));
          await Future<void>.delayed(Duration.zero);
          second.complete(ApiSuccess(_pickupBill2.preview));
        },
        skip: 5,
        expect: () => [pickedUp(bill: _pickupBill2)],
        verify: (_) => verify(() => mockPreviewCart(any())).called(2),
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should show offline with the last bill when pickup has no '
        'connection',
        setUp: () {
          stubPreview(_cart1, const ApiFailure(NetworkFailure()));
          stubLastBill(_cart1, _localBill);
        },
        build: buildBloc,
        act: (bloc) async {
          await startedPriced(bloc);
          bloc.add(const CheckoutMethodChosen(CheckoutMethod.pickup));
        },
        skip: 3,
        expect: () => [
          pickedUp(bill: _localBill, pricing: CheckoutLoad.offline),
        ],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should show failed with the last bill when pickup fails otherwise',
        setUp: () {
          stubPreview(_cart1, const ApiFailure(ServerFailure()));
          stubLastBill(_cart1, _pickupBill);
        },
        build: buildBloc,
        act: (bloc) async {
          await startedPriced(bloc);
          bloc.add(const CheckoutMethodChosen(CheckoutMethod.pickup));
        },
        skip: 3,
        expect: () => [
          pickedUp(bill: _pickupBill, pricing: CheckoutLoad.failed),
        ],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should show offline with the last bill and no call when pickup is '
        'chosen while known offline',
        setUp: () {
          stubLastBill(_cart1, _localBill);
        },
        build: buildBloc,
        act: (bloc) async {
          await startedPriced(bloc);
          bloc
            ..add(const CheckoutOnlineChanged(false))
            ..add(const CheckoutMethodChosen(CheckoutMethod.pickup));
        },
        skip: 3,
        expect: () => [
          pickedUp(bill: _localBill, pricing: CheckoutLoad.offline),
        ],
        verify: (_) => verifyNever(() => mockPreviewCart(any())),
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should ask the pickup bill by itself when back online',
        setUp: () {
          stubLastBill(_cart1, _localBill);
          stubPreview(_cart1, ApiSuccess(_pickupBill.preview));
        },
        build: buildBloc,
        act: (bloc) async {
          await startedPriced(bloc);
          bloc
            ..add(const CheckoutOnlineChanged(false))
            ..add(const CheckoutMethodChosen(CheckoutMethod.pickup));
          await bloc.stream.firstWhere(
            (s) => s.pricing == CheckoutLoad.offline,
          );
          bloc.add(const CheckoutOnlineChanged(true));
        },
        skip: 4,
        expect: () => [
          pickedUp(pricing: CheckoutLoad.loading),
          pickedUp(bill: _pickupBill),
        ],
        verify: (_) => verify(() => mockPreviewCart(any())).called(1),
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should ask the pickup bill again on retry after it failed',
        setUp: () {
          stubLastBill(_cart1, _pickupBill);
        },
        build: buildBloc,
        act: (bloc) async {
          stubPreview(_cart1, const ApiFailure(ServerFailure()));
          await startedPriced(bloc);
          bloc.add(const CheckoutMethodChosen(CheckoutMethod.pickup));
          await bloc.stream.firstWhere((s) => s.pricing == CheckoutLoad.failed);
          stubPreview(_cart1, ApiSuccess(_pickupBill2.preview));
          bloc.add(const CheckoutRetried());
        },
        skip: 4,
        expect: () => [
          pickedUp(pricing: CheckoutLoad.loading),
          pickedUp(bill: _pickupBill2),
        ],
        verify: (_) => verify(() => mockPreviewCart(any())).called(2),
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should not price an empty cart on pickup',
        build: buildBloc,
        act: (bloc) => startedAnswered(bloc, method: CheckoutMethod.pickup),
        skip: 2,
        expect: () => <CheckoutState>[],
        verify: (_) {
          verifyNever(() => mockPreviewCart(any()));
          verifyNever(() => mockLoadLastBill(any()));
        },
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
      final pricedBill = FullBill(
        preview: _preview(180, {
          _pizza(1).key: const LineOk(unitPrice: 100),
          _feteer.key: const LineOk(unitPrice: 80),
        }),
      );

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
        cartBill: _view(_cart1, bill: pricedBill),
      );

      /// The delivery state with the priced cart, the times ready.
      CheckoutState billed(CheckoutDraft draft, CheckoutOptions options) =>
          _ready(draft, options).copyWith(
            cart: _cart1,
            bill: pricedBill,
            pricing: CheckoutLoad.ready,
          );

      /// 10:30 م: as soon as possible does not reach the closing any more.
      final lateEvening = DateTime.utc(2026, 12, 22, 20, 30);

      /// 9:00 ص: closed until 11:00 ص.
      final beforeOpening = DateTime.utc(2026, 12, 22, 7);

      /// The delivery state with the priced cart, the times not here.
      CheckoutState unTimed(CheckoutLoad times) => _without(
        _draft(time: _fresh, phone: _phone),
        times,
      ).copyWith(cart: _cart1, bill: pricedBill, pricing: CheckoutLoad.ready);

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
              bill: FullBill(
                preview: _preview(0, {
                  _pizza(1).key: const LineSoldOut(unitPrice: 100),
                  _feteer.key: const LineSoldOut(unitPrice: 80),
                }),
              ),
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
        'should confirm when everything is there with a full bill',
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
        'should send the delivery bill to the page when the cart has no '
        'connection',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(
            bloc,
            cartBill: _view(
              _cart1,
              bill: _localBill,
              load: CheckoutLoad.offline,
            ),
          );
          bloc
            ..add(const CheckoutPhoneChosen(_phone))
            ..add(const CheckoutConfirmTapped());
        },
        skip: 3,
        expect: () => [
          delivered(bill: _localBill, pricing: CheckoutLoad.offline).copyWith(
            draft: _draft(phone: _phone),
            outcome: _outcome(CheckoutOutcome.retryCartBill),
          ),
        ],
        verify: (_) {
          verifyNever(() => mockPreviewCart(any()));
        },
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should never confirm a local bill',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(
            bloc,
            cartBill: _view(_cart1, bill: _localBill),
          );
          bloc
            ..add(const CheckoutPhoneChosen(_phone))
            ..add(const CheckoutConfirmTapped());
        },
        skip: 3,
        expect: () => [
          delivered(bill: _localBill).copyWith(
            draft: _draft(phone: _phone),
            outcome: _outcome(CheckoutOutcome.retryCartBill),
          ),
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
        'should ask the pickup bill again and tell offline when it still has '
        'no connection',
        setUp: () {
          stubLastBill(_cart1, pricedBill);
        },
        build: buildBloc,
        act: (bloc) async {
          stubPreview(_cart1, const ApiFailure(ServerFailure()));
          await startedBilled(bloc);
          bloc.add(const CheckoutMethodChosen(CheckoutMethod.pickup));
          await bloc.stream.firstWhere(
            (s) => s.pricing == CheckoutLoad.failed && s.options != null,
          );
          bloc.add(const CheckoutPhoneChosen(_phone));
          stubPreview(_cart1, const ApiFailure(NetworkFailure()));
          bloc.add(const CheckoutConfirmTapped());
        },
        skip: 5,
        expect: () => [
          pickedUp(pricing: CheckoutLoad.loading).copyWith(
            draft: _draft(method: CheckoutMethod.pickup, phone: _phone),
          ),
          pickedUp(bill: pricedBill, pricing: CheckoutLoad.offline).copyWith(
            draft: _draft(method: CheckoutMethod.pickup, phone: _phone),
          ),
          pickedUp(bill: pricedBill, pricing: CheckoutLoad.offline).copyWith(
            draft: _draft(method: CheckoutMethod.pickup, phone: _phone),
            outcome: _outcome(CheckoutOutcome.offline),
          ),
        ],
        verify: (_) => verify(() => mockPreviewCart(any())).called(2),
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should tell failed when the pickup bill is still not the server one '
        'after the ask',
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(
            bloc,
            method: CheckoutMethod.pickup,
            cartBill: _view(Cart.empty, bill: _localBill),
          );
          bloc
            ..add(const CheckoutPhoneChosen(_phone))
            ..add(const CheckoutConfirmTapped());
          await Future<void>.delayed(Duration.zero);
        },
        verify: (bloc) =>
            expect(bloc.state.outcome, _outcome(CheckoutOutcome.failed)),
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should tell nothing about the ask when the method changes while it '
        'waits',
        setUp: () => stubLastBill(_cart1, pricedBill),
        build: buildBloc,
        act: (bloc) async {
          stubPreview(_cart1, const ApiFailure(NetworkFailure()));
          await startedBilled(bloc);
          bloc.add(const CheckoutMethodChosen(CheckoutMethod.pickup));
          await bloc.stream.firstWhere(
            (s) => s.pricing == CheckoutLoad.offline,
          );
          bloc.add(const CheckoutPhoneChosen(_phone));
          stubPreviewSlow(_cart1);
          bloc.add(const CheckoutConfirmTapped());
          await bloc.stream.firstWhere((s) => s.isBusy);
          bloc.add(const CheckoutMethodChosen(CheckoutMethod.delivery));
          await pumpEventQueue();
        },
        verify: (bloc) {
          expect(bloc.state.isBusy, isFalse);
          expect(bloc.state.outcome, isNull);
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
        bill: FullBill(preview: designPreview(total: 403)),
      );
      final pickupDesignBill = FullBill(
        preview: designPreview(total: 378, deliveryFee: null, delivery: null),
      );

      /// Another bill the cart sends after the answer.
      final newerBill = FullBill(preview: designPreview(total: 410));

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
        preview: (state.bill! as FullBill).preview,
        draft: state.draft,
        options: state.options!,
      );

      setUp(() {
        stubPreview(designCart, ApiSuccess(pickupDesignBill.preview));
      });

      /// Opens on [method] with the design cart and a phone, with the
      /// [time] and [payment] chosen, and waits for every answer.
      Future<CheckoutBloc> opened({
        CheckoutMethod method = CheckoutMethod.delivery,
        TimeChoice? time,
        PaymentMethod? payment,
      }) async {
        final bloc = buildBloc();
        addTearDown(bloc.close);
        await startedAnswered(bloc, method: method, cartBill: designView);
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
              'and no pricing when $name', () async {
            // Arrange
            final bloc = await opened();

            // Act
            await answered(bloc, answer);

            // Assert
            expect(bloc.state.bill, FullBill(preview: answer.preview));
            expect((bloc.state.bill! as FullBill).preview.total, total);
            expect(bloc.state.pricing, CheckoutLoad.ready);
            expect(bloc.state.changes, changes);
            verifyNever(() => mockPreviewCart(any()));
            verifyNever(() => mockLoadLastBill(any()));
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

        test('should keep the bill of the answer when the cart says nothing '
            'new', () async {
          // Arrange
          final bloc = await opened();
          await answered(bloc, priceAnswer);

          // Act
          await added(bloc, CheckoutCartBillChanged(designView));

          // Assert
          expect(bloc.state.bill, FullBill(preview: priceAnswer.preview));
        });

        test('should keep the bill of the answer while the cart prices '
            'again', () async {
          // Arrange
          final bloc = await opened();
          await answered(bloc, priceAnswer);

          // Act
          await added(
            bloc,
            CheckoutCartBillChanged(
              _view(
                designCart,
                bill: designView.bill,
                load: CheckoutLoad.loading,
              ),
            ),
          );

          // Assert
          expect(bloc.state.bill, FullBill(preview: priceAnswer.preview));
          expect(bloc.state.pricing, CheckoutLoad.ready);
        });

        test('should keep the bill of the answer when the cart pricing ends '
            'offline', () async {
          // Arrange
          final bloc = await opened();
          await answered(bloc, priceAnswer);

          // Act
          await added(
            bloc,
            CheckoutCartBillChanged(
              _view(
                designCart,
                bill: designView.bill,
                load: CheckoutLoad.loading,
              ),
            ),
          );
          await added(
            bloc,
            CheckoutCartBillChanged(
              _view(
                designCart,
                bill: designView.bill,
                load: CheckoutLoad.offline,
              ),
            ),
          );

          // Assert
          expect(bloc.state.bill, FullBill(preview: priceAnswer.preview));
          expect(bloc.state.pricing, CheckoutLoad.ready);
        });

        test('should show the newer priced bill of the cart and keep the '
            'alerts', () async {
          // Arrange
          final bloc = await opened();
          await answered(bloc, priceAnswer);

          // Act
          await added(
            bloc,
            CheckoutCartBillChanged(
              _view(
                designCart,
                bill: designView.bill,
                load: CheckoutLoad.loading,
              ),
            ),
          );
          await added(
            bloc,
            CheckoutCartBillChanged(_view(designCart, bill: newerBill)),
          );

          // Assert
          expect(bloc.state.bill, newerBill);
          expect(bloc.state.pricing, CheckoutLoad.ready);
          expect(bloc.state.changes, isNotEmpty);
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
          expect(bloc.state.bill, FullBill(preview: priceAnswer.preview));
          verifyNever(() => mockPreviewCart(any()));
        });

        test('should wait for the cart bill of another area', () async {
          // Arrange
          final bloc = await opened();
          await answered(bloc, priceAnswer);

          // Act
          await added(
            bloc,
            const CheckoutPlaceChanged(place: _far, area: _pendingArea),
          );

          // Assert
          expect(bloc.state.bill, isNull);
          expect(bloc.state.pricing, CheckoutLoad.loading);
          expect(bloc.state.outcome, isNull);
        });

        test('should show the cart bill of another area once the cart priced '
            'it', () async {
          // Arrange
          final bloc = await opened();
          await answered(bloc, priceAnswer);
          await added(
            bloc,
            const CheckoutPlaceChanged(place: _far, area: _pendingArea),
          );

          // Act
          await added(
            bloc,
            CheckoutCartBillChanged(
              _view(
                designCart,
                bill: designView.bill,
                load: CheckoutLoad.loading,
              ),
            ),
          );
          await added(
            bloc,
            CheckoutCartBillChanged(_view(designCart, bill: newerBill)),
          );

          // Assert
          expect(bloc.state.bill, newerBill);
          expect(bloc.state.pricing, CheckoutLoad.ready);
        });

        test('should put the answer in place of the pickup bill with no '
            'pricing', () async {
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
          expect(bloc.state.bill, FullBill(preview: pickupPrice.preview));
          expect(bloc.state.pricing, CheckoutLoad.ready);
          verify(() => mockPreviewCart(_pickupBillOf(designCart))).called(1);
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
            expect(bloc.state.bill, FullBill(preview: refused.preview));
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
            CheckoutCartBillChanged(_view(smaller, load: CheckoutLoad.loading)),
          );

          // Assert
          expect(bloc.state.changes, isEmpty);
          expect(bloc.state.cart, smaller);
          expect(bloc.state.bill, isNull);
          expect(bloc.state.pricing, CheckoutLoad.loading);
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
          expect((bloc.state.bill! as FullBill).preview.total, 408);
        });
      });

      group('another method', () {
        test('should price pickup again after a change on delivery', () async {
          // Arrange
          final bloc = await opened();
          await added(bloc, const CheckoutMethodChosen(CheckoutMethod.pickup));
          await added(
            bloc,
            const CheckoutMethodChosen(CheckoutMethod.delivery),
          );
          await answered(bloc, priceAnswer);

          // Act
          await added(bloc, const CheckoutMethodChosen(CheckoutMethod.pickup));

          // Assert
          expect(bloc.state.bill, pickupDesignBill);
          verify(() => mockPreviewCart(_pickupBillOf(designCart))).called(2);
        });

        test('should ask the cart to price again on the way back to delivery '
            'after a change', () async {
          // Arrange
          final bloc = await opened();
          await answered(bloc, priceAnswer);
          await added(bloc, const CheckoutMethodChosen(CheckoutMethod.pickup));

          // Act
          await added(
            bloc,
            const CheckoutMethodChosen(CheckoutMethod.delivery),
          );

          // Assert
          expect(bloc.state.bill, isNull);
          expect(bloc.state.pricing, CheckoutLoad.loading);
          expect(bloc.state.outcome, _outcome(CheckoutOutcome.retryCartBill));
        });

        test('should show the bill the cart priced again on the way back to '
            'delivery', () async {
          // Arrange
          final bloc = await opened();
          await answered(bloc, priceAnswer);
          await added(bloc, const CheckoutMethodChosen(CheckoutMethod.pickup));
          await added(
            bloc,
            const CheckoutMethodChosen(CheckoutMethod.delivery),
          );

          // Act
          await added(
            bloc,
            CheckoutCartBillChanged(
              _view(
                designCart,
                bill: designView.bill,
                load: CheckoutLoad.loading,
              ),
            ),
          );
          await added(
            bloc,
            CheckoutCartBillChanged(_view(designCart, bill: newerBill)),
          );

          // Assert
          expect(bloc.state.bill, newerBill);
          expect(bloc.state.pricing, CheckoutLoad.ready);
        });

        test('should show the cart bill at once on the way back when the cart '
            'priced since the answer', () async {
          // Arrange
          final bloc = await opened();
          await answered(bloc, priceAnswer);
          await added(
            bloc,
            CheckoutCartBillChanged(
              _view(
                designCart,
                bill: designView.bill,
                load: CheckoutLoad.loading,
              ),
            ),
          );
          await added(
            bloc,
            CheckoutCartBillChanged(_view(designCart, bill: newerBill)),
          );
          await added(bloc, const CheckoutMethodChosen(CheckoutMethod.pickup));

          // Act
          await added(
            bloc,
            const CheckoutMethodChosen(CheckoutMethod.delivery),
          );

          // Assert
          expect(bloc.state.bill, newerBill);
          expect(bloc.state.outcome, isNull);
        });

        test('should ask the cart to price again on delivery after a change '
            'on pickup', () async {
          // Arrange
          final bloc = await opened(method: CheckoutMethod.pickup);
          await answered(
            bloc,
            changed(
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
            ),
          );

          // Act
          await added(
            bloc,
            const CheckoutMethodChosen(CheckoutMethod.delivery),
          );

          // Assert
          expect(bloc.state.bill, isNull);
          expect(bloc.state.pricing, CheckoutLoad.loading);
          expect(bloc.state.outcome, _outcome(CheckoutOutcome.retryCartBill));
        });
      });
    });

    blocTest<CheckoutBloc, CheckoutState>(
      'should emit nothing when it is closed while a call runs',
      build: buildBloc,
      act: (bloc) async {
        final answer = stubPreviewSlow(_cart1);
        await startedAnswered(
          bloc,
          method: CheckoutMethod.pickup,
          cartBill: _view(_cart1, bill: _deliveryBill),
        );
        await bloc.close();
        answer.complete(ApiSuccess(_pickupBill.preview));
      },
      skip: 1,
      expect: () => [pickedUp(pricing: CheckoutLoad.loading)],
    );
  });

  group('CheckoutBillOutdated', () {
    /// The server prices the pickup of [_cart1] with the next of [bills] at
    /// each call.
    void stubPreviews(List<FullBill> bills) {
      final queue = [...bills];
      when(() => mockPreviewCart(_pickupBillOf(_cart1)))
          .thenAnswer((_) async => ApiSuccess(queue.removeAt(0).preview));
    }

    /// Starts on pickup, priced with [_pickupBill], and waits for it.
    Future<void> startedOnPickup(CheckoutBloc bloc) async {
      await startedAnswered(
        bloc,
        method: CheckoutMethod.pickup,
        cartBill: _view(_cart1, bill: _deliveryBill),
      );
      await bloc.stream.firstWhere(
        (s) => s.pricing == CheckoutLoad.ready && s.options != null,
      );
    }

    blocTest<CheckoutBloc, CheckoutState>(
      'should price the pickup bill again and show its new total when it is '
      'outdated on pickup',
      setUp: () {
        stubPreviews([_pickupBill, _pickupBill2]);
      },
      build: buildBloc,
      act: (bloc) async {
        await startedOnPickup(bloc);
        bloc.add(const CheckoutBillOutdated());
      },
      skip: 3,
      expect: () => [
        pickedUp(pricing: CheckoutLoad.loading),
        pickedUp(bill: _pickupBill2),
      ],
      verify: (_) =>
          verify(() => mockPreviewCart(_pickupBillOf(_cart1))).called(2),
    );

    blocTest<CheckoutBloc, CheckoutState>(
      'should emit nothing and price nothing when it is outdated on delivery',
      build: buildBloc,
      act: (bloc) async {
        await startedPriced(bloc);
        bloc.add(const CheckoutBillOutdated());
      },
      skip: 2,
      expect: () => <CheckoutState>[],
      verify: (_) => verifyNever(() => mockPreviewCart(any())),
    );

    blocTest<CheckoutBloc, CheckoutState>(
      'should price the pickup bill again when pickup is chosen after it was '
      'outdated on delivery',
      setUp: () {
        stubPreviews([_pickupBill, _pickupBill2]);
      },
      build: buildBloc,
      act: (bloc) async {
        await startedPriced(bloc);
        bloc.add(const CheckoutMethodChosen(CheckoutMethod.pickup));
        await bloc.stream.firstWhere(
          (s) => s.pricing == CheckoutLoad.ready && s.options != null,
        );
        bloc.add(const CheckoutMethodChosen(CheckoutMethod.delivery));
        await bloc.stream.firstWhere((s) => s.options == cityOptions);
        bloc
          ..add(const CheckoutBillOutdated())
          ..add(const CheckoutMethodChosen(CheckoutMethod.pickup));
        await bloc.stream.firstWhere(
          (s) => s.bill == _pickupBill2 && s.options != null,
        );
      },
      verify: (bloc) {
        expect(bloc.state, pickedUp(bill: _pickupBill2));
        verify(() => mockPreviewCart(_pickupBillOf(_cart1))).called(2);
      },
    );

    blocTest<CheckoutBloc, CheckoutState>(
      'should ask the cart to price again when back to delivery after it was '
      'outdated on pickup',
      setUp: () {
        stubPreviews([_pickupBill, _pickupBill2]);
      },
      build: buildBloc,
      act: (bloc) async {
        await startedOnPickup(bloc);
        bloc.add(const CheckoutBillOutdated());
        await bloc.stream.firstWhere((s) => s.bill == _pickupBill2);
        bloc.add(const CheckoutMethodChosen(CheckoutMethod.delivery));
      },
      skip: 5,
      expect: () => [
        delivered(
          bill: null,
          pricing: CheckoutLoad.loading,
        ).copyWith(outcome: _outcome(CheckoutOutcome.retryCartBill)),
      ],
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
      final state = CheckoutState(draft: _draft(), pricing: CheckoutLoad.ready);

      // Assert
      expect(state.isBusy, isTrue);
    });

    test('should not be busy when the times and the bill are here', () {
      // Arrange
      final state = CheckoutState(
        draft: _draft(),
        times: CheckoutLoad.ready,
        pricing: CheckoutLoad.ready,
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

      test(
        'should list the billed lines at the billed price of a full bill',
        () {
          // Arrange
          final state = CheckoutState(
            cart: cart,
            bill: FullBill(
              preview: _preview(120, {
                _pizza(1).key: const LinePriceChanged(
                  unitPrice: 120,
                  oldUnitPrice: 100,
                ),
                _feteer.key: const LineSoldOut(unitPrice: 80),
                mealPart.key: const LineMealPartOut(
                  unitPrice: 150,
                  outItemId: 'x',
                ),
                gone.key: const LineRemoved(),
              }),
            ),
          );

          // Assert
          expect(state.billedLines, [_pizza(1, unitPrice: 120)]);
        },
      );

      test('should leave out the unavailable lines of a local bill', () {
        // Arrange
        final state = CheckoutState(cart: cart, bill: _localBill);

        // Assert
        expect(state.billedLines, [_pizza(1), mealPart, gone]);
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
