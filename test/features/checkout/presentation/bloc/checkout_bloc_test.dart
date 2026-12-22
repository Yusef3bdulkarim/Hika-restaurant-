import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/delivery_place.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_options.dart';
import 'package:hika_app/features/checkout/domain/usecases/get_checkout_options.dart';
import 'package:hika_app/features/checkout/domain/utils/draft_rules.dart';
import 'package:hika_app/features/checkout/presentation/bloc/checkout_bloc.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';
import 'package:mocktail/mocktail.dart';

class _MockGetCheckoutOptions extends Mock implements GetCheckoutOptions {}

typedef _Params = ({CheckoutMethod method, String? areaId, bool fresh});

const _uid = 'u1';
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

_Params _delivery(String areaId, {bool fresh = false}) =>
    (method: CheckoutMethod.delivery, areaId: areaId, fresh: fresh);

const _Params _pickup = (
  method: CheckoutMethod.pickup,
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
TimeSlot _slot(int hour, {bool transfer = true}) => TimeSlot(
  start: DateTime.utc(2026, 12, 22, hour - 2),
  from: hour * 60,
  to: hour * 60 + 60,
  transfer: transfer,
);

CheckoutOptions _options({
  PlaceState place = PlaceState.ok,
  AsapState asap = const AsapOk(minutes: 45, transfer: true),
  List<TimeSlot> slots = const [],
  List<PaymentMethod> transfers = _bothTransfers,
}) => CheckoutOptions(
  place: place,
  asap: asap,
  days: [
    SlotDay(day: SlotDayKind.today, date: DateTime(2026, 12, 22), slots: slots),
  ],
  transfers: transfers,
);

CheckoutDraft _draft({
  CheckoutMethod method = CheckoutMethod.delivery,
  DeliveryPlace place = _home,
  TimeChoice time = const AsapChoice(),
  PaymentMethod payment = PaymentMethod.cash,
}) => CheckoutDraft(
  method: method,
  place: place,
  time: time,
  phone: null,
  payment: payment,
);

CheckoutState _loading(CheckoutDraft draft) => CheckoutState(draft: draft);

CheckoutState _ready(CheckoutDraft draft, CheckoutOptions options) =>
    CheckoutState(draft: draft, options: options, times: CheckoutLoad.ready);

CheckoutState _without(CheckoutDraft draft, CheckoutLoad times) =>
    CheckoutState(draft: draft, times: times);

void main() {
  late _MockGetCheckoutOptions mockGetOptions;

  final slot10 = _slot(10);
  final slot11 = _slot(11);
  final slot12NoTransfer = _slot(12, transfer: false);
  final cityOptions = _options(slots: [slot10, slot11, slot12NoTransfer]);
  final cityOptionsLater = _options(slots: [slot11, slot12NoTransfer]);
  final villageOptions = _options(slots: [slot11]);
  final otherVillageOptions = _options(slots: [slot12NoTransfer]);
  final pickupOptions = _options(
    asap: const AsapOk(minutes: 20, transfer: true),
    slots: [slot11],
  );
  final closedOptions = _options(
    asap: const AsapClosed(opensAt: 12 * 60),
    slots: [slot12NoTransfer],
  );

  setUpAll(() => registerFallbackValue(_pickup));

  setUp(() => mockGetOptions = _MockGetCheckoutOptions());

  CheckoutBloc buildBloc() => CheckoutBloc(mockGetOptions);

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
    bool online = true,
  }) => CheckoutStarted(
    uid: _uid,
    place: place,
    area: withArea ? _area() : null,
    method: method,
    cartBill: _cartBill,
    online: online,
  );

  void stubCity() => stub(_delivery('city-a'), ApiSuccess(cityOptions));

  /// Starts the page and waits for the first answer of the times.
  Future<void> startedAnswered(
    CheckoutBloc bloc, {
    DeliveryPlace place = _home,
    bool withArea = true,
    CheckoutMethod method = CheckoutMethod.delivery,
  }) async {
    bloc.add(started(place: place, withArea: withArea, method: method));
    await bloc.stream.firstWhere((s) => s.times != CheckoutLoad.loading);
  }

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
        'should choose the slot and keep the payment when it allows it',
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

      blocTest<CheckoutBloc, CheckoutState>(
        'should fall back to cash when the chosen slot has no transfer',
        setUp: stubCity,
        build: buildBloc,
        act: (bloc) async {
          await startedAnswered(bloc);
          bloc
            ..add(const CheckoutPaymentChosen(PaymentMethod.vodafoneCash))
            ..add(CheckoutTimeChosen(SlotChoice(slot12NoTransfer)));
        },
        skip: 3,
        expect: () => [
          _ready(_draft(time: SlotChoice(slot12NoTransfer)), cityOptions),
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
        'should fall back to cash by itself when the transfer is switched '
        'off',
        build: buildBloc,
        act: (bloc) async {
          stubCity();
          await startedAnswered(bloc);
          bloc.add(const CheckoutPaymentChosen(PaymentMethod.vodafoneCash));
          stub(
            _delivery('city-a'),
            ApiSuccess(_options(slots: [slot10], transfers: const [])),
          );
          bloc.add(const CheckoutTimesAsked());
        },
        skip: 3,
        expect: () => [
          _ready(_draft(), _options(slots: [slot10], transfers: const [])),
        ],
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
      final state = _ready(
        _draft(time: SlotChoice(slot12NoTransfer)),
        cityOptions,
      );

      // Assert
      expect(state.block, ConfirmBlock.noPhone);
      expect(state.transferBlock, TransferLostReason.time);
    });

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

    test('should not show the account phone when printed', () {
      // Arrange
      const phone = AccountPhoneKnown('01012345678');

      // Assert
      expect(phone.toString(), isNot(contains('0101')));
    });
  });
}
