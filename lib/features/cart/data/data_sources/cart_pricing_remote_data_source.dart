import 'package:cloud_functions/cloud_functions.dart';

import '../../../../core/firebase/functions_provider.dart';

class CartPricingRemoteDataSource {
  const CartPricingRemoteDataSource(this._functionsProvider);

  final FunctionsProvider _functionsProvider;

  /// Prices the cart in [json] with the callable `previewCart` and returns the
  /// answer as it comes. The call waits 10 seconds at most (P5). Errors pass
  /// through untouched: the repository maps them.
  Future<Object?> preview(Map<String, dynamic> json) async {
    final result = await _functionsProvider.instance
        .httpsCallable(
          'previewCart',
          options: HttpsCallableOptions(timeout: _previewTimeout),
        )
        .call<Object?>(json);
    return result.data;
  }
}

/// How long `previewCart` may take before it counts as no answer (P5).
const _previewTimeout = Duration(seconds: 10);
