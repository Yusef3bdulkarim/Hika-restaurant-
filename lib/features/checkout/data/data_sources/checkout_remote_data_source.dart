import '../../../../core/firebase/functions_provider.dart';

class CheckoutRemoteDataSource {
  const CheckoutRemoteDataSource(this._functionsProvider);

  final FunctionsProvider _functionsProvider;

  /// Asks the callable `checkoutOptions` what is open for the place in [json]
  /// and returns the answer as it comes. Errors pass through untouched: the
  /// repository maps them.
  Future<Object?> options(Map<String, dynamic> json) async {
    final result = await _functionsProvider.instance
        .httpsCallable('checkoutOptions')
        .call<Object?>(json);
    return result.data;
  }
}
