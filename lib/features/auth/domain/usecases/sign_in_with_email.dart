import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/auth_repository.dart';
import '../signup/signup_rules.dart';

/// Normalizes the email the same way as [normalizeEmail] at signup, so a
/// retry after signup with the raw form input matches the created account.
class SignInWithEmail
    implements UseCase<void, ({String email, String password})> {
  SignInWithEmail(this._repository);

  final AuthRepository _repository;

  @override
  Future<ApiResult<void>> call(({String email, String password}) params) =>
      _repository.signIn(
        email: normalizeEmail(params.email),
        password: params.password,
      );
}
