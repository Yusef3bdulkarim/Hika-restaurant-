import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/api_result.dart';
import '../../domain/entities/cart.dart';
import '../../domain/entities/cart_line.dart';
import '../../domain/usecases/add_to_cart.dart';
import '../../domain/usecases/change_line_qty.dart';
import '../../domain/usecases/load_cart.dart';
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
  ) : super(const CartState()) {
    on<CartEvent>(_onEvent, transformer: sequential());
  }

  final LoadCart _loadCart;
  final AddToCart _addToCart;
  final ChangeLineQty _changeLineQty;
  final SetPromoCode _setPromoCode;

  int _seq = 0;

  Future<void> _onEvent(CartEvent event, Emitter<CartState> emit) =>
      switch (event) {
        CartUserChanged(:final uid) => _changeUser(uid, emit),
        CartLineAdded(:final line) => _add(line, emit),
        CartLineQtyChanged(:final key, :final qty) => _changeQty(
          key,
          qty,
          emit,
        ),
        CartPromoCodeSet(:final code) => _setPromo(code, emit),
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
      // A bad stored cart was already removed: start empty, no message.
      ApiFailure() => CartState(uid: uid),
    });
  }

  Future<void> _add(CartLine line, Emitter<CartState> emit) async {
    final uid = state.uid;
    if (uid == null) {
      _saveFailed(emit);
      return;
    }
    final result = await _addToCart((uid: uid, cart: state.cart, line: line));
    switch (result) {
      case ApiSuccess(data: (:final cart, :final capped)):
        emit(
          CartState(
            uid: uid,
            cart: cart,
            notice: capped ? CartCappedNotice(++_seq) : CartAddedNotice(++_seq),
          ),
        );
      case ApiFailure():
        _saveFailed(emit);
    }
  }

  Future<void> _changeQty(String key, int qty, Emitter<CartState> emit) async {
    final uid = state.uid;
    if (uid == null) {
      _saveFailed(emit);
      return;
    }
    final result = await _changeLineQty((
      uid: uid,
      cart: state.cart,
      key: key,
      qty: qty,
    ));
    _emitSaved(uid, result, emit);
  }

  Future<void> _setPromo(String? code, Emitter<CartState> emit) async {
    final uid = state.uid;
    if (uid == null) {
      _saveFailed(emit);
      return;
    }
    final result = await _setPromoCode((
      uid: uid,
      cart: state.cart,
      code: code,
    ));
    _emitSaved(uid, result, emit);
  }

  void _emitSaved(String uid, ApiResult<Cart> result, Emitter<CartState> emit) {
    switch (result) {
      case ApiSuccess(:final data):
        emit(CartState(uid: uid, cart: data));
      case ApiFailure():
        _saveFailed(emit);
    }
  }

  /// Keeps the cart as it was and tells the user the change was not saved.
  void _saveFailed(Emitter<CartState> emit) {
    emit(
      CartState(
        uid: state.uid,
        cart: state.cart,
        notice: CartSaveFailedNotice(++_seq),
      ),
    );
  }
}
