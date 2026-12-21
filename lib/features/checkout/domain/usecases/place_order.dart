import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/usecase/usecase.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/checkout/domain/entities/order_request.dart';
import 'package:hika_app/features/checkout/domain/entities/place_order_result.dart';
import 'package:hika_app/features/checkout/domain/entities/sent_order.dart';
import 'package:hika_app/features/checkout/domain/repositories/checkout_repository.dart';
import 'package:hika_app/features/checkout/domain/repositories/sent_order_repository.dart';

/// Sends the order: first the id and the cart are kept on the phone, so the
/// next open knows what to ask about (U1), then the request goes out. The
/// kept order is not touched after any answer: after [OrderPlaced] the
/// cart is emptied first, then `ForgetSentOrder` runs (U2).
class PlaceOrder
    implements
        UseCase<
          PlaceOrderResult,
          ({String uid, OrderRequest request, Cart cart})
        > {
  PlaceOrder(this._checkoutRepository, this._sentOrderRepository);

  final CheckoutRepository _checkoutRepository;
  final SentOrderRepository _sentOrderRepository;

  @override
  Future<ApiResult<PlaceOrderResult>> call(
    ({String uid, OrderRequest request, Cart cart}) params,
  ) async {
    // It cannot be written → the order is sent all the same (U1).
    await _sentOrderRepository.save(
      params.uid,
      SentOrder(id: params.request.id, cart: params.cart),
    );
    return _checkoutRepository.place(params.request);
  }
}
