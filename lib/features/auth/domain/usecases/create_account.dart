import '../../../../core/error/failure.dart';
import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/auth_repository.dart';
import '../signup/signup_rules.dart';

/// Validates the raw form input, then sends the normalized values.
/// Invalid input → [ValidationFailure] keyed by [SignupField] name
/// (e.g. `'email': 'invalid'`) and the server is not called.
class CreateAccount implements UseCase<void, SignupInput> {
  CreateAccount(this._repository);

  final AuthRepository _repository;

  @override
  Future<ApiResult<void>> call(SignupInput params) async {
    final errors = validateSignup(
      firstName: params.firstName,
      lastName: params.lastName,
      email: params.email,
      phone: params.phone,
      password: params.password,
    );
    if (errors.isNotEmpty) {
      return ApiFailure(
        ValidationFailure({
          for (final MapEntry(:key, :value) in errors.entries)
            key.name: value.name,
        }),
      );
    }
    return _repository.createAccount((
      firstName: params.firstName.trim(),
      lastName: params.lastName.trim(),
      email: normalizeEmail(params.email),
      phone: normalizePhone(params.phone),
      password: params.password,
    ));
  }
}
