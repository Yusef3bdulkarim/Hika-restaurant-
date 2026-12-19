import '../../../../core/result/api_result.dart';
import '../entities/address.dart';

abstract interface class AddressesRepository {
  /// Emits the saved addresses of [uid], then every change. An empty copy on
  /// the phone is a failure: it cannot tell «none» from «not loaded yet».
  Stream<ApiResult<AddressList>> watchAddresses(String uid);

  /// An id for a new address of [uid]. Works offline and writes nothing.
  String newId(String uid);

  /// Saves [draft] for the signed-in user: a new address, or an edit when its
  /// id is already saved. [restoreCreatedAt] puts a deleted address back in
  /// its old place in the list.
  Future<ApiResult<void>> save(
    AddressDraft draft, {
    DateTime? restoreCreatedAt,
  });

  /// Deletes an address of the signed-in user. One that is already deleted is
  /// a success.
  Future<ApiResult<void>> delete(String id);
}
