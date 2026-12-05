import '../../../../core/result/api_result.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../data_sources/auth_remote_data_source.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._dataSource);

  final AuthRemoteDataSource _dataSource;

  @override
  Stream<AppUser?> watchSession() => _dataSource.authStateChanges().map(
    (user) => user == null ? null : AppUser(uid: user.uid),
  );

  // Filled in auth 03-05 (repository error mapping).
  @override
  Future<ApiResult<void>> createAccount(SignupInput input) =>
      throw UnimplementedError();

  // Filled in auth 03-05 (repository error mapping).
  @override
  Future<ApiResult<void>> signIn({
    required String email,
    required String password,
  }) => throw UnimplementedError();
}
