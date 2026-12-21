import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/usecase/usecase.dart';
import 'package:hika_app/features/checkout/domain/entities/sent_order.dart';
import 'package:hika_app/features/checkout/domain/repositories/sent_order_repository.dart';
import 'package:hika_app/features/orders/domain/repositories/orders_repository.dart';

/// Whether the order kept on the phone for the given uid did arrive. The
/// server alone answers (U4): no connection is the failure, never
/// [SentOrderNotThere], and the id stays kept.
class CheckSentOrder implements UseCase<SentOrderCheck, String> {
  CheckSentOrder(this._sentOrderRepository, this._ordersRepository);

  final SentOrderRepository _sentOrderRepository;
  final OrdersRepository _ordersRepository;

  @override
  Future<ApiResult<SentOrderCheck>> call(String uid) async {
    final kept = await _sentOrderRepository.load(uid);
    return switch (kept) {
      ApiFailure(:final failure) => ApiFailure(failure),
      ApiSuccess(data: null) => const ApiSuccess(NothingSent()),
      ApiSuccess(data: final sent?) => _check(sent),
    };
  }

  Future<ApiResult<SentOrderCheck>> _check(SentOrder sent) async {
    final exists = await _ordersRepository.exists(sent.id);
    return switch (exists) {
      ApiFailure(:final failure) => ApiFailure(failure),
      ApiSuccess(data: true) => ApiSuccess(
        SentOrderArrived(id: sent.id, cart: sent.cart),
      ),
      ApiSuccess(data: false) => ApiSuccess(SentOrderNotThere(id: sent.id)),
    };
  }
}
