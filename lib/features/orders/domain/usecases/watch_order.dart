import '../../../../core/result/api_result.dart';
import '../entities/order.dart';
import '../repositories/orders_repository.dart';

/// Emits the order with the given id, then every change.
class WatchOrder {
  WatchOrder(this._repository);

  final OrdersRepository _repository;

  Stream<ApiResult<Order>> call(String id) => _repository.watchOrder(id);
}
