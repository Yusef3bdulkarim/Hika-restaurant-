import '../../../../core/firebase/functions_provider.dart';

/// The four callables about a transfer the restaurant waits for. Errors pass
/// through untouched: the repository maps them.
class TransferRemoteDataSource {
  const TransferRemoteDataSource(this._functionsProvider);

  final FunctionsProvider _functionsProvider;

  /// Calls `startReceiptUpload` for [orderId] and returns the answer as it
  /// comes.
  Future<Object?> startUpload(String orderId) async {
    final result = await _functionsProvider.instance
        .httpsCallable('startReceiptUpload')
        .call<Object?>({'orderId': orderId});
    return result.data;
  }

  /// Calls `submitReceipt`. [sender] is sent as `null` when the customer gave
  /// none: the server expects the key.
  Future<void> submitReceipt({
    required String orderId,
    required String file,
    required String? sender,
  }) async {
    await _functionsProvider.instance.httpsCallable('submitReceipt').call<void>(
      {'orderId': orderId, 'file': file, 'sender': sender},
    );
  }

  /// Calls `changePayment` with the name of the method.
  Future<void> changePayment({
    required String orderId,
    required String method,
  }) async {
    await _functionsProvider.instance.httpsCallable('changePayment').call<void>(
      {'orderId': orderId, 'method': method},
    );
  }

  /// Calls `cancelWaitingOrder` for [orderId].
  Future<void> cancelWaiting(String orderId) async {
    await _functionsProvider.instance
        .httpsCallable('cancelWaitingOrder')
        .call<void>({'orderId': orderId});
  }
}
