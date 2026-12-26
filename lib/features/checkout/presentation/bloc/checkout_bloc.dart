import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/api_result.dart';
import '../../../address/domain/entities/delivery_area.dart';
import '../../../address/domain/entities/delivery_place.dart';
import '../../../app_config/domain/entities/app_config.dart';
import '../../../auth/domain/usecases/get_account_phone.dart';
import '../../../cart/domain/entities/cart.dart';
import '../../../cart/domain/entities/cart_bill.dart';
import '../../../cart/domain/entities/cart_line.dart';
import '../../../cart/domain/entities/cart_preview.dart';
import '../../../cart/domain/usecases/load_last_bill.dart';
import '../../../cart/domain/usecases/preview_cart.dart';
import '../../../orders/domain/entities/order_payment.dart';
import '../../domain/entities/checkout_draft.dart';
import '../../domain/entities/checkout_options.dart';
import '../../domain/entities/order_change.dart';
import '../../domain/entities/order_request.dart';
import '../../domain/entities/place_order_result.dart';
import '../../domain/utils/checkout_times.dart';
import '../../domain/utils/draft_rules.dart';
import '../../domain/utils/order_changes.dart';

part 'checkout_event.dart';
part 'checkout_state.dart';

/// The cart and balance choice the pickup bill is asked for. Always with no
/// area.
typedef _BillRequest = ({String uid, Cart cart, bool useBalance});

/// What the cart's bloc says before the page started: nothing yet.
const CartBillView _noCartBill = (
  cart: Cart.empty,
  useBalance: false,
  bill: null,
  load: CheckoutLoad.loading,
);

/// The checkout page: what can be chosen and what is chosen. The choices
/// change the state at once, with the times worked out for that moment from
/// the config and the live area, with no server (plan 11 P5, P7). Nothing
/// works them out by a timer: the page asks (B11). The pickup bill is loaded
/// by a private event with a `restartable` handler, so an older answer never
/// reaches the state.
///
/// It never reads the other blocs: the page sends what they say. On delivery
/// the bill is the cart's, as it comes (Q32); only pickup is priced here,
/// once per cart and balance choice (Q31).
///
/// The account phone is read once at the start and is the phone of the
/// order until the customer chooses another (Q20, Q21). A tap on the button
/// does the first thing that is missing (Q27): its answer is the [outcome]
/// the page listens to.
///
/// A `changed` answer of `placeOrder` puts its bill on the screen with no
/// pricing, with the [CheckoutState.changes] it brings (Z12, Z16). A time the
/// server refused hides the times until the page read the config again: the
/// restaurant can be closed by hand, and the page never offers the same time
/// before it knows (Z17, B12).
class CheckoutBloc extends Bloc<CheckoutEvent, CheckoutState> {
  CheckoutBloc(
    this._previewCart,
    this._loadLastBill,
    this._getAccountPhone, {
    this._clock = DateTime.now,
  }) : super(const CheckoutState()) {
    on<CheckoutStarted>(_onStarted);
    on<CheckoutConfigAsked>(_onConfigAsked);
    on<CheckoutConfigChanged>(_onConfigChanged);
    on<CheckoutCartBillChanged>(_onCartBillChanged);
    on<CheckoutMethodChosen>(_onMethodChosen);
    on<CheckoutPlaceChanged>(_onPlaceChanged);
    on<CheckoutTimeChosen>(_onTimeChosen);
    on<CheckoutPaymentChosen>(_onPaymentChosen);
    on<CheckoutPhoneChosen>(_onPhoneChosen);
    on<CheckoutPhoneAsked>(_onPhoneAsked);
    on<CheckoutSlotWithoutPlace>(_onSlotWithoutPlace);
    on<CheckoutTimesAsked>(_onTimesAsked);
    on<CheckoutRetried>(_onRetried);
    on<CheckoutOnlineChanged>(_onOnlineChanged);
    on<CheckoutConfirmTapped>(_onConfirmTapped, transformer: droppable());
    on<CheckoutAnswerReceived>(_onAnswerReceived);
    on<CheckoutBillOutdated>(_onBillOutdated);
    on<_CheckoutBillLoad>(_onBillLoad, transformer: restartable());
    on<_CheckoutPhoneLoad>(_onPhoneLoad, transformer: restartable());
  }

  final PreviewCart _previewCart;
  final LoadLastBill _loadLastBill;
  final GetAccountPhone _getAccountPhone;
  final DateTime Function() _clock;

  bool _online = true;

  /// The account of the page, null before it started.
  String? _uid;

  /// What the cart's bloc last said, kept while on pickup for the way back.
  CartBillView _cartBill = _noCartBill;

  /// The pickup bill the server gave, with what it priced. Used again for the
  /// same cart and balance choice, never for another.
  ({_BillRequest request, FullBill bill})? _pickupBill;

  /// The config of the app, null while it is not here or could not be read.
  AppConfig? _config;

  /// The config is on its way: the first one, or a new one after the server
  /// refused a time (B12) or a retry (B13). No times are shown until it came.
  bool _isConfigPending = true;

  /// The live area of the place, as the page last said it.
  CheckoutArea _area = (area: null, isPending: false);

  /// The bill on the screen is the one of the last `changed` answer (Z16).
  /// It stays until the cart, the area or the method changes, or the cart
  /// sends a newer priced bill.
  bool _holdsAnswerBill = false;

  /// The cart's bill is older than the last `changed` answer: on delivery it
  /// is not shown until the cart says something newer.
  bool _isCartBillOutdated = false;

  void _onStarted(CheckoutStarted event, Emitter<CheckoutState> emit) {
    _online = event.online;
    _area = event.area;
    _uid = event.uid;
    _cartBill = event.cartBill;
    emit(
      _withTimes(
        _withBill(event.method),
        CheckoutDraft(
          method: event.method,
          place: event.place,
          time: const NoTime(lost: null),
          phone: null,
          payment: PaymentMethod.cash,
        ),
      ),
    );
    add(_CheckoutPhoneLoad(event.uid));
  }

  void _onConfigAsked(CheckoutConfigAsked event, Emitter<CheckoutState> emit) {
    _isConfigPending = true;
    emit(_withTimes(state, state.draft));
  }

  void _onConfigChanged(
    CheckoutConfigChanged event,
    Emitter<CheckoutState> emit,
  ) {
    _config = event.config;
    _isConfigPending = false;
    emit(_withTimes(state, state.draft));
  }

  /// On delivery the state follows it. On pickup it is only kept, unless the
  /// cart or the balance choice changed: the pickup bill is then asked again.
  ///
  /// After a `changed` answer anything new from the cart is newer than the
  /// answer: the cart priced again, or it changed. The bill of the answer
  /// stays on delivery until the cart changes or a newer priced bill comes
  /// (Z16). A changed cart takes the alerts away.
  void _onCartBillChanged(
    CheckoutCartBillChanged event,
    Emitter<CheckoutState> emit,
  ) {
    final before = _cartBill;
    final requestBefore = _billRequest();
    _cartBill = event.cartBill;
    final isNewer = event.cartBill != before;
    if (isNewer) _isCartBillOutdated = false;
    final isCartChanged =
        event.cartBill.cart != before.cart ||
        event.cartBill.useBalance != before.useBalance;
    switch (state.draft.method) {
      case CheckoutMethod.delivery:
        final isPriced =
            event.cartBill.load == CheckoutLoad.ready &&
            event.cartBill.bill is FullBill;
        if (_holdsAnswerBill && !isCartChanged && !(isNewer && isPriced)) {
          return;
        }
        _holdsAnswerBill = false;
        emit(
          _withBill(CheckoutMethod.delivery)
              .copyWith(changes: isCartChanged ? const [] : null),
        );
      case CheckoutMethod.pickup:
        if (_billRequest() != requestBefore) {
          _holdsAnswerBill = false;
          emit(_withBill(CheckoutMethod.pickup).copyWith(changes: const []));
        }
    }
  }

  /// The address, time and payment stay in the draft (Q12), settled on the
  /// times of the other method. Pickup needs no address: its mark goes (Q10).
  ///
  /// The bill and the alerts of a `changed` answer go (Z16). The cart's bill
  /// that is older than the answer is not shown: the cart is asked to price
  /// again through [CheckoutOutcome.retryCartBill].
  void _onMethodChosen(
    CheckoutMethodChosen event,
    Emitter<CheckoutState> emit,
  ) {
    if (event.method == state.draft.method) return;
    _holdsAnswerBill = false;
    final asksCart =
        event.method == CheckoutMethod.delivery && _isCartBillOutdated;
    emit(
      _withTimes(
        _withBill(event.method).copyWith(
          isAddressMissing: switch (event.method) {
            CheckoutMethod.delivery => null,
            CheckoutMethod.pickup => false,
          },
          changes: const [],
          outcome: asksCart
              ? _nextOutcome(CheckoutOutcome.retryCartBill)
              : null,
        ),
        state.draft.copyWith(method: event.method),
      ),
    );
  }

  /// The times follow the place and its live area (opened, closed, another
  /// fee or minutes). An area whose live data fails after it was here keeps
  /// the last one. A saved address takes the missing mark off; an area alone
  /// does not (Q10).
  ///
  /// Another place takes the alerts of a `changed` answer away (Z16). Its
  /// bill stays for another address in the same area: the bill is the
  /// area's. Another area shows the cart's bill, which the cart prices for
  /// that area by itself.
  void _onPlaceChanged(
    CheckoutPlaceChanged event,
    Emitter<CheckoutState> emit,
  ) {
    final isSameArea = event.place.areaId == state.draft.place.areaId;
    if (!isSameArea || !event.area.isPending) _area = event.area;
    var base = state;
    if (!isSameArea &&
        state.draft.method == CheckoutMethod.delivery &&
        _holdsAnswerBill) {
      _holdsAnswerBill = false;
      base = _withBill(CheckoutMethod.delivery);
    }
    if (event.place != state.draft.place) {
      base = base.copyWith(changes: const []);
    }
    final from = switch (event.place) {
      AddressPlace() => base.copyWith(isAddressMissing: false),
      NoPlace() || AreaPlace() => base,
    };
    emit(_withTimes(from, state.draft.copyWith(place: event.place)));
  }

  void _onTimeChosen(CheckoutTimeChosen event, Emitter<CheckoutState> emit) {
    emit(
      state.copyWith(draft: _settled(state.draft.copyWith(time: event.choice))),
    );
  }

  void _onPaymentChosen(
    CheckoutPaymentChosen event,
    Emitter<CheckoutState> emit,
  ) {
    emit(
      state.copyWith(
        draft: _settled(state.draft.copyWith(payment: event.method)),
      ),
    );
  }

  /// The sheet checked the phone: it is the phone of the order as it is.
  void _onPhoneChosen(CheckoutPhoneChosen event, Emitter<CheckoutState> emit) {
    emit(state.copyWith(draft: state.draft.copyWith(phone: event.phone)));
  }

  /// Nothing before the page started: there is no account to ask about.
  void _onPhoneAsked(CheckoutPhoneAsked event, Emitter<CheckoutState> emit) {
    switch (_uid) {
      case final uid?:
        emit(state.copyWith(accountPhone: const AccountPhonePending()));
        add(_CheckoutPhoneLoad(uid));
      case null:
        return;
    }
  }

  void _onSlotWithoutPlace(
    CheckoutSlotWithoutPlace event,
    Emitter<CheckoutState> emit,
  ) {
    emit(state.copyWith(isAddressMissing: true));
  }

  void _onTimesAsked(CheckoutTimesAsked event, Emitter<CheckoutState> emit) {
    emit(_withTimes(state, state.draft));
  }

  void _onRetried(CheckoutRetried event, Emitter<CheckoutState> emit) {
    _askPickupBill(emit);
  }

  /// Asks again for a pickup bill that got no answer (Q26).
  void _askPickupBill(Emitter<CheckoutState> emit) {
    if (_isPickupBillMissing) emit(_withBill(CheckoutMethod.pickup));
  }

  /// Does the first thing that is missing (Q27), in the order of
  /// [confirmBlockOf], with the times of this very moment (B11): a time that
  /// is lost at the tap is told by its alert, as after a `changed` answer.
  /// Nothing while an answer is on its way (Q24), and nothing when every item
  /// is out: the button goes to the cart. Times or a bill that are not here
  /// are asked again: the page reads the config, the bloc asks for the pickup
  /// bill, and the bloc says how both went; the delivery bill is the cart's
  /// and goes through the page. An answer that arrives confirms nothing by
  /// itself: the customer taps again on the total they see. An answer that
  /// ends after the customer moved to another method is about a request that
  /// is gone: nothing is told.
  Future<void> _onConfirmTapped(
    CheckoutConfirmTapped event,
    Emitter<CheckoutState> emit,
  ) async {
    if (state.isBusy) return;
    final timeBefore = state.draft.time;
    final current = _withTimes(state, state.draft);
    final block = current.block;
    // The alerts of a `changed` answer go with the next tap (Z16). A cart with
    // every item out keeps them.
    emit(
      block == ConfirmBlock.allOut
          ? current
          : current.copyWith(changes: const []),
    );
    switch (block) {
      case ConfirmBlock.allOut:
        return;
      case ConfirmBlock.noAddress:
        _emitOutcome(emit, CheckoutOutcome.addressMissing, markAddress: true);
        return;
      case ConfirmBlock.areaClosedOrGone:
        _emitOutcome(emit, CheckoutOutcome.choosePlace);
        return;
      case ConfirmBlock.noTime:
        _emitOutcome(
          emit,
          state.draft.time == timeBefore
              ? CheckoutOutcome.chooseTime
              : CheckoutOutcome.timeLost,
        );
        return;
      case ConfirmBlock.noPhone:
        _emitOutcome(emit, CheckoutOutcome.addPhone);
        return;
      case null:
        break;
    }
    if (state.times != CheckoutLoad.ready) {
      _isConfigPending = true;
      emit(
        _withTimes(
          state,
          state.draft,
        ).copyWith(outcome: _nextOutcome(CheckoutOutcome.retryTimes)),
      );
    } else if (_isBillReady) {
      _emitOutcome(emit, CheckoutOutcome.confirmed);
      return;
    } else if (state.draft.method == CheckoutMethod.delivery) {
      _emitOutcome(emit, CheckoutOutcome.retryCartBill);
      return;
    }
    final method = state.draft.method;
    _askPickupBill(emit);
    final settled = state.isBusy
        ? await stream.firstWhere((s) => !s.isBusy, orElse: () => state)
        : state;
    if (emit.isDone || state.draft.method != method) return;
    switch (_askedAgainOutcome(settled)) {
      case final kind?:
        _emitOutcome(emit, kind);
      case null:
        return;
    }
  }

  /// A full bill from the server is on the screen: the total the order goes
  /// out with. A [LocalBill] is a hint, never a total to confirm.
  bool get _isBillReady =>
      state.pricing == CheckoutLoad.ready && state.bill is FullBill;

  /// How the ask went: the times, and the bill on pickup. The cart's bill on
  /// delivery is not the bloc's to tell. A pickup bill that is still not the
  /// server's after the ask failed too: a tap always ends with an answer.
  CheckoutOutcome? _askedAgainOutcome(CheckoutState settled) {
    final isPickup = settled.draft.method == CheckoutMethod.pickup;
    final loads = [settled.times, if (isPickup) settled.pricing];
    if (loads.contains(CheckoutLoad.offline)) return CheckoutOutcome.offline;
    if (loads.contains(CheckoutLoad.failed)) return CheckoutOutcome.failed;
    if (isPickup && settled.bill is! FullBill) return CheckoutOutcome.failed;
    return null;
  }

  /// The same outcome twice is two states: [seq] grows with each tap.
  void _emitOutcome(
    Emitter<CheckoutState> emit,
    CheckoutOutcome kind, {
    bool markAddress = false,
  }) {
    emit(
      state.copyWith(
        outcome: _nextOutcome(kind),
        isAddressMissing: markAddress ? true : null,
      ),
    );
  }

  ({CheckoutOutcome kind, int seq}) _nextOutcome(CheckoutOutcome kind) =>
      (kind: kind, seq: (state.outcome?.seq ?? 0) + 1);

  /// The bill of [CheckoutAnswerReceived.answer] takes the place of the one
  /// of this method, with no pricing (Z16). The other method's bill is older
  /// than it: the kept pickup bill is priced again, the cart's bill waits for
  /// the cart to price again. A lost time or transfer leaves the draft at
  /// once. After a lost time nothing is offered until the page read the
  /// config again (Z17, B12): each answer waits for one
  /// [CheckoutConfigChanged].
  void _onAnswerReceived(
    CheckoutAnswerReceived event,
    Emitter<CheckoutState> emit,
  ) {
    final answer = event.answer;
    final changes = List<OrderChange>.unmodifiable(
      orderChangesOf(event.request, answer),
    );
    _holdsAnswerBill = true;
    _isCartBillOutdated = true;
    _pickupBill = null;
    _area = _areaAsTold(answer.preview.delivery);
    if (answer.time != null) _isConfigPending = true;
    final draft = state.draft.copyWith(
      time: switch (answer.time) {
        final reason? => NoTime(lost: reason),
        null => null,
      },
      payment: switch (answer.transferOff) {
        TransferLostReason() => PaymentMethod.cash,
        null => null,
      },
    );
    emit(
      _withTimes(
        state.copyWith(
          bill: FullBill(preview: answer.preview),
          pricing: CheckoutLoad.ready,
          changes: changes,
          sentPayment: event.request.payment,
        ),
        draft,
      ),
    );
  }

  /// The live area with what a `changed` answer says of it: the live data can
  /// come after the answer, and an area that closed, went or is by phone now
  /// is told at once (Z15).
  CheckoutArea _areaAsTold(CartDelivery? told) {
    final area = _area.area;
    if (area == null || told?.areaId != area.id) return _area;
    DeliveryArea changedTo({bool? isOpen, AreaFee? fee}) => DeliveryArea(
      id: area.id,
      name: area.name,
      group: area.group,
      fee: fee ?? area.fee,
      isOpen: isOpen ?? area.isOpen,
      center: area.center,
      limitKm: area.limitKm,
    );
    return (
      area: switch (told) {
        DeliveryAreaMissing() => null,
        DeliveryClosed() => changedTo(isOpen: false),
        DeliveryByPhone() => changedTo(fee: const FeeByPhone(minutes: null)),
        DeliveryPriced() || null => area,
      },
      isPending: false,
    );
  }

  /// No bill the page knows is the server's any more (08 X31): the kept
  /// pickup bill goes. On pickup the bill, and that of a `changed` answer, is
  /// priced again at once, and the cart's bill is older too: the way back to
  /// delivery asks the cart to price again. On delivery the bill is the
  /// cart's, which the page asks to price again.
  void _onBillOutdated(
    CheckoutBillOutdated event,
    Emitter<CheckoutState> emit,
  ) {
    _pickupBill = null;
    switch (state.draft.method) {
      case CheckoutMethod.delivery:
        return;
      case CheckoutMethod.pickup:
        _holdsAnswerBill = false;
        _isCartBillOutdated = true;
        emit(_withBill(CheckoutMethod.pickup));
    }
  }

  /// Back online asks by itself for a pickup bill that is missing (Q25). The
  /// times need no connection.
  void _onOnlineChanged(
    CheckoutOnlineChanged event,
    Emitter<CheckoutState> emit,
  ) {
    _online = event.online;
    if (event.online) _askPickupBill(emit);
  }

  /// The page is on pickup and its bill got no answer, or is ready with no
  /// bill from the server.
  bool get _isPickupBillMissing =>
      state.draft.method == CheckoutMethod.pickup &&
      switch (state.pricing) {
        CheckoutLoad.offline || CheckoutLoad.failed => true,
        CheckoutLoad.ready => state.bill is! FullBill,
        CheckoutLoad.loading => false,
      };

  /// [draft] settled on the options, when they are here.
  CheckoutDraft _settled(CheckoutDraft draft) => switch (state.options) {
    final options? => settleDraft(draft, options),
    null => draft,
  };

  /// [from] with [draft] and the times of this moment, the draft settled on
  /// them: always one state, so nothing shows a time that cannot be chosen.
  CheckoutState _withTimes(CheckoutState from, CheckoutDraft draft) {
    final (options, times) = _timesOf(draft);
    return from.copyWith(
      draft: options == null ? draft : settleDraft(draft, options),
      options: options,
      times: times,
    );
  }

  /// What can be chosen for [draft] now, or why there is nothing: the config
  /// or the area is still on its way, or the config could not be read or has
  /// no hours or pickup minutes (B13).
  (CheckoutOptions?, CheckoutLoad) _timesOf(CheckoutDraft draft) {
    if (_isConfigPending) return (null, CheckoutLoad.loading);
    final config = _config;
    if (config == null) return (null, CheckoutLoad.failed);
    if (draft.method == CheckoutMethod.delivery && _area.isPending) {
      return (null, CheckoutLoad.loading);
    }
    final options = checkoutOptionsOf(
      config: config,
      method: draft.method,
      delivery: switch (draft.place.areaId) {
        final areaId? => (areaId: areaId, area: _area.area),
        null => null,
      },
      now: _clock(),
    );
    return (
      options,
      options == null ? CheckoutLoad.failed : CheckoutLoad.ready,
    );
  }

  /// The pickup bill request of the moment, null when there is nothing to
  /// price: the cart is empty, or the page did not start.
  _BillRequest? _billRequest() => switch (_uid) {
    final uid? when !_cartBill.cart.isEmpty => (
      uid: uid,
      cart: _cartBill.cart,
      useBalance: _cartBill.useBalance,
    ),
    _ => null,
  };

  /// The state with the bill part of [method], for the caller to emit.
  /// Delivery, or nothing to price: the cart's bill as it comes (Q1, Q32),
  /// or the loading while the cart's bill is older than a `changed` answer.
  /// Pickup: the kept answer for this cart and balance choice, else the
  /// loading, and the bill is asked for. The load is only queued here: its
  /// handler runs after the caller's emit.
  CheckoutState _withBill(CheckoutMethod method) {
    final request = switch (method) {
      CheckoutMethod.delivery => null,
      CheckoutMethod.pickup => _billRequest(),
    };
    if (method == CheckoutMethod.delivery && _isCartBillOutdated) {
      return state.copyWith(
        cart: _cartBill.cart,
        bill: null,
        pricing: CheckoutLoad.loading,
      );
    }
    if (request == null) {
      return state.copyWith(
        cart: _cartBill.cart,
        bill: _cartBill.bill,
        pricing: _cartBill.load,
      );
    }
    if (_pickupBill case (request: final kept, :final bill)
        when kept == request) {
      return state.copyWith(
        cart: request.cart,
        bill: bill,
        pricing: CheckoutLoad.ready,
      );
    }
    add(_CheckoutBillLoad(request));
    return state.copyWith(
      cart: request.cart,
      bill: null,
      pricing: CheckoutLoad.loading,
    );
  }

  /// Ended by a newer load, so an older answer never reaches the state. An
  /// answer that is not for the pickup bill of the moment is dropped too:
  /// the page went back to delivery, or the cart changed. The server's
  /// answer is kept all the same, for the pickup it is about (P5).
  Future<void> _onBillLoad(
    _CheckoutBillLoad event,
    Emitter<CheckoutState> emit,
  ) async {
    final request = event.request;
    if (!_online) {
      await _fallBack(CheckoutLoad.offline, request, emit);
      return;
    }
    final result = await _previewCart((
      uid: request.uid,
      cart: request.cart,
      useBalance: request.useBalance,
      areaId: null,
    ));
    if (result case ApiSuccess(:final data)) {
      _pickupBill = (request: request, bill: FullBill(preview: data));
    }
    if (_isDropped(emit, request)) return;
    switch (result) {
      case ApiSuccess(:final data):
        emit(
          state.copyWith(
            cart: request.cart,
            bill: FullBill(preview: data),
            pricing: CheckoutLoad.ready,
          ),
        );
      case ApiFailure(failure: NetworkFailure()):
        await _fallBack(CheckoutLoad.offline, request, emit);
      case ApiFailure():
        await _fallBack(CheckoutLoad.failed, request, emit);
    }
  }

  /// Ends the pickup pricing without an answer, on the last bill known: the
  /// saved one when it is for this cart and balance choice, else the items
  /// total from the device (Q25, Q26).
  Future<void> _fallBack(
    CheckoutLoad pricing,
    _BillRequest request,
    Emitter<CheckoutState> emit,
  ) async {
    final bill = switch (await _loadLastBill((
      uid: request.uid,
      cart: request.cart,
      useBalance: request.useBalance,
      areaId: null,
    ))) {
      ApiSuccess(:final data) => data,
      ApiFailure() => null,
    };
    if (_isDropped(emit, request)) return;
    emit(state.copyWith(cart: request.cart, bill: bill, pricing: pricing));
  }

  bool _isDropped(Emitter<CheckoutState> emit, _BillRequest request) =>
      emit.isDone ||
      state.draft.method != CheckoutMethod.pickup ||
      request != _billRequest();

  /// The account phone is the phone of the order, unless the customer chose
  /// one before it arrived. No profile → [AccountPhoneNone]; any other
  /// failure → [AccountPhoneUnknown] (Q21).
  Future<void> _onPhoneLoad(
    _CheckoutPhoneLoad event,
    Emitter<CheckoutState> emit,
  ) async {
    final result = await _getAccountPhone(event.uid);
    if (emit.isDone) return;
    switch (result) {
      case ApiSuccess(:final data):
        emit(
          state.copyWith(
            accountPhone: AccountPhoneKnown(data),
            draft: switch (state.draft.phone) {
              null => state.draft.copyWith(phone: data),
              String() => null,
            },
          ),
        );
      case ApiFailure(failure: NotFoundFailure()):
        emit(state.copyWith(accountPhone: const AccountPhoneNone()));
      case ApiFailure():
        emit(state.copyWith(accountPhone: const AccountPhoneUnknown()));
    }
  }
}
