import 'package:cloud_functions/cloud_functions.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../core/firebase/firestore_provider.dart';
import '../../../../core/firebase/functions_provider.dart';

class CheckoutRemoteDataSource {
  const CheckoutRemoteDataSource(
    this._functionsProvider,
    this._firestoreProvider,
    this._packageInfo,
  );

  final FunctionsProvider _functionsProvider;
  final FirestoreProvider _firestoreProvider;
  final PackageInfo _packageInfo;

  /// The version of the app, as `placeOrder` wants it.
  String get appVersion => _packageInfo.version;

  /// Asks the callable `checkoutOptions` what is open for the place in [json]
  /// and returns the answer as it comes. Errors pass through untouched: the
  /// repository maps them.
  Future<Object?> options(Map<String, dynamic> json) async {
    final result = await _functionsProvider.instance
        .httpsCallable('checkoutOptions')
        .call<Object?>(json);
    return result.data;
  }

  /// The id of a new `orders` doc reference. Made on the phone, nothing is
  /// written.
  String newOrderId() =>
      _firestoreProvider.instance.collection('orders').doc().id;

  /// Sends the order in [json] with the callable `placeOrder` and returns the
  /// answer as it comes. The call waits as long as the function itself may
  /// run (U5). Errors pass through untouched: the repository maps them.
  Future<Object?> place(Map<String, dynamic> json) async {
    final result = await _functionsProvider.instance
        .httpsCallable(
          'placeOrder',
          // Said on purpose, whatever the plugin's default is (U5).
          // ignore: avoid_redundant_argument_values
          options: HttpsCallableOptions(timeout: _placeOrderTimeout),
        )
        .call<Object?>(json);
    return result.data;
  }
}

/// How long `placeOrder` may take before the answer counts as lost (U5).
const _placeOrderTimeout = Duration(seconds: 60);
