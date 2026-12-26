import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/api_result.dart';
import '../../../../core/result/live_source.dart';
import '../../../address/domain/entities/delivery_area.dart';
import '../../../menu/domain/entities/menu.dart';
import '../../../menu/domain/usecases/watch_menu.dart';
import '../../domain/entities/bill_rules.dart';
import '../../domain/entities/cart.dart';
import '../../domain/entities/cart_preview.dart';
import '../../domain/usecases/load_bill_rules.dart';
import '../../domain/usecases/preview_cart.dart';
import '../../domain/utils/local_bill.dart';
import '../../domain/utils/price_lines.dart';

part 'cart_page_event.dart';
part 'cart_page_state.dart';

typedef _Request = ({String uid, Cart cart, bool useBalance, String? areaId});

/// Where the last check that the cart wants from the server stands.
enum _Check {
  none,

  /// Until the area of the account and its kept rules are known.
  waiting,
  running,

  /// No connection or no answer: asked again when the connection is back.
  failed,
}

/// The bill of the cart, whose lines come from the global `CartBloc`. It lives
/// as long as the app.
///
/// The bill is worked out here, at once, with every change of the cart, the
/// live menu, the area, the free delivery, the switch and the rules (B2). The
/// server is asked in two cases only: the page opens on something it did not
/// answer yet (P1), and a new code (P3). Its answer brings the rules the phone
/// cannot know. They are used on the cart as it is then, so a change does not
/// throw a running answer away (B7).
class CartPageBloc extends Bloc<CartPageEvent, CartPageState> {
  CartPageBloc(
    this._previewCart,
    this._loadBillRules,
    WatchMenu watchMenu, {
    this._clock = DateTime.now,
  }) : super(const CartPageState()) {
    // Concurrent: an event never waits for the answer another one asked for.
    on<CartPageEvent>(_onEvent);
    _menuSubscription = watchMenu().listen(
      (result) => add(_CartMenuReceived(result)),
    );
  }

  final PreviewCart _previewCart;
  final LoadBillRules _loadBillRules;
  final DateTime Function() _clock;

  late final StreamSubscription<ApiResult<Menu>> _menuSubscription;
  final _menu = LiveSource<Menu>();

  /// Null when there is no offer, or while the config is not known.
  int? _freeDeliveryMinOrder;

  bool _online = true;

  /// The account the state is about.
  String? _uid;

  /// The last area received: it can come before [_uid] is its account. Null is
  /// "not known yet", a null `areaId` is "no area".
  CartPageAreaChanged? _area;

  /// [_area], unless it came early for the next account.
  CartPageAreaChanged? get _ownArea => _area?.uid == _uid ? _area : null;

  /// Null until the first answer the account ever had.
  BillRules? _rules;

  /// Whether the answer kept on the phone for the account was read.
  bool _areRulesRead = false;

  /// The answer kept from an earlier run of the app, until the first bill that
  /// comes with it here. [_lastDelivery] starts from it.
  PricedCart? _kept;

  _Check _check = _Check.none;

  /// A visit asked for the check, so it is wanted also with no code.
  bool _isVisitCheck = false;

  /// What the server was asked last, answered or not. The next visit asks when
  /// it is not the same. Null when that visit has to ask anyway.
  _Request? _asked;

  /// Grows with every call.
  int _seq = 0;

  /// The call [_rules] came from. An older answer does not replace them.
  int _rulesSeq = 0;

  /// The last answer, for while the live area is not here.
  ({_Request request, CartPreview preview})? _answer;

  /// The delivery of the last bill, to tell a changed fee.
  CartDelivery? _lastDelivery;

  Future<void> _onEvent(
    CartPageEvent event,
    Emitter<CartPageState> emit,
  ) async {
    switch (event) {
      case CartPageOpened(:final uid, :final cart, :final online):
        final from = _enter(uid);
        _online = online;
        if (_asked == null ||
            _check == _Check.failed ||
            _asked != _requestOf(cart, from.useBalance)) {
          _isVisitCheck = true;
          _want(cart, from.useBalance);
        }
        await _update(emit, from, cart: cart);
      case CartPageCartChanged(:final uid, :final cart):
        final from = _enter(uid);
        _followAcceptedPrices(from, cart);
        final code = cart.promoCode;
        if (code != null && code != from.cart.promoCode) {
          _forgetRefusal(code);
          if (!_isKnown(code)) _want(cart, from.useBalance);
        }
        await _update(emit, from, cart: cart);
      case CartPageAccountChanged(:final uid):
        // [CartPageOpened] can come first with the new account.
        if (uid != _uid) await _update(emit, _enter(uid));
      case CartPageAreaChanged(:final uid):
        _area = event;
        if (uid == _uid) await _update(emit, state);
      case CartPageFreeDeliveryChanged(:final minOrder):
        _freeDeliveryMinOrder = minOrder;
        await _update(emit, state);
      case CartBalanceToggled(:final useBalance):
        await _update(emit, state, useBalance: useBalance);
      case CartPageOnlineChanged(:final online):
        _online = online;
        if (online && _check == _Check.failed) _check = _Check.waiting;
        // The answer of a running call is still used if it comes.
        if (!online && _check == _Check.running) _check = _Check.failed;
        await _update(emit, state);
      case CartPageRetried():
        final code = state.cart.promoCode;
        if (code != null) _forgetRefusal(code);
        if (_asked == null) _isVisitCheck = true;
        if (_asked == null || _check == _Check.failed || !_isKnown(code)) {
          _want(state.cart, state.useBalance);
        }
        await _update(emit, state);
      case CartFeeChangeSeen():
        emit(state._withoutFeeChange());
      case CartBillOutdated():
        _asked = null;
      case CartRulesReceived(:final uid, :final answer):
        if (uid != _uid) return;
        _takeRules(BillRules.fromAnswer(answer), isNewest: true);
        _rulesSeq = _seq;
        await _update(emit, state);
      case _CartMenuReceived(:final result):
        _menu.take(result);
        await _update(emit, state);
      case _CartAccountEntered(:final uid):
        final kept = switch (await _loadBillRules(uid)) {
          ApiSuccess(:final data) => data,
          ApiFailure() => null,
        };
        if (emit.isDone || uid != _uid) return;
        _areRulesRead = true;
        _kept = kept;
        if (kept != null) _rules ??= BillRules.fromAnswer(kept.preview);
        await _update(emit, state);
    }
  }

  /// Moves to the account [uid], with nothing of the last one but an area that
  /// came early for it. Gives the state to go on from.
  CartPageState _enter(String? uid) {
    if (uid == _uid) return state;
    _uid = uid;
    if (_area?.uid != uid) _area = null;
    _rules = null;
    _areRulesRead = false;
    _kept = null;
    _check = _Check.none;
    _isVisitCheck = false;
    _asked = null;
    _answer = null;
    _lastDelivery = null;
    if (uid != null) add(_CartAccountEntered(uid));
    return const CartPageState();
  }

  /// [_update] asks the server, now or once it can. Not twice for the same.
  void _want(Cart cart, bool useBalance) {
    if (_check == _Check.running && _asked == _requestOf(cart, useBalance)) {
      return;
    }
    _check = _Check.waiting;
  }

  /// The one way to a new state: [from] with the changes, its bills worked out
  /// again. Then asks the server when a check is wanted and can be made.
  /// [answer] is the bill the server just gave for this very state.
  Future<void> _update(
    Emitter<CartPageState> emit,
    CartPageState from, {
    Cart? cart,
    bool? useBalance,
    CartPreview? answer,
  }) async {
    final nextCart = cart ?? from.cart;
    final withBalance = useBalance ?? from.useBalance;
    if (_uid == null || nextCart.isEmpty) {
      _leaveNothingToPrice();
      emit(
        CartPageState(
          cart: nextCart,
          hasRules: _rules != null,
          useBalance: withBalance,
        ),
      );
      return;
    }

    if (_check != _Check.running &&
        !_isVisitCheck &&
        _isKnown(nextCart.promoCode)) {
      _check = _Check.none;
    }
    final canAsk = _check == _Check.waiting && _online && _areRulesRead;
    final request = canAsk ? _requestOf(nextCart, withBalance) : null;
    if (request != null) _check = _Check.running;
    if (_check == _Check.waiting && !_online) _check = _Check.failed;

    final (:bill, :pickupBill) = _billsOf(nextCart, withBalance, answer);
    if (bill != null) _startFromKept(nextCart, withBalance);
    final feeChange = bill == null
        ? from.feeChange
        : _feeChangeTo(bill.delivery, from.feeChange);
    if (bill != null) _lastDelivery = bill.delivery;
    emit(
      CartPageState(
        cart: nextCart,
        bill: bill,
        pickupBill: pickupBill,
        codeCheck: _codeCheckOf(nextCart.promoCode),
        isChecking: _check == _Check.waiting || _check == _Check.running,
        hasRules: _rules != null,
        useBalance: withBalance,
        feeChange: feeChange,
      ),
    );
    if (request != null) await _ask(request, emit);
  }

  /// The next cart is a new one, also when it has the same lines: an order may
  /// have emptied this one.
  void _leaveNothingToPrice() {
    _asked = null;
    _answer = null;
    _lastDelivery = null;
    _isVisitCheck = false;
    if (_check != _Check.running) _check = _Check.none;
  }

  Future<void> _ask(_Request request, Emitter<CartPageState> emit) async {
    final seq = ++_seq;
    _asked = request;
    final result = await _previewCart(request);
    if (emit.isDone || request.uid != _uid) return;
    final isLastCall = seq == _seq;
    switch (result) {
      case ApiSuccess(:final data):
        final isNewest = seq > _rulesSeq;
        _takeRules(BillRules.fromAnswer(data), isNewest: isNewest);
        if (isNewest) {
          _rulesSeq = seq;
          _answer = (request: request, preview: data);
        }
        if (isLastCall) {
          _isVisitCheck = false;
          if (_check == _Check.running) _check = _Check.none;
        }
        final isCurrent = request == _requestOf(state.cart, state.useBalance);
        await _update(emit, state, answer: isNewest && isCurrent ? data : null);
      case ApiFailure():
        if (!isLastCall || _check != _Check.running) return;
        _check = _Check.failed;
        await _update(emit, state);
    }
  }

  /// Null with nothing to price, or while the area is not known.
  _Request? _requestOf(Cart cart, bool useBalance) {
    final uid = _uid;
    final area = _ownArea;
    if (uid == null || area == null || cart.isEmpty) return null;
    return (uid: uid, cart: cart, useBalance: useBalance, areaId: area.areaId);
  }

  ({CartPreview? bill, CartPreview pickupBill}) _billsOf(
    Cart cart,
    bool useBalance,
    CartPreview? answer,
  ) {
    final now = _clock();
    final lines = priceLines(cart, _menu.value, now);
    CartPreview billTo(({String areaId, DeliveryArea? area})? delivery) =>
        localBill(
          lines: lines,
          promoCode: cart.promoCode,
          rules: _rules,
          useBalance: useBalance,
          freeDeliveryMinOrder: _freeDeliveryMinOrder,
          delivery: delivery,
          now: now,
        );
    return (
      bill:
          answer ??
          switch (_ownArea) {
            null => null,
            CartPageAreaChanged(isPending: true) => _answerOf(cart, useBalance),
            CartPageAreaChanged(:final areaId?, :final area) => billTo((
              areaId: areaId,
              area: area,
            )),
            CartPageAreaChanged() => billTo(null),
          },
      pickupBill: billTo(null),
    );
  }

  /// The last answer, null when it is not about [cart] as it is now.
  CartPreview? _answerOf(Cart cart, bool useBalance) => switch (_answer) {
    (:final request, :final preview)
        when request == _requestOf(cart, useBalance) =>
      preview,
    _ => null,
  };

  /// Whether the server said something about [code] that is still kept.
  bool _isKnown(String? code) => code == null || _rules?.code?.code == code;

  CodeCheck _codeCheckOf(String? code) => _isKnown(code)
      ? CodeCheck.none
      : switch (_check) {
          _Check.none => CodeCheck.none,
          _Check.waiting || _Check.running => CodeCheck.checking,
          _Check.failed => CodeCheck.failed,
        };

  /// A code that was refused, or ended since, and is put on the cart again is
  /// a new one: it is asked about again (B6).
  void _forgetRefusal(String code) {
    final rules = _rules;
    if (rules == null || !_isKnown(code)) return;
    final isRefused = switch (rules.code) {
      RefusedCode() => true,
      GoodCode(:final rule) => !_clock().isBefore(rule.endsAt),
      null => false,
    };
    if (!isRefused) return;
    _rules = BillRules(balance: rules.balance, earn: rules.earn, code: null);
  }

  /// Keeps the balance and the rate of the newest answer. What another answer
  /// said about the code of the cart stays when that one says nothing of it.
  void _takeRules(BillRules rules, {required bool isNewest}) {
    final kept = _rules;
    final (newer, older) = isNewest ? (rules, kept) : (kept ?? rules, rules);
    final codes = [?newer.code, ?older?.code];
    _rules = BillRules(
      balance: newer.balance,
      earn: newer.earn,
      code:
          codes.where((c) => c.code == state.cart.promoCode).firstOrNull ??
          codes.firstOrNull,
    );
  }

  /// When [cart] is the one the server was asked about with the live prices of
  /// the bill, and nothing else: the customer accepted them by leaving the
  /// page, so the next visit has nothing new to ask.
  void _followAcceptedPrices(CartPageState from, Cart cart) {
    final asked = _asked;
    if (asked == null || asked.cart != from.cart) return;
    final prices = from.itemsBill?.changedPrices ?? const {};
    if (from.cart.withPrices(prices) != cart) return;
    _asked = (
      uid: asked.uid,
      cart: cart,
      useBalance: asked.useBalance,
      areaId: asked.areaId,
    );
  }

  /// The customer knows the fee of the kept answer when it is about the same
  /// cart, switch and area as the first bill: a fee that changed between two
  /// runs of the app is told too.
  void _startFromKept(Cart cart, bool useBalance) {
    final kept = _kept;
    if (kept == null) return;
    _kept = null;
    if (kept.cart == cart &&
        kept.useBalance == useBalance &&
        kept.areaId == _ownArea?.areaId) {
      _lastDelivery = kept.preview.delivery;
    }
  }

  /// The change from the last bill to [delivery], or from the fee before
  /// [unseen]. Null when the customer has no fee to pay, or the last bill had
  /// none.
  CartFeeChange? _feeChangeTo(CartDelivery? delivery, CartFeeChange? unseen) {
    if (delivery is! DeliveryPriced || delivery.isFree) return null;
    final from =
        unseen?.from ??
        switch (_lastDelivery) {
          DeliveryPriced(:final fee) => fee,
          DeliveryByPhone() ||
          DeliveryClosed() ||
          DeliveryAreaMissing() ||
          null => null,
        };
    if (from == null || from == delivery.fee) return null;
    return (from: from, to: delivery.fee);
  }

  @override
  Future<void> close() async {
    await _menuSubscription.cancel();
    return super.close();
  }
}
