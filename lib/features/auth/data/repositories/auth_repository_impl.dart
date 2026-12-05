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
}
