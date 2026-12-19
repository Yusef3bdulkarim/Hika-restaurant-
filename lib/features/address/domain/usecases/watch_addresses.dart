import '../../../../core/result/api_result.dart';
import '../entities/address.dart';
import '../repositories/addresses_repository.dart';

/// Emits the saved addresses of the given uid, then every change.
class WatchAddresses {
  WatchAddresses(this._repository);

  final AddressesRepository _repository;

  Stream<ApiResult<AddressList>> call(String uid) =>
      _repository.watchAddresses(uid);
}
