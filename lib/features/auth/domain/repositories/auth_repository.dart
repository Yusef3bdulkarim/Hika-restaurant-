import '../../../../core/result/api_result.dart';
import '../entities/app_user.dart';

/// Signup form values. Raw from the form, or normalized when passed to
/// [AuthRepository.createAccount].
typedef SignupInput = ({
  String firstName,
  String lastName,
  String email,
  String phone,
  String password,
});

abstract interface class AuthRepository {
  /// Emits the signed-in user, or `null` for a guest, on every session change.
  Stream<AppUser?> watchSession();

  /// Creates the account on the server. Does not sign in.
  Future<ApiResult<void>> createAccount(SignupInput input);

  Future<ApiResult<void>> signIn({
    required String email,
    required String password,
  });
}
