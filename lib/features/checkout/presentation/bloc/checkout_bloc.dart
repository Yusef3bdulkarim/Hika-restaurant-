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
import '../../../cart/domain/entities/cart_line.dart';
import '../../../cart/domain/entities/cart_preview.dart';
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

/// What the cart's bloc says before the page started: nothing yet.
const CartBillView _noCartBill = (
  cart: Cart.empty,
  useBalance: false,
  bill: null,
  pickupBill: null,
);

/// The checkout page: what can be chosen and what is chosen. The choices
/// change the state at once, with the times worked out for that moment from
/// the config and the live area, with no server (plan 11 P5, P7). Nothing
/// works them out by a timer: the page asks (B11).
///
/// It never reads the other blocs: the page sends what they say. The bills are
/// the cart's, as they come: one for delivery and one for pickup (P6). Nothing
/// is priced here, and the button does not wait for a check of the cart.
///
/// The account phone is read once at the start and is the phone of the
/// order until the customer chooses another (Q20, Q21). A tap on the button
/// does the first thing that is missing (Q27): its answer is the [outcome]
/// the page listens to.
///
/// A `changed` answer of `placeOrder` puts its bill on the screen with the
/// [CheckoutState.changes] it brings (Z12, Z16, B10). A time the
/// server refused hides the times until the page read the config again: the
/// restaurant can be closed by hand, and the page never offers the same time
/// before it knows (Z17, B12).
class CheckoutBloc extends Bloc<CheckoutEvent, CheckoutState> {
  CheckoutBloc(this._getAccountPhone, {this._clock = DateTime.now})
    : super(const CheckoutState()) {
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
    on<CheckoutConfirmTapped>(_onConfirmTapped, transformer: droppable());
    on<CheckoutAnswerReceived>(_onAnswerReceived);
    on<CheckoutBillOutdated>(_onBillOutdated);
    on<_CheckoutPhoneLoad>(_onPhoneLoad, transformer: restartable());
  }

  final GetAccountPhone _getAccountPhone;
  final DateTime Function() _clock;

  /// The account of the page, null before it started.
  String? _uid;

  /// What the cart's bloc last said.
  CartBillView _cartBill = _noCartBill;

  /// The config of the app, null while it is not here or could not be read.
  AppConfig? _config;

  /// The config is on its way: the first one, or a new one after the server
  /// refused a time (B12) or a retry (B13). No times are shown until it came.
  bool _isConfigPending = true;

  /// The live area of the place, as the page last said it.
  CheckoutArea _area = (area: null, isPending: false);

  /// The bill on the screen is the one of the last `changed` answer. It stays
  /// until the cart, the balance choice, the area or the method changes (B10).
  bool _holdsAnswerBill = false;

  void _onStarted(CheckoutStarted event, Emitter<CheckoutState> emit) {
    _area = event.area;
    _uid = event.uid;
    _cartBill = event.cartBill;
    emit(
      _withTimes(
        _withCartBill(event.method),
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

  /// The state follows it, but for the bill of a `changed` answer: that one
  /// stays until the cart or the balance choice changes (B10). The change takes
  /// the alerts away too.
  void _onCartBillChanged(
    CheckoutCartBillChanged event,
    Emitter<CheckoutState> emit,
  ) {
    final before = _cartBill;
    _cartBill = event.cartBill;
    final isCartChanged =
        event.cartBill.cart != before.cart ||
        event.cartBill.useBalance != before.useBalance;
    if (_holdsAnswerBill && !isCartChanged) return;
    _holdsAnswerBill = false;
    emit(
      _withCartBill(state.draft.method)
          .copyWith(changes: isCartChanged ? const [] : null),
    );
  }

  /// The address, time and payment stay in the draft (Q12), settled on the
  /// times of the other method. Pickup needs no address: its mark goes (Q10).
  ///
  /// The bill of the other method comes in the same state. The bill and the
  /// alerts of a `changed` answer go (Z16).
  void _onMethodChosen(
    CheckoutMethodChosen event,
    Emitter<CheckoutState> emit,
  ) {
    if (event.method == state.draft.method) return;
    _holdsAnswerBill = false;
    emit(
      _withTimes(
        _withCartBill(event.method).copyWith(
          isAddressMissing: switch (event.method) {
            CheckoutMethod.delivery => null,
            CheckoutMethod.pickup => false,
          },
          changes: const [],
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
  /// area's. Another area, or live data that changed since the answer (a closed
  /// area that opened has a fee again), shows the cart's bill, which the cart
  /// works out for that area by itself.
  void _onPlaceChanged(
    CheckoutPlaceChanged event,
    Emitter<CheckoutState> emit,
  ) {
    final isSameArea = event.place.areaId == state.draft.place.areaId;
    final areaBefore = _area;
    if (!isSameArea || !event.area.isPending) _area = event.area;
    var base = state;
    if ((!isSameArea || _area != areaBefore) &&
        state.draft.method == CheckoutMethod.delivery &&
        _holdsAnswerBill) {
      _holdsAnswerBill = false;
      base = _withCartBill(CheckoutMethod.delivery);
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

  /// Does the first thing that is missing (Q27), in the order of
  /// [confirmBlockOf], with the times of this very moment (B11): a time that
  /// is lost at the tap is told by its alert, as after a `changed` answer.
  /// Nothing while the times or the bill are not here (Q24), nothing with an
  /// empty cart, and nothing when every item is out: the button goes to the
  /// cart. Times that cannot be worked out are asked for again: the page reads
  /// the config, and the bloc says how it went. Times that arrive confirm
  /// nothing by themselves: the customer taps again. When the customer moved to
  /// another method meanwhile, nothing is told.
  Future<void> _onConfirmTapped(
    CheckoutConfirmTapped event,
    Emitter<CheckoutState> emit,
  ) async {
    if (state.isBusy || state.cart.isEmpty) return;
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
    if (state.times == CheckoutLoad.ready) {
      _emitOutcome(emit, CheckoutOutcome.confirmed);
      return;
    }
    _isConfigPending = true;
    emit(
      _withTimes(
        state,
        state.draft,
      ).copyWith(outcome: _nextOutcome(CheckoutOutcome.retryTimes)),
    );
    final method = state.draft.method;
    final settled = await stream.firstWhere(
      (s) => s.times != CheckoutLoad.loading,
      orElse: () => state,
    );
    if (emit.isDone || state.draft.method != method) return;
    if (settled.times == CheckoutLoad.failed) {
      _emitOutcome(emit, CheckoutOutcome.failed);
    }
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

  /// The bill of [CheckoutAnswerReceived.answer] takes the place of the
  /// cart's (Z16). A lost time or transfer leaves the draft at once. After a
  /// lost time nothing is offered until the page read the config again (Z17,
  /// B12): each answer waits for one [CheckoutConfigChanged].
  ///
  /// An order that went with no code says nothing of the one of the cart,
  /// which gives nothing: the cart of the bill has none then, or the next tap
  /// would send it as one that was not checked.
  void _onAnswerReceived(
    CheckoutAnswerReceived event,
    Emitter<CheckoutState> emit,
  ) {
    final answer = event.answer;
    final changes = List<OrderChange>.unmodifiable(
      orderChangesOf(event.request, answer),
    );
    _holdsAnswerBill = true;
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
          cart: state.cart.withPromoCode(event.request.promoCode),
          bill: answer.preview,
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

  /// The bill of a `changed` answer is older than the server too (08 X31):
  /// the cart's takes its place, and follows what the server tells the cart.
  void _onBillOutdated(
    CheckoutBillOutdated event,
    Emitter<CheckoutState> emit,
  ) {
    if (!_holdsAnswerBill) return;
    _holdsAnswerBill = false;
    emit(_withCartBill(state.draft.method));
  }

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

  /// The state with the cart's bill for [method], for the caller to emit.
  CheckoutState _withCartBill(CheckoutMethod method) => state.copyWith(
    cart: _cartBill.cart,
    bill: switch (method) {
      CheckoutMethod.delivery => _cartBill.bill,
      CheckoutMethod.pickup => _cartBill.pickupBill,
    },
  );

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
