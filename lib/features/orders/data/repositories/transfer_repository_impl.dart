import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_core/firebase_core.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/firebase/firebase_failure_mapper.dart';
import '../../../../core/result/api_result.dart';
import '../../domain/entities/order_payment.dart';
import '../../domain/repositories/transfer_repository.dart';
import '../data_sources/transfer_remote_data_source.dart';

class TransferRepositoryImpl implements TransferRepository {
  const TransferRepositoryImpl(this._dataSource);

  final TransferRemoteDataSource _dataSource;

  @override
  Future<ApiResult<String>> startUpload(String orderId) {
    return _call(() async {
      final answer = await _dataSource.startUpload(orderId);
      return switch (answer) {
        {'file': final String file} when file.isNotEmpty => ApiSuccess(file),
        _ => const ApiFailure(ServerFailure()),
      };
    });
  }

  @override
  Future<ApiResult<void>> submitReceipt({
    required String orderId,
    required String file,
    String? sender,
  }) {
    return _call(() async {
      await _dataSource.submitReceipt(
        orderId: orderId,
        file: file,
        sender: sender,
      );
      return const ApiSuccess(null);
    });
  }

  @override
  Future<ApiResult<void>> changePayment({
    required String orderId,
    required PaymentMethod method,
  }) {
    return _call(() async {
      await _dataSource.changePayment(orderId: orderId, method: method.name);
      return const ApiSuccess(null);
    });
  }

  @override
  Future<ApiResult<void>> cancelWaiting(String orderId) {
    return _call(() async {
      await _dataSource.cancelWaiting(orderId);
      return const ApiSuccess(null);
    });
  }

  /// Runs [body] and maps what it throws the same way for all four calls.
  Future<ApiResult<T>> _call<T>(Future<ApiResult<T>> Function() body) async {
    try {
      return await body();
    } on FirebaseException catch (e) {
      return ApiFailure(_failure(e));
    } on Exception {
      return ApiFailure<T>(const ServerFailure());
    }
  }

  /// A [ValidationFailure] for a refusal the customer can act on. Anything
  /// else goes to the shared mapper.
  Failure _failure(FirebaseException e) {
    final fieldErrors = switch (e) {
      FirebaseFunctionsException(
        code: 'failed-precondition',
        details: {'reason': final Object? reason},
      ) =>
        _refusal(reason),
      _ => null,
    };
    return fieldErrors == null
        ? mapCallableException(e)
        : ValidationFailure(fieldErrors);
  }

  /// Null when the app does not know [reason].
  Map<String, String>? _refusal(Object? reason) => switch (reason) {
    'orderMissing' => const {'order': 'missing'},
    'notWaiting' => const {'order': 'notWaiting'},
    'holdOver' => const {'order': 'holdOver'},
    'methodOff' => const {'method': 'off'},
    'pictureMissing' => const {'picture': 'missing'},
    _ => null,
  };
}
