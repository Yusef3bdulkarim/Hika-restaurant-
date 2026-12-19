import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/addresses_repository.dart';

/// Deletes the saved address with the given id.
class DeleteAddress implements UseCase<void, String> {
  DeleteAddress(this._repository);

  final AddressesRepository _repository;

  @override
  Future<ApiResult<void>> call(String id) => _repository.delete(id);
}
