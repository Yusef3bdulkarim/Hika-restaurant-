import '../repositories/addresses_repository.dart';

/// The id of a new address of the given uid. Ask for it once per form, so
/// saving again after a lost answer does not add a second address.
class NewAddressId {
  NewAddressId(this._repository);

  final AddressesRepository _repository;

  String call(String uid) => _repository.newId(uid);
}
