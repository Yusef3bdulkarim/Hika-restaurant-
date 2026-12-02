abstract interface class ConnectivityRepository {
  Stream<bool> get onlineStream;
}
