import 'package:firebase_core/firebase_core.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/firebase/firebase_failure_mapper.dart';
import '../../../../core/result/api_result.dart';
import '../../domain/entities/checkout_draft.dart';
import '../../domain/entities/checkout_options.dart';
import '../../domain/entities/order_request.dart';
import '../../domain/entities/place_order_result.dart';
import '../../domain/repositories/checkout_repository.dart';
import '../data_sources/checkout_remote_data_source.dart';
import '../models/checkout_options_model.dart';

class CheckoutRepositoryImpl implements CheckoutRepository {
  const CheckoutRepositoryImpl(this._remote);

  final CheckoutRemoteDataSource _remote;

  @override
  Future<ApiResult<CheckoutOptions>> options({
    required CheckoutMethod method,
    String? areaId,
  }) async {
    // Built outside the try: a bug here must not look like a server failure.
    final request = optionsRequestToJson(method: method, areaId: areaId);
    try {
      final response = await _remote.options(request);
      return ApiSuccess(checkoutOptionsFromJson(response));
    } on FirebaseException catch (e) {
      return ApiFailure(mapCallableException(e));
    } on Exception {
      // An answer that cannot be read (FormatException) or anything else.
      return const ApiFailure(ServerFailure());
    } on TypeError {
      return const ApiFailure(ServerFailure());
    }
  }

  @override
  String newOrderId() {
    // task 13
    throw UnimplementedError('newOrderId comes with task 13');
  }

  @override
  Future<ApiResult<PlaceOrderResult>> place(OrderRequest request) {
    // task 13
    throw UnimplementedError('place comes with task 13');
  }
}
