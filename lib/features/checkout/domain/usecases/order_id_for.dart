import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/usecase/usecase.dart';
import 'package:hika_app/features/checkout/domain/repositories/checkout_repository.dart';
import 'package:hika_app/features/checkout/domain/repositories/sent_order_repository.dart';

/// The id the next order of the given uid is sent with: the kept one when an
/// order is still waiting for its answer (U1, U2), else a new one. A kept
/// value that cannot be loaded or read gives a new id too.
class OrderIdFor implements UseCase<String, String> {
  OrderIdFor(this._checkoutRepository, this._sentOrderRepository);

  final CheckoutRepository _checkoutRepository;
  final SentOrderRepository _sentOrderRepository;

  @override
  Future<ApiResult<String>> call(String uid) async {
    final kept = await _sentOrderRepository.load(uid);
    return switch (kept) {
      ApiSuccess(data: final sent?) => ApiSuccess(sent.id),
      ApiSuccess() ||
      ApiFailure() => ApiSuccess(_checkoutRepository.newOrderId()),
    };
  }
}
