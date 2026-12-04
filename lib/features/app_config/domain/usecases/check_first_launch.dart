import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/first_launch_repository.dart';

class CheckFirstLaunch implements UseCase<bool, NoParams> {
  CheckFirstLaunch(this._repository);

  final FirstLaunchRepository _repository;

  @override
  Future<ApiResult<bool>> call(NoParams params) =>
      _repository.isFirstLaunch();
}
