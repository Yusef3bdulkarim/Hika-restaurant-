import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/first_launch_repository.dart';

class MarkFirstLaunchDone implements UseCase<void, NoParams> {
  MarkFirstLaunchDone(this._repository);

  final FirstLaunchRepository _repository;

  @override
  Future<ApiResult<void>> call(NoParams params) =>
      _repository.markFirstLaunchDone();
}
