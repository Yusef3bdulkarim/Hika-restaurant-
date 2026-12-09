import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/auth_repository.dart';

class SignInWithGoogle implements UseCase<void, NoParams> {
  SignInWithGoogle(this._repository);

  final AuthRepository _repository;

  @override
  Future<ApiResult<void>> call(NoParams params) =>
      _repository.signInWithGoogle();
}
