import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/delivery_place.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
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
import 'package:hika_app/features/checkout/domain/usecases/get_checkout_options.dart';
import 'package:hika_app/features/checkout/domain/utils/build_order_request.dart';
import 'package:hika_app/features/checkout/domain/utils/draft_rules.dart';
import 'package:hika_app/features/checkout/presentation/bloc/checkout_bloc.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';
import 'package:mocktail/mocktail.dart';

class _MockGetCheckoutOptions extends Mock implements GetCheckoutOptions {}

class _MockPreviewCart extends Mock implements PreviewCart {}

class _MockLoadLastBill extends Mock implements LoadLastBill {}

class _MockGetAccountPhone extends Mock implements GetAccountPhone {}

typedef _Params = ({CheckoutMethod method, String? areaId, bool fresh});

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
const _farther = AddressPlace(addressId: 'farther', areaId: 'village-e');
const _fresh = NoTime(lost: null);
const _bothTransfers = [PaymentMethod.vodafoneCash, PaymentMethod.instapay];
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
      freeDelivery: null,
      balance: null,
      points: null,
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

_Params _delivery(String areaId, {bool fresh = false}) =>
    (method: CheckoutMethod.delivery, areaId: areaId, fresh: fresh);

const _Params _pickup = (
  method: CheckoutMethod.pickup,
  areaId: null,
  fresh: false,
);

/// Delivery with no place chosen yet.
const _Params _noArea = (
  method: CheckoutMethod.delivery,
  areaId: null,
  fresh: false,
);

DeliveryArea _area({bool isOpen = true, int minutes = 45}) => DeliveryArea(
  id: 'city-a',
  name: 'المدينة',
  group: AreaGroup.city,
  fee: FixedFee(amount: 20, minutes: minutes),
  isOpen: isOpen,
  center: const GeoLocation(lat: 27.1, lng: 29.2),
  limitKm: 3,
);

/// A Cairo slot at [hour] o'clock on 22 Dec 2026 (UTC+2).
TimeSlot _slot(int hour) => TimeSlot(
  start: DateTime.utc(2026, 12, 22, hour - 2),
  from: hour * 60,
  to: hour * 60 + 60,
);

CheckoutOptions _options({
  PlaceState place = PlaceState.ok,
  AsapState asap = const AsapOk(minutes: 45),
  List<TimeSlot> slots = const [],
}) => CheckoutOptions(
  place: place,
  asap: asap,
  days: [
    SlotDay(day: SlotDayKind.today, date: DateTime(2026, 12, 22), slots: slots),
  ],
  transfers: _bothTransfers,
);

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
  late _MockGetCheckoutOptions mockGetOptions;
  late _MockPreviewCart mockPreviewCart;
  late _MockLoadLastBill mockLoadLastBill;
  late _MockGetAccountPhone mockGetAccountPhone;

  final slot10 = _slot(10);
  final slot11 = _slot(11);
  final slot12 = _slot(12);
  final cityOptions = _options(slots: [slot10, slot11, slot12]);
  final cityOptionsLater = _options(slots: [slot11, slot12]);
  final villageOptions = _options(slots: [slot11]);
  final otherVillageOptions = _options(slots: [slot12]);
  final pickupOptions = _options(
    asap: const AsapOk(minutes: 20),
    slots: [slot11],
  );
  final closedOptions = _options(
    asap: const AsapClosed(opensAt: 12 * 60),
    slots: [slot12],
  );

  setUpAll(() {
    registerFallbackValue(_pickup);
    registerFallbackValue(_pickupBillOf(Cart.empty));
  });

  setUp(() {
    mockGetOptions = _MockGetCheckoutOptions();
    mockPreviewCart = _MockPreviewCart();
    mockLoadLastBill = _MockLoadLastBill();
    mockGetAccountPhone = _MockGetAccountPhone();
    // The account phone gets no answer unless the test gives one.
    when(() => mockGetAccountPhone(any()))
        .thenAnswer((_) => Completer<ApiResult<String>>().future);
  });

  CheckoutBloc buildBloc() => CheckoutBloc(
    mockGetOptions,
    mockPreviewCart,
    mockLoadLastBill,
    mockGetAccountPhone,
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

  void stub(_Params params, ApiResult<CheckoutOptions> result) {
    when(() => mockGetOptions(params)).thenAnswer((_) async => result);
  }

  /// The server answers [params] only when the completer is completed.
  Completer<ApiResult<CheckoutOptions>> stubSlow(_Params params) {
    final answer = Completer<ApiResult<CheckoutOptions>>();
    when(() => mockGetOptions(params)).thenAnswer((_) => answer.future);
    return answer;
  }

  /// Without [withArea] the live area is not known yet.
  CheckoutStarted started({
    DeliveryPlace place = _home,
    bool withArea = true,
    CheckoutMethod method = CheckoutMethod.delivery,
    CartBillView cartBill = _cartBill,
    bool online = true,
  }) => CheckoutStarted(
    uid: _uid,
    place: place,
    area: withArea ? _area() : null,
    method: method,
    cartBill: cartBill,
    online: online,
  );

  void stubCity() => stub(_delivery('city-a'), ApiSuccess(cityOptions));

  /// Starts the page and waits for the first answer of the times.
  Future<void> startedAnswered(
    CheckoutBloc bloc, {
    DeliveryPlace place = _home,
    bool withArea = true,
    CheckoutMethod method = CheckoutMethod.delivery,
    CartBillView cartBill = _cartBill,
  }) async {
    bloc.add(
      started(
        place: place,
        withArea: withArea,
        method: method,
        cartBill: cartBill,
      ),
    );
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
        'should ask the delivery times of the area then settle the draft',
        setUp: stubCity,
        build: buildBloc,
        act: (bloc) => bloc.add(started()),
        expect: () => [
          _loading(_draft(time: _fresh)),
          _ready(_draft(), cityOptions),
        ],
        verify: (_) {
          verify(() => mockGetOptions(_delivery('city-a'))).called(1);
          verifyNoMoreInteractions(mockGetOptions);
        },
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should ask the pickup times with no area when started on pickup',
        setUp: () => stub(_pickup, ApiSuccess(pickupOptions)),
        build: buildBloc,
        act: (bloc) => bloc.add(started(method: CheckoutMethod.pickup)),
        expect: () => [
          _loading(_draft(method: CheckoutMethod.pickup, time: _fresh)),
          _ready(_draft(method: CheckoutMethod.pickup), pickupOptions),
        ],
        verify: (_) {
          verify(() => mockGetOptions(_pickup)).called(1);
          verifyNoMoreInteractions(mockGetOptions);
        },
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should show offline with no call when started offline',
        build: buildBloc,
        act: (bloc) => bloc.add(started(online: false)),
        expect: () => [_without(_draft(time: _fresh), CheckoutLoad.offline)],
        verify: (_) => verifyNever(() => mockGetOptions(any())),
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should show offline when the first load has no connection',
        setUp: () =>
            stub(_delivery('city-a'), const ApiFailure(NetworkFailure())),
        build: buildBloc,
        act: (bloc) => bloc.add(started()),
        expect: () => [
          _loading(_draft(time: _fresh)),
          _without(_draft(time: _fresh), CheckoutLoad.offline),
        ],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should show failed when the first load fails otherwise',
        setUp: () =>
            stub(_delivery('city-a'), const ApiFailure(ServerFailure())),
        build: buildBloc,
        act: (bloc) => bloc.add(started()),
        expect: () => [
          _loading(_draft(time: _fresh)),
          _without(_draft(time: _fresh), CheckoutLoad.failed),
        ],
      );
    });

    group('CheckoutMethodChosen', () {
      blocTest<CheckoutBloc, CheckoutState>(
        'should drop the times and ask once when pickup is chosen',
        setUp: () {
          stubCity();
          stub(_pickup, ApiSuccess(pickupOptions));
        },
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc.add(const CheckoutMethodChosen(CheckoutMethod.pickup));
        },
        skip: 2,
        expect: () => [
          _loading(_draft(method: CheckoutMethod.pickup)),
          _ready(_draft(method: CheckoutMethod.pickup), pickupOptions),
        ],
        verify: (_) => verify(() => mockGetOptions(_pickup)).called(1),
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should do nothing when the same method is chosen',
        setUp: stubCity,
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc.add(const CheckoutMethodChosen(CheckoutMethod.delivery));
        },
        skip: 2,
        expect: () => <CheckoutState>[],
        verify: (_) =>
            verify(() => mockGetOptions(_delivery('city-a'))).called(1),
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should keep the address and use the delivery answer again when '
        'back to delivery',
        setUp: () {
          stubCity();
          stub(_pickup, ApiSuccess(pickupOptions));
        },
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc.add(const CheckoutMethodChosen(CheckoutMethod.pickup));
          await bloc.stream.firstWhere((s) => s.options == pickupOptions);
          bloc.add(const CheckoutMethodChosen(CheckoutMethod.delivery));
        },
        skip: 4,
        expect: () => [_loading(_draft()), _ready(_draft(), cityOptions)],
        verify: (_) =>
            verify(() => mockGetOptions(_delivery('city-a'))).called(2),
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should keep a slot that pickup has too',
        setUp: () {
          stubCity();
          stub(_pickup, ApiSuccess(pickupOptions));
        },
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc
            ..add(CheckoutTimeChosen(SlotChoice(slot11)))
            ..add(const CheckoutMethodChosen(CheckoutMethod.pickup));
        },
        skip: 4,
        expect: () => [
          _ready(
            _draft(method: CheckoutMethod.pickup, time: SlotChoice(slot11)),
            pickupOptions,
          ),
        ],
      );
    });

    group('CheckoutPlaceChanged', () {
      blocTest<CheckoutBloc, CheckoutState>(
        'should drop the times and ask once when the area changes',
        setUp: () {
          stubCity();
          stub(_delivery('village-d'), ApiSuccess(villageOptions));
        },
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc.add(CheckoutPlaceChanged(place: _far, area: _area()));
        },
        skip: 2,
        expect: () => [
          _loading(_draft(place: _far)),
          _ready(_draft(place: _far), villageOptions),
        ],
        verify: (_) {
          verify(() => mockGetOptions(_delivery('city-a'))).called(1);
          verify(() => mockGetOptions(_delivery('village-d'))).called(1);
          verifyNoMoreInteractions(mockGetOptions);
        },
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should keep the times and not ask when another address of the '
        'same area is chosen',
        setUp: stubCity,
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc.add(CheckoutPlaceChanged(place: _work, area: _area()));
        },
        skip: 2,
        expect: () => [_ready(_draft(place: _work), cityOptions)],
        verify: (_) {
          verify(() => mockGetOptions(_delivery('city-a'))).called(1);
          verifyNoMoreInteractions(mockGetOptions);
        },
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should ask the server once quietly when the live area closed',
        setUp: () {
          stubCity();
          stub(_delivery('city-a', fresh: true), ApiSuccess(closedOptions));
        },
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc.add(
            CheckoutPlaceChanged(place: _home, area: _area(isOpen: false)),
          );
        },
        skip: 2,
        expect: () => [
          _ready(
            _draft(time: const NoTime(lost: TimeLostReason.closed)),
            closedOptions,
          ),
        ],
        verify: (_) {
          verify(() => mockGetOptions(_delivery('city-a', fresh: true)))
              .called(1);
        },
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should ask the server once quietly when the minutes of the live '
        'area changed',
        setUp: () {
          stubCity();
          stub(_delivery('city-a', fresh: true), ApiSuccess(cityOptionsLater));
        },
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc.add(
            CheckoutPlaceChanged(place: _home, area: _area(minutes: 60)),
          );
        },
        skip: 2,
        expect: () => [_ready(_draft(), cityOptionsLater)],
        verify: (_) {
          verify(() => mockGetOptions(_delivery('city-a', fresh: true)))
              .called(1);
        },
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should not ask when the same place comes with the same live area',
        setUp: stubCity,
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc.add(CheckoutPlaceChanged(place: _home, area: _area()));
        },
        skip: 2,
        expect: () => <CheckoutState>[],
        verify: (_) {
          verify(() => mockGetOptions(_delivery('city-a'))).called(1);
          verifyNoMoreInteractions(mockGetOptions);
        },
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should not ask when the live area becomes known for the first time',
        setUp: stubCity,
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc, withArea: false);
          bloc.add(CheckoutPlaceChanged(place: _home, area: _area()));
        },
        skip: 2,
        expect: () => <CheckoutState>[],
        verify: (_) {
          verify(() => mockGetOptions(_delivery('city-a'))).called(1);
          verifyNoMoreInteractions(mockGetOptions);
        },
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should keep the place and not ask when it changes on pickup',
        setUp: () => stub(_pickup, ApiSuccess(pickupOptions)),
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc, method: CheckoutMethod.pickup);
          bloc.add(
            CheckoutPlaceChanged(place: _far, area: _area(isOpen: false)),
          );
        },
        skip: 2,
        expect: () => [
          _ready(
            _draft(method: CheckoutMethod.pickup, place: _far),
            pickupOptions,
          ),
        ],
        verify: (_) {
          verify(() => mockGetOptions(_pickup)).called(1);
          verifyNoMoreInteractions(mockGetOptions);
        },
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should ask the server once on the way back to delivery when the '
        'live area changed while on pickup',
        setUp: () {
          stubCity();
          stub(_pickup, ApiSuccess(pickupOptions));
          stub(_delivery('city-a', fresh: true), ApiSuccess(closedOptions));
        },
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc.add(const CheckoutMethodChosen(CheckoutMethod.pickup));
          await bloc.stream.firstWhere((s) => s.options == pickupOptions);
          bloc
            ..add(
              CheckoutPlaceChanged(place: _home, area: _area(isOpen: false)),
            )
            ..add(const CheckoutMethodChosen(CheckoutMethod.delivery));
          await bloc.stream.firstWhere((s) => s.options == closedOptions);
          bloc.add(const CheckoutMethodChosen(CheckoutMethod.pickup));
          await bloc.stream.firstWhere((s) => s.options == pickupOptions);
          bloc.add(const CheckoutMethodChosen(CheckoutMethod.delivery));
        },
        skip: 4,
        expect: () => [
          _loading(_draft()),
          _ready(
            _draft(time: const NoTime(lost: TimeLostReason.closed)),
            closedOptions,
          ),
          _loading(
            _draft(
              method: CheckoutMethod.pickup,
              time: const NoTime(lost: TimeLostReason.closed),
            ),
          ),
          _ready(
            _draft(
              method: CheckoutMethod.pickup,
              time: const NoTime(lost: TimeLostReason.closed),
            ),
            pickupOptions,
          ),
          // The mark is cleared: the second way back takes the kept answer.
          _loading(_draft(time: const NoTime(lost: TimeLostReason.closed))),
          _ready(
            _draft(time: const NoTime(lost: TimeLostReason.closed)),
            cityOptions,
          ),
        ],
        verify: (_) {
          verify(() => mockGetOptions(_delivery('city-a', fresh: true)))
              .called(1);
          verify(() => mockGetOptions(_delivery('city-a'))).called(2);
        },
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should use only the last answer when two areas change quickly',
        build: buildBloc,
        act: (bloc) async {
          stubCity();
          await startedAnswered(bloc);
          final first = stubSlow(_delivery('village-d'));
          final second = stubSlow(_delivery('village-e'));
          bloc
            ..add(CheckoutPlaceChanged(place: _far, area: _area()))
            ..add(CheckoutPlaceChanged(place: _farther, area: _area()));
          await Future<void>.delayed(Duration.zero);
          second.complete(ApiSuccess(otherVillageOptions));
          await Future<void>.delayed(Duration.zero);
          first.complete(ApiSuccess(villageOptions));
          await Future<void>.delayed(Duration.zero);
        },
        skip: 2,
        expect: () => [
          _loading(_draft(place: _far)),
          _loading(_draft(place: _farther)),
          _ready(_draft(place: _farther), otherVillageOptions),
        ],
      );
    });

    group('CheckoutTimesAsked', () {
      blocTest<CheckoutBloc, CheckoutState>(
        'should keep the old times until the answer and show no loading',
        build: buildBloc,
        act: (bloc) async {
          stubCity();
          await startedAnswered(bloc);
          final answer = stubSlow(_delivery('city-a'));
          bloc.add(const CheckoutTimesAsked());
          await Future<void>.delayed(Duration.zero);
          expect(bloc.state, _ready(_draft(), cityOptions));
          answer.complete(ApiSuccess(cityOptionsLater));
          await Future<void>.delayed(Duration.zero);
        },
        skip: 2,
        expect: () => [_ready(_draft(), cityOptionsLater)],
        verify: (_) =>
            verify(() => mockGetOptions(_delivery('city-a'))).called(2),
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should change nothing when the quiet ask fails',
        build: buildBloc,
        act: (bloc) async {
          stubCity();
          await startedAnswered(bloc);
          stub(_delivery('city-a'), const ApiFailure(NetworkFailure()));
          bloc.add(const CheckoutTimesAsked());
        },
        skip: 2,
        expect: () => <CheckoutState>[],
        verify: (bloc) => expect(bloc.state, _ready(_draft(), cityOptions)),
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should not call when known offline with times shown',
        setUp: stubCity,
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc
            ..add(const CheckoutOnlineChanged(false))
            ..add(const CheckoutTimesAsked());
        },
        skip: 2,
        expect: () => <CheckoutState>[],
        verify: (_) {
          verify(() => mockGetOptions(_delivery('city-a'))).called(1);
          verifyNoMoreInteractions(mockGetOptions);
        },
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should show offline with no call when known offline with no times',
        setUp: () =>
            stub(_delivery('city-a'), const ApiFailure(ServerFailure())),
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc
            ..add(const CheckoutOnlineChanged(false))
            ..add(const CheckoutTimesAsked());
        },
        skip: 2,
        expect: () => [_without(_draft(time: _fresh), CheckoutLoad.offline)],
        verify: (_) =>
            verify(() => mockGetOptions(_delivery('city-a'))).called(1),
      );
    });

    group('lost choice', () {
      blocTest<CheckoutBloc, CheckoutState>(
        'should keep the reason until the customer chooses when the slot '
        'went',
        build: buildBloc,
        act: (bloc) async {
          stubCity();
          await startedAnswered(bloc);
          bloc.add(CheckoutTimeChosen(SlotChoice(slot10)));
          stub(_delivery('city-a'), ApiSuccess(cityOptionsLater));
          bloc.add(const CheckoutTimesAsked());
          await bloc.stream.firstWhere((s) => s.options == cityOptionsLater);
          stub(_delivery('city-a'), ApiSuccess(cityOptions));
          bloc.add(const CheckoutTimesAsked());
          await bloc.stream.firstWhere((s) => s.options == cityOptions);
          bloc.add(const CheckoutTimeChosen(AsapChoice()));
        },
        skip: 2,
        expect: () => [
          _ready(_draft(time: SlotChoice(slot10)), cityOptions),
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
        setUp: stubCity,
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc
            ..add(const CheckoutPaymentChosen(PaymentMethod.vodafoneCash))
            ..add(CheckoutTimeChosen(SlotChoice(slot11)));
        },
        skip: 3,
        expect: () => [
          _ready(
            _draft(
              time: SlotChoice(slot11),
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
        setUp: stubCity,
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
        setUp: () => stub(
          _delivery('city-a'),
          ApiSuccess(_options(place: PlaceState.byPhone)),
        ),
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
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
          stubCity();
          await startedAnswered(bloc);
          bloc.add(const CheckoutPaymentChosen(PaymentMethod.vodafoneCash));
          stub(
            _delivery('city-a'),
            ApiSuccess(_options(place: PlaceState.byPhone)),
          );
          bloc.add(const CheckoutTimesAsked());
        },
        skip: 3,
        expect: () => [_ready(_draft(), _options(place: PlaceState.byPhone))],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should choose the transfer again when a fixed fee area comes after '
        'a by phone one',
        build: buildBloc,
        act: (bloc) async {
          stub(
            _delivery('city-a'),
            ApiSuccess(_options(place: PlaceState.byPhone)),
          );
          await startedAnswered(bloc);
          stubCity();
          bloc.add(const CheckoutTimesAsked());
          await bloc.stream.firstWhere((s) => s.options == cityOptions);
          bloc.add(const CheckoutPaymentChosen(PaymentMethod.instapay));
        },
        skip: 3,
        expect: () => [
          _ready(_draft(payment: PaymentMethod.instapay), cityOptions),
        ],
        verify: (bloc) => expect(bloc.state.transferBlock, isNull),
      );
    });

    group('CheckoutRetried', () {
      blocTest<CheckoutBloc, CheckoutState>(
        'should load again after a failure',
        build: buildBloc,
        act: (bloc) async {
          stub(_delivery('city-a'), const ApiFailure(ServerFailure()));
          bloc.add(started());
          await bloc.stream.firstWhere((s) => s.times == CheckoutLoad.failed);
          stubCity();
          bloc.add(const CheckoutRetried());
        },
        skip: 2,
        expect: () => [
          _loading(_draft(time: _fresh)),
          _ready(_draft(), cityOptions),
        ],
        verify: (_) =>
            verify(() => mockGetOptions(_delivery('city-a'))).called(2),
      );
    });

    group('CheckoutOnlineChanged', () {
      blocTest<CheckoutBloc, CheckoutState>(
        'should ask by itself when back online with no times',
        build: buildBloc,
        act: (bloc) async {
          stub(_delivery('city-a'), const ApiFailure(NetworkFailure()));
          bloc.add(started());
          await bloc.stream.firstWhere((s) => s.times == CheckoutLoad.offline);
          stubCity();
          bloc
            ..add(const CheckoutOnlineChanged(false))
            ..add(const CheckoutOnlineChanged(true));
        },
        skip: 2,
        expect: () => [
          _loading(_draft(time: _fresh)),
          _ready(_draft(), cityOptions),
        ],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should not ask when back online with the times ready',
        setUp: stubCity,
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc
            ..add(const CheckoutOnlineChanged(false))
            ..add(const CheckoutOnlineChanged(true));
        },
        skip: 2,
        expect: () => <CheckoutState>[],
        verify: (_) {
          verify(() => mockGetOptions(_delivery('city-a'))).called(1);
          verifyNoMoreInteractions(mockGetOptions);
        },
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should show offline with no call when the method changes while '
        'known offline',
        setUp: stubCity,
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc
            ..add(const CheckoutOnlineChanged(false))
            ..add(const CheckoutMethodChosen(CheckoutMethod.pickup));
        },
        skip: 2,
        expect: () => [
          _without(_draft(method: CheckoutMethod.pickup), CheckoutLoad.offline),
        ],
        verify: (_) => verifyNever(() => mockGetOptions(_pickup)),
      );
    });

    group('CheckoutCartBillChanged', () {
      blocTest<CheckoutBloc, CheckoutState>(
        'should open on the bill of the cart with no pricing call',
        setUp: stubCity,
        build: buildBloc,
        act: (bloc) =>
            bloc.add(started(cartBill: _view(_cart1, bill: _deliveryBill))),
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
        setUp: stubCity,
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
          stubCity();
          stub(_pickup, ApiSuccess(pickupOptions));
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
        skip: 5,
        expect: () => [
          _loading(_draft()).copyWith(
            cart: _cart1,
            bill: _pickupBill2,
            pricing: CheckoutLoad.ready,
          ),
          delivered(bill: _pickupBill2),
        ],
        verify: (_) => verify(() => mockPreviewCart(any())).called(1),
      );
    });

    group('pickup bill', () {
      blocTest<CheckoutBloc, CheckoutState>(
        'should price the cart once with no area when pickup is chosen',
        setUp: () {
          stubCity();
          stub(_pickup, ApiSuccess(pickupOptions));
          stubPreview(_cart1, ApiSuccess(_pickupBill.preview));
        },
        build: buildBloc,
        act: (bloc) async {
          await startedPriced(bloc);
          bloc.add(const CheckoutMethodChosen(CheckoutMethod.pickup));
        },
        skip: 2,
        expect: () => [
          _loading(
            _draft(method: CheckoutMethod.pickup),
          ).copyWith(cart: _cart1, bill: null, pricing: CheckoutLoad.loading),
          _loading(_draft(method: CheckoutMethod.pickup)).copyWith(
            cart: _cart1,
            bill: _pickupBill,
            pricing: CheckoutLoad.ready,
          ),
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
          stubCity();
          stub(_pickup, ApiSuccess(pickupOptions));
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
        skip: 5,
        expect: () => [
          _loading(_draft()).copyWith(
            cart: _cart1,
            bill: _deliveryBill,
            pricing: CheckoutLoad.ready,
          ),
          delivered(),
          _loading(_draft(method: CheckoutMethod.pickup)).copyWith(
            cart: _cart1,
            bill: _pickupBill,
            pricing: CheckoutLoad.ready,
          ),
          pickedUp(bill: _pickupBill),
        ],
        verify: (_) => verify(() => mockPreviewCart(any())).called(1),
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should price again when the cart changed while on pickup',
        setUp: () {
          stubCity();
          stub(_pickup, ApiSuccess(pickupOptions));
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
        skip: 5,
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
          stubCity();
          stub(_pickup, ApiSuccess(pickupOptions));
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
        skip: 7,
        expect: () => [
          _loading(
            _draft(method: CheckoutMethod.pickup),
          ).copyWith(cart: _cart1, bill: null, pricing: CheckoutLoad.loading),
          _loading(_draft(method: CheckoutMethod.pickup)).copyWith(
            cart: _cart1,
            bill: _pickupBill2,
            pricing: CheckoutLoad.ready,
          ),
          pickedUp(bill: _pickupBill2),
        ],
        verify: (_) => verify(
          () => mockPreviewCart(_pickupBillOf(_cart1, useBalance: true)),
        ).called(1),
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should keep the bill of the cart when a pickup answer comes after '
        'back to delivery',
        setUp: () {
          stubCity();
          stub(_pickup, ApiSuccess(pickupOptions));
        },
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
        skip: 4,
        expect: () => [
          _loading(_draft()).copyWith(
            cart: _cart1,
            bill: _deliveryBill,
            pricing: CheckoutLoad.ready,
          ),
          delivered(),
        ],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should show the last answer only when the method changed twice',
        setUp: () {
          stubCity();
          stub(_pickup, ApiSuccess(pickupOptions));
        },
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
        skip: 8,
        expect: () => [pickedUp(bill: _pickupBill2)],
        verify: (_) => verify(() => mockPreviewCart(any())).called(2),
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should show offline with the last bill when pickup has no '
        'connection',
        setUp: () {
          stubCity();
          stub(_pickup, ApiSuccess(pickupOptions));
          stubPreview(_cart1, const ApiFailure(NetworkFailure()));
          stubLastBill(_cart1, _localBill);
        },
        build: buildBloc,
        act: (bloc) async {
          await startedPriced(bloc);
          bloc.add(const CheckoutMethodChosen(CheckoutMethod.pickup));
        },
        skip: 4,
        expect: () => [
          pickedUp(bill: _localBill, pricing: CheckoutLoad.offline),
        ],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should show failed with the last bill when pickup fails otherwise',
        setUp: () {
          stubCity();
          stub(_pickup, ApiSuccess(pickupOptions));
          stubPreview(_cart1, const ApiFailure(ServerFailure()));
          stubLastBill(_cart1, _pickupBill);
        },
        build: buildBloc,
        act: (bloc) async {
          await startedPriced(bloc);
          bloc.add(const CheckoutMethodChosen(CheckoutMethod.pickup));
        },
        skip: 4,
        expect: () => [
          pickedUp(bill: _pickupBill, pricing: CheckoutLoad.failed),
        ],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should show offline with the last bill and no call when pickup is '
        'chosen while known offline',
        setUp: () {
          stubCity();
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
          _without(
            _draft(method: CheckoutMethod.pickup),
            CheckoutLoad.offline,
          ).copyWith(
            cart: _cart1,
            bill: _localBill,
            pricing: CheckoutLoad.offline,
          ),
        ],
        verify: (_) => verifyNever(() => mockPreviewCart(any())),
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should ask the pickup bill by itself when back online',
        setUp: () {
          stubCity();
          stub(_pickup, ApiSuccess(pickupOptions));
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
          _loading(
            _draft(method: CheckoutMethod.pickup),
          ).copyWith(cart: _cart1, bill: null, pricing: CheckoutLoad.loading),
          _loading(_draft(method: CheckoutMethod.pickup)).copyWith(
            cart: _cart1,
            bill: _pickupBill,
            pricing: CheckoutLoad.ready,
          ),
          pickedUp(bill: _pickupBill),
        ],
        verify: (_) => verify(() => mockPreviewCart(any())).called(1),
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should ask the pickup bill again on retry after it failed',
        setUp: () {
          stubCity();
          stub(_pickup, ApiSuccess(pickupOptions));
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
        skip: 5,
        expect: () => [
          pickedUp(pricing: CheckoutLoad.loading),
          pickedUp(bill: _pickupBill2),
        ],
        verify: (_) => verify(() => mockPreviewCart(any())).called(2),
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should not price an empty cart on pickup',
        setUp: () => stub(_pickup, ApiSuccess(pickupOptions)),
        build: buildBloc,
        act: (bloc) => bloc.add(started(method: CheckoutMethod.pickup)),
        skip: 2,
        expect: () => <CheckoutState>[],
        verify: (_) {
          verifyNever(() => mockPreviewCart(any()));
          verifyNever(() => mockLoadLastBill(any()));
        },
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should land both when the times answer before the bill',
        build: buildBloc,
        act: (bloc) async {
          final bill = stubPreviewSlow(_cart1);
          final times = stubSlow(_pickup);
          bloc.add(
            started(
              method: CheckoutMethod.pickup,
              cartBill: _view(_cart1, bill: _deliveryBill),
            ),
          );
          await bloc.stream.first;
          times.complete(ApiSuccess(pickupOptions));
          await bloc.stream.firstWhere((s) => s.options == pickupOptions);
          bill.complete(ApiSuccess(_pickupBill.preview));
        },
        skip: 1,
        expect: () => [
          pickedUp(pricing: CheckoutLoad.loading),
          pickedUp(bill: _pickupBill),
        ],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should land both when the bill answers before the times',
        build: buildBloc,
        act: (bloc) async {
          final bill = stubPreviewSlow(_cart1);
          final times = stubSlow(_pickup);
          bloc.add(
            started(
              method: CheckoutMethod.pickup,
              cartBill: _view(_cart1, bill: _deliveryBill),
            ),
          );
          await bloc.stream.first;
          bill.complete(ApiSuccess(_pickupBill.preview));
          await bloc.stream.firstWhere((s) => s.pricing == CheckoutLoad.ready);
          times.complete(ApiSuccess(pickupOptions));
        },
        skip: 1,
        expect: () => [
          _loading(_draft(method: CheckoutMethod.pickup, time: _fresh))
              .copyWith(
                cart: _cart1,
                bill: _pickupBill,
                pricing: CheckoutLoad.ready,
              ),
          pickedUp(bill: _pickupBill),
        ],
      );
    });

    group('account phone', () {
      blocTest<CheckoutBloc, CheckoutState>(
        'should make the account phone the phone of the draft when it arrives',
        setUp: stubCity,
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
        setUp: stubCity,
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
          stubCity();
          stubPhone(const ApiFailure(NotFoundFailure()));
        },
        build: buildBloc,
        act: (bloc) => bloc.add(started()),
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
          stubCity();
          stubPhone(const ApiFailure(ServerFailure()));
        },
        build: buildBloc,
        act: (bloc) => bloc.add(started()),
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
        setUp: stubCity,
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
        setUp: stubCity,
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
        setUp: stubCity,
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
        setUp: stubCity,
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc
            ..add(const CheckoutSlotWithoutPlace())
            ..add(CheckoutPlaceChanged(place: _work, area: _area()));
        },
        skip: 3,
        expect: () => [_ready(_draft(place: _work), cityOptions)],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should keep the mark when only an area is chosen',
        setUp: () {
          stub(_noArea, ApiSuccess(_options(place: PlaceState.none)));
          stubCity();
        },
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc, place: const NoPlace(), withArea: false);
          bloc
            ..add(const CheckoutSlotWithoutPlace())
            ..add(
              CheckoutPlaceChanged(
                place: const AreaPlace('city-a'),
                area: _area(),
              ),
            );
        },
        skip: 3,
        expect: () => [
          _loading(_draft(place: const AreaPlace('city-a')))
              .copyWith(isAddressMissing: true),
          _ready(
            _draft(place: const AreaPlace('city-a')),
            cityOptions,
          ).copyWith(isAddressMissing: true),
        ],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should take the mark off when pickup is chosen',
        setUp: () {
          stubCity();
          stub(_pickup, ApiSuccess(pickupOptions));
        },
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc
            ..add(const CheckoutSlotWithoutPlace())
            ..add(const CheckoutMethodChosen(CheckoutMethod.pickup));
        },
        skip: 3,
        expect: () => [
          _loading(_draft(method: CheckoutMethod.pickup)),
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
        bool withArea = true,
      }) => startedAnswered(
        bloc,
        place: place,
        withArea: withArea,
        cartBill: _view(_cart1, bill: pricedBill),
      );

      /// The delivery state with the priced cart, the times ready.
      CheckoutState billed(CheckoutDraft draft, CheckoutOptions options) =>
          _ready(draft, options).copyWith(
            cart: _cart1,
            bill: pricedBill,
            pricing: CheckoutLoad.ready,
          );

      /// The delivery state with the priced cart, the times not here.
      CheckoutState unTimed(CheckoutLoad times) => _without(
        _draft(time: _fresh, phone: _phone),
        times,
      ).copyWith(cart: _cart1, bill: pricedBill, pricing: CheckoutLoad.ready);

      blocTest<CheckoutBloc, CheckoutState>(
        'should do nothing while the times are on their way',
        build: buildBloc,
        act: (bloc) async {
          stubSlow(_delivery('city-a'));
          bloc.add(started(cartBill: _view(_cart1, bill: pricedBill)));
          await bloc.stream.first;
          bloc.add(const CheckoutConfirmTapped());
        },
        skip: 1,
        expect: () => <CheckoutState>[],
        verify: (bloc) => expect(bloc.state.outcome, isNull),
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should mark the address and point to it first when there is no '
        'address and no phone',
        setUp: () =>
            stub(_noArea, ApiSuccess(_options(place: PlaceState.none))),
        build: buildBloc,
        act: (bloc) async {
          await startedBilled(bloc, place: const NoPlace(), withArea: false);
          bloc.add(const CheckoutConfirmTapped());
        },
        skip: 2,
        expect: () => [
          billed(
            _draft(place: const NoPlace()),
            _options(place: PlaceState.none),
          ).copyWith(
            isAddressMissing: true,
            outcome: _outcome(CheckoutOutcome.addressMissing),
          ),
        ],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should point to the place when the area is closed',
        setUp: () => stub(
          _delivery('city-a'),
          ApiSuccess(_options(place: PlaceState.closed)),
        ),
        build: buildBloc,
        act: (bloc) async {
          await startedBilled(bloc);
          bloc.add(const CheckoutConfirmTapped());
        },
        skip: 2,
        expect: () => [
          billed(
            _draft(),
            _options(place: PlaceState.closed),
          ).copyWith(outcome: _outcome(CheckoutOutcome.choosePlace)),
        ],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should point to the time when none is chosen',
        setUp: () => stub(
          _delivery('city-a'),
          ApiSuccess(_options(asap: const AsapEnded())),
        ),
        build: buildBloc,
        act: (bloc) async {
          await startedBilled(bloc);
          bloc.add(const CheckoutConfirmTapped());
        },
        skip: 2,
        expect: () => [
          billed(
            _draft(time: const NoTime(lost: TimeLostReason.asapEnded)),
            _options(asap: const AsapEnded()),
          ).copyWith(outcome: _outcome(CheckoutOutcome.chooseTime)),
        ],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should point to the phone when none is there',
        setUp: stubCity,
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
        setUp: stubCity,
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
        setUp: () => stub(
          _delivery('city-a'),
          ApiSuccess(
            _options(
              place: PlaceState.byPhone,
              asap: const AsapClosed(opensAt: 12 * 60),
            ),
          ),
        ),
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
            _draft(time: _fresh, phone: _phone),
            _options(
              place: PlaceState.byPhone,
              asap: const AsapClosed(opensAt: 12 * 60),
            ),
          ).copyWith(outcome: _outcome(CheckoutOutcome.confirmed)),
        ],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should confirm when everything is there with a full bill',
        setUp: stubCity,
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
        setUp: stubCity,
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
        setUp: stubCity,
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
          verify(() => mockGetOptions(_delivery('city-a'))).called(1);
          verifyNoMoreInteractions(mockGetOptions);
          verifyNever(() => mockPreviewCart(any()));
        },
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should never confirm a local bill',
        setUp: stubCity,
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
        'should ask the times again and tell offline when they still have '
        'no connection',
        build: buildBloc,
        act: (bloc) async {
          stub(_delivery('city-a'), const ApiFailure(ServerFailure()));
          await startedBilled(bloc);
          bloc.add(const CheckoutPhoneChosen(_phone));
          stub(_delivery('city-a'), const ApiFailure(NetworkFailure()));
          bloc.add(const CheckoutConfirmTapped());
        },
        skip: 3,
        expect: () => [
          unTimed(CheckoutLoad.loading),
          unTimed(CheckoutLoad.offline),
          unTimed(CheckoutLoad.offline)
              .copyWith(outcome: _outcome(CheckoutOutcome.offline)),
        ],
        verify: (_) =>
            verify(() => mockGetOptions(_delivery('city-a'))).called(2),
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should tell failed when the times still fail otherwise',
        build: buildBloc,
        act: (bloc) async {
          stub(_delivery('city-a'), const ApiFailure(ServerFailure()));
          await startedBilled(bloc);
          bloc
            ..add(const CheckoutPhoneChosen(_phone))
            ..add(const CheckoutConfirmTapped());
        },
        skip: 3,
        expect: () => [
          unTimed(CheckoutLoad.loading),
          unTimed(CheckoutLoad.failed),
          unTimed(CheckoutLoad.failed)
              .copyWith(outcome: _outcome(CheckoutOutcome.failed)),
        ],
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should not confirm by itself when the times arrive',
        build: buildBloc,
        act: (bloc) async {
          stub(_delivery('city-a'), const ApiFailure(ServerFailure()));
          await startedBilled(bloc);
          bloc.add(const CheckoutPhoneChosen(_phone));
          stubCity();
          bloc.add(const CheckoutConfirmTapped());
        },
        skip: 3,
        expect: () => [
          unTimed(CheckoutLoad.loading),
          billed(_draft(phone: _phone), cityOptions),
        ],
        verify: (bloc) => expect(bloc.state.outcome, isNull),
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should ask the pickup bill again and tell offline when it still has '
        'no connection',
        setUp: () {
          stubCity();
          stub(_pickup, ApiSuccess(pickupOptions));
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
        skip: 6,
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
        setUp: () => stub(_pickup, ApiSuccess(pickupOptions)),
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
        setUp: () {
          stub(_pickup, const ApiFailure(NetworkFailure()));
          stubPreview(_cart1, const ApiFailure(NetworkFailure()));
          stubLastBill(_cart1, pricedBill);
        },
        build: buildBloc,
        act: (bloc) async {
          stub(_delivery('city-a'), const ApiFailure(NetworkFailure()));
          await startedBilled(bloc);
          bloc.add(const CheckoutPhoneChosen(_phone));
          stubSlow(_delivery('city-a'));
          bloc.add(const CheckoutConfirmTapped());
          await bloc.stream.firstWhere((s) => s.isBusy);
          bloc.add(const CheckoutMethodChosen(CheckoutMethod.pickup));
          await bloc.stream.firstWhere(
            (s) => s.draft.method == CheckoutMethod.pickup && !s.isBusy,
          );
          await Future<void>.delayed(Duration.zero);
        },
        verify: (bloc) {
          expect(bloc.state.times, CheckoutLoad.offline);
          expect(bloc.state.outcome, isNull);
        },
      );

      blocTest<CheckoutBloc, CheckoutState>(
        'should tell offline with no call when known offline with no times',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(
            started(online: false, cartBill: _view(_cart1, bill: pricedBill)),
          );
          await bloc.stream.first;
          bloc
            ..add(const CheckoutPhoneChosen(_phone))
            ..add(const CheckoutConfirmTapped());
        },
        skip: 2,
        expect: () => [
          unTimed(CheckoutLoad.offline)
              .copyWith(outcome: _outcome(CheckoutOutcome.offline)),
        ],
        verify: (_) => verifyNever(() => mockGetOptions(any())),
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
        freeDelivery: null,
        balance: balance,
        points: null,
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
        stubCity();
        stub(_pickup, ApiSuccess(pickupOptions));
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

        test('should ask no times when only a price changed', () async {
          // Arrange
          final bloc = await opened();

          // Act
          await answered(bloc, priceAnswer);

          // Assert
          expect(bloc.state.times, CheckoutLoad.ready);
          expect(bloc.state.options, cityOptions);
          verify(() => mockGetOptions(any())).called(1);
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
          await added(bloc, CheckoutPlaceChanged(place: _work, area: _area()));

          // Assert
          expect(bloc.state.bill, FullBill(preview: priceAnswer.preview));
          verifyNever(() => mockPreviewCart(any()));
        });

        test('should wait for the cart bill of another area', () async {
          // Arrange
          stub(_delivery('village-d'), ApiSuccess(villageOptions));
          final bloc = await opened();
          await answered(bloc, priceAnswer);

          // Act
          await added(
            bloc,
            const CheckoutPlaceChanged(place: _far, area: null),
          );

          // Assert
          expect(bloc.state.bill, isNull);
          expect(bloc.state.pricing, CheckoutLoad.loading);
          expect(bloc.state.outcome, isNull);
        });

        test('should show the cart bill of another area once the cart priced '
            'it', () async {
          // Arrange
          stub(_delivery('village-d'), ApiSuccess(villageOptions));
          final bloc = await opened();
          await answered(bloc, priceAnswer);
          await added(
            bloc,
            const CheckoutPlaceChanged(place: _far, area: null),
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
        for (final (name, time, payment, answer, fresh, lossDraft) in [
          (
            'as soon as possible ended',
            null,
            null,
            changed(designPreview(total: 403), time: TimeLostReason.asapEnded),
            _options(asap: const AsapEnded()),
            _draft(
              time: const NoTime(lost: TimeLostReason.asapEnded),
              phone: _phone,
            ),
          ),
          (
            'the slot is gone',
            SlotChoice(slot10),
            null,
            changed(designPreview(total: 403), time: TimeLostReason.slotGone),
            cityOptionsLater,
            _draft(
              time: const NoTime(lost: TimeLostReason.slotGone),
              phone: _phone,
            ),
          ),
          (
            'the area closed',
            null,
            null,
            changed(
              designPreview(
                total: 378,
                deliveryFee: null,
                delivery: const DeliveryClosed(areaId: 'city-a'),
              ),
            ),
            _options(
              place: PlaceState.closed,
              asap: const AsapClosed(opensAt: null),
            ),
            _draft(phone: _phone),
          ),
          (
            'the fee is told by phone now',
            null,
            PaymentMethod.vodafoneCash,
            changed(
              designPreview(
                total: 378,
                deliveryFee: null,
                delivery: const DeliveryByPhone(areaId: 'city-a'),
              ),
              transferOff: TransferLostReason.byPhone,
            ),
            _options(
              place: PlaceState.byPhone,
              asap: const AsapOk(minutes: null),
            ),
            _draft(phone: _phone),
          ),
          (
            'the transfer is lost',
            null,
            PaymentMethod.instapay,
            changed(
              designPreview(total: 403),
              transferOff: TransferLostReason.methodOff,
            ),
            _options(),
            _draft(phone: _phone),
          ),
        ]) {
          test('should take the loss at once and hide the times when '
              '$name', () async {
            // Arrange
            stubSlow(_delivery('city-a', fresh: true));
            final bloc = await opened(time: time, payment: payment);

            // Act
            await answered(bloc, answer);

            // Assert
            expect(bloc.state.draft, lossDraft);
            expect(bloc.state.options, isNull);
            expect(bloc.state.times, CheckoutLoad.loading);
            expect(bloc.state.bill, FullBill(preview: answer.preview));
            expect(bloc.state.changes, isNotEmpty);
          });

          test('should ask the server once for the times when $name', () async {
            // Arrange
            stub(_delivery('city-a', fresh: true), ApiSuccess(fresh));
            final bloc = await opened(time: time, payment: payment);

            // Act
            await answered(bloc, answer);

            // Assert
            expect(bloc.state.options, fresh);
            expect(bloc.state.times, CheckoutLoad.ready);
            expect(bloc.state.draft, settleDraft(lossDraft, fresh));
            expect(bloc.state.draft.payment, PaymentMethod.cash);
            verify(() => mockGetOptions(_delivery('city-a', fresh: true)))
                .called(1);
          });
        }

        test('should show the times box and keep the alerts when the fresh '
            'times failed', () async {
          // Arrange
          stub(
            _delivery('city-a', fresh: true),
            const ApiFailure(NetworkFailure()),
          );
          final bloc = await opened();

          // Act
          await answered(
            bloc,
            changed(designPreview(total: 403), time: TimeLostReason.asapEnded),
          );

          // Assert
          expect(bloc.state.times, CheckoutLoad.offline);
          expect(bloc.state.options, isNull);
          expect(bloc.state.changes, const [
            TimeLost(TimeLostReason.asapEnded),
          ]);
        });

        test('should ask the server again on retry after the fresh times '
            'failed', () async {
          // Arrange
          stub(
            _delivery('city-a', fresh: true),
            const ApiFailure(NetworkFailure()),
          );
          final bloc = await opened();
          await answered(
            bloc,
            changed(designPreview(total: 403), time: TimeLostReason.asapEnded),
          );
          final ended = _options(asap: const AsapEnded());
          stub(_delivery('city-a', fresh: true), ApiSuccess(ended));

          // Act
          await added(bloc, const CheckoutRetried());

          // Assert
          expect(bloc.state.options, ended);
          expect(bloc.state.changes, isNotEmpty);
          verify(() => mockGetOptions(_delivery('city-a', fresh: true)))
              .called(2);
        });

        test('should take the kept times again once a fresh answer '
            'came', () async {
          // Arrange
          stub(
            _delivery('city-a', fresh: true),
            ApiSuccess(_options(asap: const AsapEnded())),
          );
          final bloc = await opened();
          await answered(
            bloc,
            changed(designPreview(total: 403), time: TimeLostReason.asapEnded),
          );

          // Act
          await added(bloc, const CheckoutTimesAsked());

          // Assert
          verify(() => mockGetOptions(_delivery('city-a'))).called(2);
          verify(() => mockGetOptions(_delivery('city-a', fresh: true)))
              .called(1);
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
          stub(_delivery('city-a', fresh: true), ApiSuccess(_options()));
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

        test('should keep the alerts on a tap while the times load', () async {
          // Arrange
          stubSlow(_delivery('city-a', fresh: true));
          final bloc = await opened();
          await answered(
            bloc,
            changed(designPreview(total: 403), time: TimeLostReason.asapEnded),
          );

          // Act
          await added(bloc, const CheckoutConfirmTapped());

          // Assert
          expect(bloc.state.changes, isNotEmpty);
          expect(bloc.state.outcome, isNull);
        });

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
          await added(bloc, CheckoutPlaceChanged(place: _work, area: _area()));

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
        final answer = stubSlow(_delivery('city-a'));
        bloc.add(started());
        await bloc.stream.first;
        await bloc.close();
        answer.complete(ApiSuccess(cityOptions));
      },
      expect: () => [_loading(_draft(time: _fresh))],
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
      bloc.add(
        started(
          method: CheckoutMethod.pickup,
          cartBill: _view(_cart1, bill: _deliveryBill),
        ),
      );
      await bloc.stream.firstWhere(
        (s) => s.pricing == CheckoutLoad.ready && s.options != null,
      );
    }

    blocTest<CheckoutBloc, CheckoutState>(
      'should price the pickup bill again and show its new total when it is '
      'outdated on pickup',
      setUp: () {
        stub(_pickup, ApiSuccess(pickupOptions));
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
      setUp: stubCity,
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
        stubCity();
        stub(_pickup, ApiSuccess(pickupOptions));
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
        stubCity();
        stub(_pickup, ApiSuccess(pickupOptions));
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
        _loading(_draft()).copyWith(
          cart: _cart1,
          bill: null,
          pricing: CheckoutLoad.loading,
          outcome: _outcome(CheckoutOutcome.retryCartBill),
        ),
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
      final state = _ready(_draft(), _options(place: PlaceState.byPhone));

      // Assert
      expect(state.block, ConfirmBlock.noPhone);
      expect(state.transferBlock, TransferLostReason.byPhone);
    });

    for (final (name, time) in [
      ('as soon as possible', const AsapChoice()),
      ('the first slot', SlotChoice(slot10)),
      ('the last slot', SlotChoice(slot12)),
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
