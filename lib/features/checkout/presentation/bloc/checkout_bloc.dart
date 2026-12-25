import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/api_result.dart';
import '../../../address/domain/entities/delivery_area.dart';
import '../../../address/domain/entities/delivery_place.dart';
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
import '../../domain/usecases/get_checkout_options.dart';
import '../../domain/utils/draft_rules.dart';
import '../../domain/utils/order_changes.dart';

part 'checkout_event.dart';
part 'checkout_state.dart';

/// The method and area the times are asked for. A pickup has no area.
typedef _TimesRequest = ({CheckoutMethod method, String? areaId});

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
/// change the state at once; the times and the pickup bill are loaded by two
/// private events, each with its own `restartable` handler, so an older
/// answer never reaches the state and one load never ends the other.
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
/// pricing, with the [CheckoutState.changes] it brings (Z12, Z16). After a
/// change of the time, the area or the transfer the times are read again
/// from the server before the page offers any (Z17).
class CheckoutBloc extends Bloc<CheckoutEvent, CheckoutState> {
  CheckoutBloc(
    this._getCheckoutOptions,
    this._previewCart,
    this._loadLastBill,
    this._getAccountPhone,
  ) : super(const CheckoutState()) {
    on<CheckoutStarted>(_onStarted);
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
    on<_CheckoutTimesLoad>(_onTimesLoad, transformer: restartable());
    on<_CheckoutBillLoad>(_onBillLoad, transformer: restartable());
    on<_CheckoutPhoneLoad>(_onPhoneLoad, transformer: restartable());
  }

  final GetCheckoutOptions _getCheckoutOptions;
  final PreviewCart _previewCart;
  final LoadLastBill _loadLastBill;
  final GetAccountPhone _getAccountPhone;

  bool _online = true;

  /// The account of the page, null before it started.
  String? _uid;

  /// What the cart's bloc last said, kept while on pickup for the way back.
  CartBillView _cartBill = _noCartBill;

  /// The pickup bill the server gave, with what it priced. Used again for the
  /// same cart and balance choice, never for another.
  ({_BillRequest request, FullBill bill})? _pickupBill;

  /// The live area of the place, as the page last said it. Null while it is
  /// not known.
  DeliveryArea? _area;

  /// The live area changed while on pickup: the kept delivery answer is about
  /// the area as it was (Q2), so the way back asks the server.
  bool _isDeliveryStale = false;

  /// The bill on the screen is the one of the last `changed` answer (Z16).
  /// It stays until the cart, the area or the method changes, or the cart
  /// sends a newer priced bill.
  bool _holdsAnswerBill = false;

  /// The cart's bill is older than the last `changed` answer: on delivery it
  /// is not shown until the cart says something newer.
  bool _isCartBillOutdated = false;

  /// The times of this method and area must come from the server, not from
  /// the kept answer: a `changed` answer said that the time, the area or the
  /// transfer moved (Z17). Null once a fresh answer came.
  _TimesRequest? _freshTimes;

  /// The method and area the times of [draft] are about.
  _TimesRequest _requestOf(CheckoutDraft draft) => (
    method: draft.method,
    areaId: switch (draft.method) {
      CheckoutMethod.delivery => draft.place.areaId,
      CheckoutMethod.pickup => null,
    },
  );

  void _onStarted(CheckoutStarted event, Emitter<CheckoutState> emit) {
    _online = event.online;
    _area = event.area;
    _uid = event.uid;
    _cartBill = event.cartBill;
    _askTimes(
      emit,
      from: _withBill(event.method),
      draft: CheckoutDraft(
        method: event.method,
        place: event.place,
        time: const NoTime(lost: null),
        phone: null,
        payment: PaymentMethod.cash,
      ),
      loud: true,
      fresh: false,
    );
    add(_CheckoutPhoneLoad(event.uid));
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

  /// The address, time and payment stay in the draft (Q12): the answer of the
  /// other method settles them. Pickup needs no address: its mark goes (Q10).
  ///
  /// The bill and the alerts of a `changed` answer go (Z16). The cart's bill
  /// that is older than the answer is not shown: the cart is asked to price
  /// again through [CheckoutOutcome.retryCartBill].
  void _onMethodChosen(
    CheckoutMethodChosen event,
    Emitter<CheckoutState> emit,
  ) {
    if (event.method == state.draft.method) return;
    final fresh = event.method == CheckoutMethod.delivery && _isDeliveryStale;
    _isDeliveryStale = false;
    _holdsAnswerBill = false;
    final asksCart =
        event.method == CheckoutMethod.delivery && _isCartBillOutdated;
    _askTimes(
      emit,
      from: _withBill(event.method).copyWith(
        isAddressMissing: switch (event.method) {
          CheckoutMethod.delivery => null,
          CheckoutMethod.pickup => false,
        },
        changes: const [],
        outcome: asksCart ? _nextOutcome(CheckoutOutcome.retryCartBill) : null,
      ),
      draft: state.draft.copyWith(method: event.method),
      loud: true,
      fresh: fresh,
    );
  }

  /// Another area is asked for. The same area whose live state changed
  /// (opened, closed, another fee or minutes) is asked again quietly, from
  /// the server: the kept answer is about the area as it was. Another
  /// address in the same area asks nothing. Any place while on pickup asks
  /// nothing either: a changed live area is remembered for the way back.
  /// A saved address takes the missing mark off; an area alone does not
  /// (Q10).
  ///
  /// Another place takes the alerts of a `changed` answer away (Z16). Its
  /// bill stays for another address in the same area: the bill is the
  /// area's. Another area shows the cart's bill, which the cart prices for
  /// that area by itself.
  void _onPlaceChanged(
    CheckoutPlaceChanged event,
    Emitter<CheckoutState> emit,
  ) {
    final areaBefore = _area;
    _area = event.area;
    final draft = state.draft.copyWith(place: event.place);
    final isAreaChanged = areaBefore != null && event.area != areaBefore;
    final isRequestChanged = _requestOf(draft) != _requestOf(state.draft);
    var base = state;
    if (isRequestChanged && _holdsAnswerBill) {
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
    if (isRequestChanged) {
      _askTimes(emit, from: from, draft: draft, loud: true, fresh: false);
    } else if (draft.method == CheckoutMethod.pickup) {
      if (isAreaChanged) _isDeliveryStale = true;
      emit(from.copyWith(draft: draft));
    } else if (isAreaChanged) {
      _askTimes(emit, from: from, draft: draft, loud: false, fresh: true);
    } else {
      emit(from.copyWith(draft: draft));
    }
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
    _askTimes(emit, draft: state.draft, loud: false, fresh: false);
  }

  void _onRetried(CheckoutRetried event, Emitter<CheckoutState> emit) {
    _askMissing(emit);
  }

  /// Asks again for what is not here: the times, loud while they are not
  /// here and else as quiet as [CheckoutTimesAsked], and a pickup bill that
  /// got no answer (Q26).
  void _askMissing(Emitter<CheckoutState> emit) {
    _askTimes(
      emit,
      from: _isPickupBillMissing ? _withBill(CheckoutMethod.pickup) : state,
      draft: state.draft,
      loud: state.times != CheckoutLoad.ready,
      fresh: false,
    );
  }

  /// Does the first thing that is missing (Q27), in the order of
  /// [confirmBlockOf]. Nothing while an answer is on its way (Q24), and
  /// nothing for a block the button does not take a tap for. Times or a
  /// bill that got no answer are asked again: the bloc asks for the times
  /// and the pickup bill and says how it went, the delivery bill is the
  /// cart's and goes through the page. An answer that arrives confirms
  /// nothing by itself: the customer taps again on the total they see. An
  /// answer that ends after the customer moved to another method or area is
  /// about a request that is gone: nothing is told.
  Future<void> _onConfirmTapped(
    CheckoutConfirmTapped event,
    Emitter<CheckoutState> emit,
  ) async {
    if (state.isBusy) return;
    final block = state.block;
    // The alerts of a `changed` answer go with the next tap (Z16). A block
    // that takes no tap keeps them.
    if (block != ConfirmBlock.allOut &&
        block != ConfirmBlock.byPhoneClosed &&
        state.changes.isNotEmpty) {
      emit(state.copyWith(changes: const []));
    }
    switch (block) {
      case ConfirmBlock.allOut || ConfirmBlock.byPhoneClosed:
        return;
      case ConfirmBlock.noAddress:
        _emitOutcome(emit, CheckoutOutcome.addressMissing, markAddress: true);
        return;
      case ConfirmBlock.areaClosedOrGone:
        _emitOutcome(emit, CheckoutOutcome.choosePlace);
        return;
      case ConfirmBlock.noTime:
        _emitOutcome(emit, CheckoutOutcome.chooseTime);
        return;
      case ConfirmBlock.noPhone:
        _emitOutcome(emit, CheckoutOutcome.addPhone);
        return;
      case null:
        break;
    }
    if (state.times == CheckoutLoad.ready && _isBillReady) {
      _emitOutcome(emit, CheckoutOutcome.confirmed);
      return;
    }
    if (state.times == CheckoutLoad.ready &&
        state.draft.method == CheckoutMethod.delivery) {
      _emitOutcome(emit, CheckoutOutcome.retryCartBill);
      return;
    }
    final request = _requestOf(state.draft);
    _askMissing(emit);
    final settled = state.isBusy
        ? await stream.firstWhere((s) => !s.isBusy, orElse: () => state)
        : state;
    if (emit.isDone || _requestOf(state.draft) != request) return;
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

  /// How the bloc's own ask went: the times, and the bill on pickup. The
  /// cart's bill on delivery is not the bloc's to tell. A pickup bill that
  /// is still not the server's after the ask failed too: a tap always ends
  /// with an answer.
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
  /// once; after a change of the time, the area or the transfer the times
  /// are asked from the server, and nothing is offered until they come
  /// (Z17).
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
    final from = state.copyWith(
      bill: FullBill(preview: answer.preview),
      pricing: CheckoutLoad.ready,
      changes: changes,
      sentPayment: event.request.payment,
    );
    if (!changes.any(_movesTimes)) {
      emit(from.copyWith(draft: draft));
      return;
    }
    _freshTimes = _requestOf(draft);
    _askTimes(emit, from: from, draft: draft, loud: true, fresh: true);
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

  /// The time, the area or the transfer moved: the times shown may offer a
  /// choice that is gone (Z17).
  static bool _movesTimes(OrderChange change) => switch (change) {
    AreaClosedNow() ||
    AreaGone() ||
    FeeByPhoneNow() ||
    TimeLost() ||
    TransferLost() => true,
    PriceChanged() ||
    LineOut() ||
    MealPartOut() ||
    LineGone() ||
    FeeChanged() ||
    CodeLost() ||
    DiscountChanged() ||
    BalanceChanged() => false,
  };

  /// Back online asks by itself, only for what is missing (Q25).
  void _onOnlineChanged(
    CheckoutOnlineChanged event,
    Emitter<CheckoutState> emit,
  ) {
    _online = event.online;
    if (!event.online) return;
    final from = _isPickupBillMissing
        ? _withBill(CheckoutMethod.pickup)
        : state;
    if (state.times != CheckoutLoad.ready) {
      _askTimes(emit, from: from, draft: state.draft, loud: true, fresh: false);
    } else if (from != state) {
      emit(from);
    }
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

  /// Moves [from] (the state, unless the bill part changed too) to [draft]
  /// and asks for its times, in one state. A [loud] ask drops the times shown
  /// and shows the loading (another method or area, Q3); a quiet one keeps
  /// them until the answer (Q4). Known offline → no call: the times shown
  /// stay, and `offline` is shown where there are none.
  void _askTimes(
    Emitter<CheckoutState> emit, {
    CheckoutState? from,
    required CheckoutDraft draft,
    required bool loud,
    required bool fresh,
  }) {
    final base = from ?? state;
    if (!_online) {
      emit(
        loud
            ? base.copyWith(
                draft: draft,
                options: null,
                times: CheckoutLoad.offline,
              )
            : base.copyWith(
                draft: draft,
                times: base.options == null ? CheckoutLoad.offline : null,
              ),
      );
      return;
    }
    emit(
      loud
          ? base.copyWith(
              draft: draft,
              options: null,
              times: CheckoutLoad.loading,
            )
          : base.copyWith(draft: draft),
    );
    final request = _requestOf(draft);
    add(_CheckoutTimesLoad(request, fresh: fresh || request == _freshTimes));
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
  /// answer for another request than the current one is dropped too.
  Future<void> _onTimesLoad(
    _CheckoutTimesLoad event,
    Emitter<CheckoutState> emit,
  ) async {
    final result = await _getCheckoutOptions((
      method: event.request.method,
      areaId: event.request.areaId,
      fresh: event.fresh,
    ));
    // A fresh answer replaces the kept one: the next ask can take it.
    if (result is ApiSuccess && event.fresh && event.request == _freshTimes) {
      _freshTimes = null;
    }
    if (emit.isDone || event.request != _requestOf(state.draft)) return;
    switch (result) {
      case ApiSuccess(:final data):
        emit(
          state.copyWith(
            draft: settleDraft(state.draft, data),
            options: data,
            times: CheckoutLoad.ready,
          ),
        );
      // A quiet ask that fails changes nothing (Q4).
      case ApiFailure() when state.options != null:
        return;
      case ApiFailure(failure: NetworkFailure()):
        emit(state.copyWith(times: CheckoutLoad.offline));
      case ApiFailure():
        emit(state.copyWith(times: CheckoutLoad.failed));
    }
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
