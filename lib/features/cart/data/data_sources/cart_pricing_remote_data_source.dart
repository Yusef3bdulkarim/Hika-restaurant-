import '../../../../core/firebase/functions_provider.dart';

class CartPricingRemoteDataSource {
  const CartPricingRemoteDataSource(this._functionsProvider);

  final FunctionsProvider _functionsProvider;

  /// Prices the cart in [json] with the callable `previewCart` and returns the
  /// answer as it comes. Errors pass through untouched: the repository maps
  /// them.
  Future<Object?> preview(Map<String, dynamic> json) async {
    final result = await _functionsProvider.instance
        .httpsCallable('previewCart')
        .call<Object?>(json);
    return result.data;
  }
}
