import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/api_result.dart';
import '../../domain/entities/cart.dart';
import '../../domain/entities/cart_bill.dart';
import '../../domain/entities/cart_line.dart';
import '../../domain/entities/cart_preview.dart';
import '../../domain/usecases/load_last_bill.dart';
import '../../domain/usecases/preview_cart.dart';

part 'cart_page_event.dart';
part 'cart_page_state.dart';

typedef _PricingRequest = ({
  String uid,
  Cart cart,
  bool useBalance,
  String? areaId,
});

/// The bill of the cart, whose lines come from the global `CartBloc`. It lives
/// as long as the app: a change made from any page is priced in the background,
/// so the cart opens on a ready bill.
class CartPageBloc extends Bloc<CartPageEvent, CartPageState> {
  CartPageBloc(
    this._previewCart,
    this._loadLastBill, {
    this._debounce = const Duration(milliseconds: 400),
  }) : super(const CartPageState()) {
    // One handler for all of them: a new event always ends the pricing that
    // runs, so an older answer never reaches the state. An event with nothing
    // new is dropped before that, so it ends nothing.
    on<CartPricingEvent>(
      _onPricingEvent,
      transformer: (events, mapper) => restartable<CartPricingEvent>()(
        events.where((event) => !_isCovered(event)),
        mapper,
      ),
    );
    on<CartCheckoutTapped>(_onCheckoutTapped, transformer: droppable());
  }

  final PreviewCart _previewCart;
  final LoadLastBill _loadLastBill;

  /// How long a cart change waits for the next one before it is priced. A
  /// change of the code does not wait.
  final Duration _debounce;

  /// The account the state is about.
  String? _uid;
  bool _online = true;

  /// Whether the state already is, or will be, what [event] asks for.
  bool _isCovered(CartPricingEvent event) => switch (event) {
    CartPageOpened(:final uid, :final cart, :final online) =>
      state.pricing == CartPricing.pricing &&
          uid == _uid &&
          cart == state.cart &&
          online == _online,
    // [CartPageOpened] can come first with the new account.
    CartPageAccountChanged(:final uid) => uid == _uid,
    CartPageCartChanged() ||
    CartBalanceToggled() ||
    CartPageOnlineChanged() ||
    CartPageRetried() => false,
  };

  Future<void> _onPricingEvent(
    CartPricingEvent event,
    Emitter<CartPageState> emit,
  ) async {
    switch (event) {
      case CartPageOpened(:final uid, :final cart, :final online):
        _online = online;
        final request = _begin(uid, cart, emit);
        if (request == null) return;
        if (online && state.bill == null) await _showSavedBill(request, emit);
        await _price(request, emit);
      case CartPageCartChanged(:final uid, :final cart):
        final sameCode = cart.promoCode == state.cart.promoCode;
        final request = _begin(uid, cart, emit);
        if (request == null) return;
        if (_online && sameCode) await Future<void>.delayed(_debounce);
        await _price(request, emit);
      case CartBalanceToggled(:final useBalance):
        final request = _begin(_uid, state.cart, emit, useBalance: useBalance);
        if (request != null) await _price(request, emit);
      case CartPageAccountChanged(:final uid):
        _uid = uid;
        emit(const CartPageState());
      case CartPageOnlineChanged(:final online):
        _online = online;
        if (!online && state.pricing == CartPricing.offline) return;
        await _priceAgain(emit);
      case CartPageRetried():
        await _priceAgain(emit);
    }
  }

  /// Answers the tap at once when the pricing is done, else leaves it pending
  /// for the pricing handler to answer.
  void _onCheckoutTapped(
    CartCheckoutTapped event,
    Emitter<CartPageState> emit,
  ) {
    if (state.checkoutPending || state.nothingToOrder) return;
    switch (state.pricing) {
      case CartPricing.idle:
        return;
      case CartPricing.ready || CartPricing.failed:
        emit(_answerTap(state));
      case CartPricing.pricing:
        emit(state.copyWith(checkoutPending: true));
      case CartPricing.offline:
        emit(state.copyWith(checkoutPending: true));
        add(const CartPageRetried());
    }
  }

  /// Ends the checkout tap on [priced], a state whose pricing is done. There is
  /// no outcome when nothing can be ordered: the page shows the reason.
  CartPageState _answerTap(CartPageState priced) => priced.copyWith(
    checkoutPending: false,
    outcome: priced.nothingToOrder
        ? null
        : (
            result: priced.pricing == CartPricing.offline
                ? CheckoutResult.offline
                : CheckoutResult.open,
            seq: (priced.outcome?.seq ?? 0) + 1,
          ),
  );

  /// Prices the same cart again, unless its bill is already the server's. Also
  /// takes over a pricing that the event has just ended.
  Future<void> _priceAgain(Emitter<CartPageState> emit) async {
    if (state.pricing case CartPricing.idle || CartPricing.ready) return;
    final request = _begin(_uid, state.cart, emit);
    if (request != null) await _price(request, emit);
  }

  /// Moves the state to [cart] and [useBalance] at once. Null when there is
  /// nothing to price. Without [useBalance] the switch stays as it is for the
  /// same account, and is off for another one. The bill and a pending checkout
  /// tap stay only for the same cart, switch position and account.
  _PricingRequest? _begin(
    String? uid,
    Cart cart,
    Emitter<CartPageState> emit, {
    bool? useBalance,
  }) {
    final sameAccount = uid == _uid;
    _uid = uid;
    final withBalance = useBalance ?? (sameAccount && state.useBalance);
    if (uid == null || cart.isEmpty) {
      emit(
        CartPageState(
          cart: cart,
          outcome: state.outcome,
          useBalance: withBalance,
        ),
      );
      return null;
    }
    final request = (
      uid: uid,
      cart: cart,
      useBalance: withBalance,
      areaId: null,
    );
    final bill = state.bill;
    final sameRequest =
        sameAccount && cart == state.cart && withBalance == state.useBalance;
    if (bill is FullBill && sameRequest) {
      emit(_withBill(CartPricing.pricing, request, bill));
    } else {
      // With no bill to drop, the next state can be equal to this one: it
      // would not be emitted, and the answer of the last account would stay.
      if (!sameAccount && bill == null && state.answer != null) {
        emit(CartPageState(outcome: state.outcome));
      }
      emit(
        CartPageState(
          cart: cart,
          pricing: CartPricing.pricing,
          statuses: sameAccount ? _keptStatuses(cart) : const {},
          strip: sameAccount ? state.strip : const NoStrip(),
          checkoutPending: sameRequest && state.checkoutPending,
          outcome: state.outcome,
          useBalance: withBalance,
          answer: sameAccount ? state.answer : null,
        ),
      );
    }
    return request;
  }

  /// The statuses of the lines that are still in [cart]. A price change goes
  /// too once the line has the new price.
  Map<String, LineStatus> _keptStatuses(Cart cart) => {
    for (final CartLine(:key, :unitPrice) in cart.lines)
      if (state.statuses[key] case final status?
          when status is! LinePriceChanged || status.oldUnitPrice == unitPrice)
        key: status,
  };

  /// Shows the bill kept from the last visit while the server is asked. The
  /// items total alone is not shown, only the lines it leaves out.
  Future<void> _showSavedBill(
    _PricingRequest request,
    Emitter<CartPageState> emit,
  ) async {
    final bill = await _lastBill(request);
    if (emit.isDone) return;
    switch (bill) {
      case FullBill():
        emit(_withBill(CartPricing.pricing, request, bill));
      case LocalBill(:final unavailable):
        emit(
          CartPageState(
            cart: request.cart,
            pricing: CartPricing.pricing,
            statuses: unavailable,
            strip: state.strip,
            checkoutPending: state.checkoutPending,
            outcome: state.outcome,
            useBalance: request.useBalance,
            answer: state.answer,
          ),
        );
      case null:
        break;
    }
  }

  Future<void> _price(
    _PricingRequest request,
    Emitter<CartPageState> emit,
  ) async {
    if (emit.isDone) return;
    if (!_online) {
      await _fallBack(CartPricing.offline, request, emit);
      return;
    }
    final result = await _previewCart(request);
    if (emit.isDone) return;
    switch (result) {
      case ApiSuccess(:final data):
        emit(_withBill(CartPricing.ready, request, FullBill(preview: data)));
      case ApiFailure(failure: NetworkFailure()):
        await _fallBack(CartPricing.offline, request, emit);
      case ApiFailure():
        await _fallBack(CartPricing.failed, request, emit);
    }
  }

  /// Ends the pricing without an answer, on the last bill known.
  Future<void> _fallBack(
    CartPricing pricing,
    _PricingRequest request,
    Emitter<CartPageState> emit,
  ) async {
    // A bill already shown is a full one of this request.
    final bill = state.bill ?? await _lastBill(request);
    if (emit.isDone) return;
    emit(_withBill(pricing, request, bill));
  }

  /// Null never happens in practice: [LoadLastBill] always has a bill.
  Future<CartBill?> _lastBill(_PricingRequest request) async =>
      switch (await _loadLastBill(request)) {
        ApiSuccess(:final data) => data,
        ApiFailure() => null,
      };

  /// The statuses always come from the bill, so the lines and the totals say
  /// the same thing. Answers the pending checkout tap once the pricing is done.
  CartPageState _withBill(
    CartPricing pricing,
    _PricingRequest request,
    CartBill? bill,
  ) {
    final next = CartPageState(
      cart: request.cart,
      pricing: pricing,
      bill: bill,
      statuses: switch (bill) {
        FullBill(:final preview) => preview.lines,
        LocalBill(:final unavailable) => unavailable,
        null => state.statuses,
      },
      strip: switch (bill) {
        FullBill(:final preview) => preview.footerStrip,
        LocalBill() || null => const NoStrip(),
      },
      checkoutPending: state.checkoutPending,
      outcome: state.outcome,
      useBalance: request.useBalance,
      answer: switch (bill) {
        FullBill(:final preview) => (
          cart: request.cart,
          useBalance: request.useBalance,
          code: preview.code,
          balance: preview.balance,
        ),
        LocalBill() || null => state.answer,
      },
    );
    return next.checkoutPending && pricing != CartPricing.pricing
        ? _answerTap(next)
        : next;
  }
}
