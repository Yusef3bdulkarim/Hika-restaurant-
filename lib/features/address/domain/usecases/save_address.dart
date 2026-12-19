import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/address.dart';
import '../repositories/addresses_repository.dart';
import '../utils/address_rules.dart';

/// Cleans the texts of a new or edited address and saves it.
/// `restoreCreatedAt` is for the undo of a delete only, else null.
class SaveAddress
    implements
        UseCase<void, ({AddressDraft draft, DateTime? restoreCreatedAt})> {
  SaveAddress(this._repository);

  final AddressesRepository _repository;

  @override
  Future<ApiResult<void>> call(
    ({AddressDraft draft, DateTime? restoreCreatedAt}) params,
  ) {
    final draft = params.draft;
    return _repository.save(
      AddressDraft(
        id: draft.id,
        label: switch (draft.label) {
          OtherLabel(:final name) => OtherLabel(cleanAddressText(name)),
          final label => label,
        },
        areaId: draft.areaId,
        description: cleanAddressText(draft.description),
        location: draft.location,
      ),
      restoreCreatedAt: params.restoreCreatedAt,
    );
  }
}
