import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_options.dart';
import 'package:hika_app/features/checkout/domain/entities/order_request.dart';
import 'package:hika_app/features/checkout/domain/entities/place_order_result.dart';

abstract interface class CheckoutRepository {
  /// What is open for an order right now: the place, the times and the
  /// transfer methods. [areaId] is the chosen delivery area, null for a
  /// pickup or when there is no address yet.
  ///
  /// The last answer of a method and area is kept for 30 minutes, the length
  /// of one slot (06 Q31): asking again in that time gives it with no call.
  /// [fresh] asks the server now and keeps its answer instead.
  Future<ApiResult<CheckoutOptions>> options({
    required CheckoutMethod method,
    String? areaId,
    bool fresh = false,
  });

  /// The id of a new order, made on the phone. Nothing is written: ask for it
  /// once and send every try of the same order with it (U1, U2).
  String newOrderId();

  /// Sends [request] and tells what happened to it (05 § Error maps).
  ///
  /// Sure answers (U3): [OrderPlaced], [OrderChanged], [OrderRefused], and an
  /// [ApiFailure] for the errors that stop a call before it runs
  /// (`invalid-argument`, `unauthenticated`, `permission-denied`,
  /// `not-found`, `resource-exhausted`, a `failed-precondition` without a
  /// known reason): the order was surely not made. Everything else, no
  /// connection, a timeout, `internal`, an answer the app cannot read, is
  /// [OrderUnsure]: the order may be there, and the app must ask the server.
  Future<ApiResult<PlaceOrderResult>> place(OrderRequest request);
}
