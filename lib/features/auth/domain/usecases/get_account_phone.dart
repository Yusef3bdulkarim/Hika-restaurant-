import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/profile_repository.dart';

/// The account phone of the user with the given uid: the default phone of
/// a new order.
class GetAccountPhone implements UseCase<String, String> {
  GetAccountPhone(this._repository);

  final ProfileRepository _repository;

  @override
  Future<ApiResult<String>> call(String uid) => _repository.accountPhone(uid);
}
