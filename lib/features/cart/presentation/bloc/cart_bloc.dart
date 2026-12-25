import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/api_result.dart';
import '../../domain/entities/cart.dart';
import '../../domain/entities/cart_line.dart';
import '../../domain/usecases/accept_line_prices.dart';
import '../../domain/usecases/add_to_cart.dart';
import '../../domain/usecases/change_line_qty.dart';
import '../../domain/usecases/clear_cart.dart';
import '../../domain/usecases/empty_cart.dart';
import '../../domain/usecases/load_cart.dart';
import '../../domain/usecases/replace_line.dart';
import '../../domain/usecases/restore_cart.dart';
import '../../domain/usecases/return_lines.dart';
import '../../domain/usecases/set_promo_code.dart';

part 'cart_event.dart';
part 'cart_state.dart';

/// The global cart of the signed-in account. Every event runs in order, so
/// an add sent right after an account change waits for that cart to load.
class CartBloc extends Bloc<CartEvent, CartState> {
  CartBloc(
    this._loadCart,
    this._addToCart,
    this._changeLineQty,
    this._setPromoCode,
    this._replaceLine,
    this._acceptLinePrices,
    this._clearCart,
    this._restoreCart,
    this._emptyCart,
    this._returnLines,
  ) : super(const CartState()) {
    on<CartEvent>(_onEvent, transformer: sequential());
  }

  final LoadCart _loadCart;
  final AddToCart _addToCart;
  final ChangeLineQty _changeLineQty;
  final SetPromoCode _setPromoCode;
  final ReplaceLine _replaceLine;
  final AcceptLinePrices _acceptLinePrices;
  final ClearCart _clearCart;
  final RestoreCart _restoreCart;
  final EmptyCart _emptyCart;
  final ReturnLines _returnLines;

  int _seq = 0;

  /// The lines of the last clear, for the undo. Empty when there is nothing to
  /// put back.
  List<CartLine> _clearedLines = const [];

  /// Any change of the cart or the account ends the undo.
  @override
  void onChange(Change<CartState> change) {
    super.onChange(change);
    final CartState(:uid, :cart) = change.currentState;
    if (change.nextState.uid != uid || change.nextState.cart != cart) {
      _clearedLines = const [];
    }
  }

  Future<void> _onEvent(CartEvent event, Emitter<CartState> emit) =>
      switch (event) {
        CartUserChanged(:final uid) => _changeUser(uid, emit),
        CartReloaded() => _reload(emit),
        CartLineAdded(:final line) => _add(line, emit),
        CartLineQtyChanged(:final key, :final qty) => _changeQty(
          key,
          qty,
          emit,
        ),
        CartLineReplaced(:final oldKey, :final line) => _replace(
          oldKey,
          line,
          emit,
        ),
        CartPricesAccepted(:final prices) => _acceptPrices(prices, emit),
        CartCleared() => _clear(emit),
        CartRestoreRequested() => _restore(emit),
        CartPromoCodeSet(:final code, :final announceReplaced) => _setPromo(
          code,
          announceReplaced,
          emit,
        ),
        CartOrdered(:final orderId) => _ordered(orderId, emit),
        CartOrderReturned() => _returned(event, emit),
      };

  Future<void> _changeUser(String? uid, Emitter<CartState> emit) async {
    if (uid == state.uid) return;
    if (uid == null) {
      emit(const CartState());
      return;
    }
    final result = await _loadCart(uid);
    emit(switch (result) {
      ApiSuccess(:final data) => CartState(uid: uid, cart: data),
      // The read failed: show empty, but never save over the unread cart.
      ApiFailure() => CartState(uid: uid, loadFailed: true),
    });
  }

  Future<void> _reload(Emitter<CartState> emit) async {
    final uid = state.uid;
    if (uid == null || !state.loadFailed) return;
    switch (await _loadCart(uid)) {
      case ApiSuccess(:final data):
        emit(CartState(uid: uid, cart: data));
      case ApiFailure():
        // Without its notice this state would equal the last one, and the
        // retry would show nothing.
        _saveFailed(emit);
    }
  }

  /// The cart a change for [uid] applies to: the one in the state, or the
  /// stored one read again when the last load failed. Null when it still
  /// cannot be read.
  Future<Cart?> _cartToChange(String uid) async {
    if (!state.loadFailed) return state.cart;
    return switch (await _loadCart(uid)) {
      ApiSuccess(:final data) => data,
      ApiFailure() => null,
    };
  }

  Future<void> _add(CartLine line, Emitter<CartState> emit) async {
    final uid = state.uid;
    final current = uid == null ? null : await _cartToChange(uid);
    if (uid == null || current == null) {
      _saveFailed(emit);
      return;
    }
    final result = await _addToCart((uid: uid, cart: current, line: line));
    switch (result) {
      case ApiSuccess(data: (:final cart, :final capped)):
        emit(
          CartState(
            uid: uid,
            cart: cart,
            // A plain add shows no message: the fly and the badge pulse say it.
            notice: capped ? CartCappedNotice(++_seq) : null,
          ),
        );
      case ApiFailure():
        _saveFailed(emit, current);
    }
  }

  Future<void> _changeQty(String key, int qty, Emitter<CartState> emit) async {
    final uid = state.uid;
    final current = uid == null ? null : await _cartToChange(uid);
    if (uid == null || current == null) {
      _saveFailed(emit);
      return;
    }
    final result = await _changeLineQty((
      uid: uid,
      cart: current,
      key: key,
      qty: qty,
    ));
    switch (result) {
      case ApiSuccess(:final data):
        emit(CartState(uid: uid, cart: data));
      case ApiFailure():
        _saveFailed(emit, current);
    }
  }

  Future<void> _replace(
    String oldKey,
    CartLine line,
    Emitter<CartState> emit,
  ) async {
    final uid = state.uid;
    final current = uid == null ? null : await _cartToChange(uid);
    if (uid == null || current == null) {
      _saveFailed(emit);
      return;
    }
    final result = await _replaceLine((
      uid: uid,
      cart: current,
      oldKey: oldKey,
      line: line,
    ));
    switch (result) {
      case ApiSuccess(data: (:final cart, :final merged, :final capped)):
        emit(
          CartState(
            uid: uid,
            cart: cart,
            // Merged and capped: only the merge is told, the stepper shows the
            // max.
            notice: switch ((merged, capped)) {
              (true, _) => CartMergedNotice(++_seq),
              (false, true) => CartCappedNotice(++_seq),
              (false, false) => null,
            },
          ),
        );
      case ApiFailure():
        _saveFailed(emit, current);
    }
  }

  Future<void> _acceptPrices(
    Map<String, int> prices,
    Emitter<CartState> emit,
  ) async {
    final uid = state.uid;
    final current = uid == null ? null : await _cartToChange(uid);
    if (uid == null || current == null) {
      _saveFailed(emit);
      return;
    }
    final result = await _acceptLinePrices((
      uid: uid,
      cart: current,
      prices: prices,
    ));
    switch (result) {
      case ApiSuccess(:final data):
        emit(CartState(uid: uid, cart: data));
      case ApiFailure():
        _saveFailed(emit, current);
    }
  }

  Future<void> _clear(Emitter<CartState> emit) async {
    final uid = state.uid;
    final current = uid == null ? null : await _cartToChange(uid);
    if (uid == null || current == null) {
      _saveFailed(emit);
      return;
    }
    // A second tap: nothing to clear, and the first clear can still be undone.
    if (current.isEmpty) {
      emit(CartState(uid: uid, cart: current));
      return;
    }
    final result = await _clearCart((uid: uid, cart: current));
    switch (result) {
      case ApiSuccess(:final data):
        emit(
          CartState(uid: uid, cart: data, notice: CartClearedNotice(++_seq)),
        );
        // After the emit: the cart change in it drops the lines kept before.
        _clearedLines = current.lines;
      case ApiFailure():
        _saveFailed(emit, current);
    }
  }

  Future<void> _restore(Emitter<CartState> emit) async {
    final uid = state.uid;
    if (uid == null || _clearedLines.isEmpty) return;
    final result = await _restoreCart((
      uid: uid,
      cart: state.cart,
      lines: _clearedLines,
    ));
    switch (result) {
      case ApiSuccess(:final data):
        emit(CartState(uid: uid, cart: data));
      case ApiFailure():
        _saveFailed(emit);
    }
  }

  Future<void> _setPromo(
    String? code,
    bool announceReplaced,
    Emitter<CartState> emit,
  ) async {
    final uid = state.uid;
    final current = uid == null ? null : await _cartToChange(uid);
    if (uid == null || current == null) {
      _saveFailed(emit);
      return;
    }
    final result = await _setPromoCode((uid: uid, cart: current, code: code));
    switch (result) {
      case ApiSuccess(:final data):
        // A first code or a cleared one shows no message: the ticket says it.
        final replaced =
            current.promoCode != null &&
            data.promoCode != null &&
            data.promoCode != current.promoCode;
        emit(
          CartState(
            uid: uid,
            cart: data,
            notice: replaced && announceReplaced
                ? CartPromoReplacedNotice(++_seq)
                : null,
          ),
        );
      case ApiFailure():
        _saveFailed(emit, current);
    }
  }

  /// Empties the whole cart, code included, with no undo (Z7). A failed save
  /// still shows it empty, with no notice: the next app start finds the order
  /// and empties it (Z10). The stored cart is the ordered one, so the next
  /// change may save over it without reading it.
  Future<void> _ordered(String orderId, Emitter<CartState> emit) async {
    final uid = state.uid;
    if (uid == null) return;
    _clearedLines = const [];
    final result = await _emptyCart(uid);
    emit(
      CartState(
        uid: uid,
        notice: switch (result) {
          ApiSuccess() => CartOrderedNotice(++_seq, orderId),
          ApiFailure() => null,
        },
      ),
    );
  }

  /// Puts the lines of a cancelled order back (X27, X28). Every end has its
  /// [CartReturnedNotice]; a cart that could not be read or saved stays as it
  /// was, or becomes the stored one read again.
  Future<void> _returned(
    CartOrderReturned event,
    Emitter<CartState> emit,
  ) async {
    final uid = state.uid;
    if (uid == null) return;
    final current = await _cartToChange(uid);
    if (current == null) {
      emit(
        CartState(
          uid: uid,
          cart: state.cart,
          loadFailed: state.loadFailed,
          notice: CartReturnedNotice(
            ++_seq,
            event.orderId,
            CartReturnResult.failed,
          ),
        ),
      );
      return;
    }
    final result = await _returnLines((
      uid: uid,
      cart: current,
      lines: event.lines,
      promoCode: event.promoCode,
      onlyIfEmpty: event.onlyIfEmpty,
    ));
    final (cart, outcome) = switch (result) {
      ApiSuccess(data: final Cart cart) => (cart, CartReturnResult.returned),
      ApiSuccess(data: null) => (current, CartReturnResult.cartBusy),
      ApiFailure() => (current, CartReturnResult.failed),
    };
    emit(
      CartState(
        uid: uid,
        cart: cart,
        notice: CartReturnedNotice(++_seq, event.orderId, outcome),
      ),
    );
  }

  /// Tells the user the change was not saved. The cart stays as it was, or
  /// becomes [current] when the change read the stored cart again.
  void _saveFailed(Emitter<CartState> emit, [Cart? current]) {
    emit(
      CartState(
        uid: state.uid,
        cart: current ?? state.cart,
        loadFailed: current == null && state.loadFailed,
        notice: CartSaveFailedNotice(++_seq),
      ),
    );
  }
}
