import '../../../../core/result/api_result.dart';
import '../entities/order.dart';

abstract interface class OrdersRepository {
  /// Emits the order with [id], then every later change.
  ///
  /// An order missing from the phone's copy while there is no connection is a
  /// `NetworkFailure`; one missing on the server a `NotFoundFailure`; a doc
  /// the app cannot read a `ServerFailure`.
  Stream<ApiResult<Order>> watchOrder(String id);

  /// Whether the order with [id] is on the server. Asks the server only, never
  /// the phone's copy: offline is a `NetworkFailure`, not «not there».
  Future<ApiResult<bool>> exists(String id);
}
