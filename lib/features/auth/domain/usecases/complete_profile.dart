import '../../../../core/error/failure.dart';
import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/phone_rules.dart';
import '../repositories/profile_repository.dart';

/// Checks the raw phone the user typed, then saves the profile with the
/// normalized phone. An invalid phone never reaches the server.
class CompleteProfile implements UseCase<void, String> {
  CompleteProfile(this._repository);

  final ProfileRepository _repository;

  @override
  Future<ApiResult<void>> call(String rawPhone) async {
    if (!isValidPhone(rawPhone)) {
      return const ApiFailure(ValidationFailure({'phone': 'invalid'}));
    }
    return _repository.completeProfile(normalizePhone(rawPhone));
  }
}
