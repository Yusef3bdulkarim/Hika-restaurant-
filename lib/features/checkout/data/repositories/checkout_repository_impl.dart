import 'package:cloud_functions/cloud_functions.dart';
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
import '../models/place_order_model.dart';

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
  String newOrderId() => _remote.newOrderId();

  /// Sends the order and says what is sure about it (05 § Error maps, U3):
  /// the server's answer, a refusal, a failure for an error that stopped the
  /// call before it ran, and [OrderUnsure] for everything else: the order may
  /// be there, and the caller asks the server about it.
  @override
  Future<ApiResult<PlaceOrderResult>> place(OrderRequest request) async {
    // Built outside the try: a bug here must not look like an unsure order.
    final json = placeOrderRequestToJson(
      request,
      appVersion: _remote.appVersion,
    );
    final sentKeys = [for (final line in request.lines) line.key];
    try {
      final response = await _remote.place(json);
      return ApiSuccess(placeOrderResultFromJson(response, sentKeys: sentKeys));
    } on FirebaseFunctionsException catch (e) {
      return _answerOf(e);
    } on Exception {
      // Another Firebase error, or an answer that cannot be read.
      return const ApiSuccess(OrderUnsure());
    } on TypeError {
      return const ApiSuccess(OrderUnsure());
    }
  }

  /// What a callable error of `placeOrder` means. The code is looked at
  /// before the shared mapper: offline and a timeout are not failures here,
  /// the order may be there.
  ApiResult<PlaceOrderResult> _answerOf(FirebaseFunctionsException e) =>
      switch (e.code) {
        'failed-precondition' => _refusal(e),
        'invalid-argument' ||
        'unauthenticated' ||
        'permission-denied' ||
        'not-found' ||
        'resource-exhausted' => ApiFailure(mapCallableException(e)),
        _ => const ApiSuccess(OrderUnsure()),
      };

  /// A refusal of 02. A reason the app does not know is a failure: the server
  /// surely made nothing. `transferWaiting` without the id of the waiting
  /// order cannot be told to the customer: [ServerFailure].
  ApiResult<PlaceOrderResult> _refusal(FirebaseFunctionsException e) {
    final reason = switch (e.details) {
      {'reason': final Object? reason} => reason,
      _ => null,
    };
    return switch (reason) {
      'profile' => const ApiSuccess(OrderRefused(ProfileMissing())),
      'maintenance' => const ApiSuccess(OrderRefused(UnderMaintenance())),
      'update' => const ApiSuccess(OrderRefused(UpdateNeeded())),
      'addressMissing' => const ApiSuccess(OrderRefused(AddressGone())),
      'transferWaiting' => switch (e.details) {
        {'orderId': final String orderId} when orderId.isNotEmpty => ApiSuccess(
          OrderRefused(TransferWaiting(orderId: orderId)),
        ),
        _ => const ApiFailure(ServerFailure()),
      },
      _ => ApiFailure(mapCallableException(e)),
    };
  }
}
