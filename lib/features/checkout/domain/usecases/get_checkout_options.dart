import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/usecase/usecase.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_options.dart';
import 'package:hika_app/features/checkout/domain/repositories/checkout_repository.dart';

/// Asks what is open for an order with the given method and delivery area.
/// `fresh` wants a new answer from the server, not the kept one (06 Q31).
class GetCheckoutOptions
    implements
        UseCase<
          CheckoutOptions,
          ({CheckoutMethod method, String? areaId, bool fresh})
        > {
  GetCheckoutOptions(this._repository);

  final CheckoutRepository _repository;

  @override
  Future<ApiResult<CheckoutOptions>> call(
    ({CheckoutMethod method, String? areaId, bool fresh}) params,
  ) => _repository.options(
    method: params.method,
    areaId: params.areaId,
    fresh: params.fresh,
  );
}
