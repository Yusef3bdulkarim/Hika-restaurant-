import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/usecase/usecase.dart';
import 'package:hika_app/features/checkout/domain/repositories/sent_order_repository.dart';

/// Forgets the order kept on the phone for the given uid, once it is surely
/// there and the cart was emptied (U2).
class ForgetSentOrder implements UseCase<void, String> {
  ForgetSentOrder(this._repository);

  final SentOrderRepository _repository;

  @override
  Future<ApiResult<void>> call(String uid) => _repository.remove(uid);
}
