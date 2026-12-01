import 'package:connectivity_plus/connectivity_plus.dart';

class ConnectivityDataSource {
  ConnectivityDataSource(this._connectivity);

  final Connectivity _connectivity;

  Stream<bool> get onlineStream => _connectivity.onConnectivityChanged.map(
        (results) => results.any((r) => r != ConnectivityResult.none),
      );
}
