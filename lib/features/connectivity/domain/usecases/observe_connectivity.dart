import '../repositories/connectivity_repository.dart';

class ObserveConnectivity {
  ObserveConnectivity(this._repository);

  final ConnectivityRepository _repository;

  Stream<bool> call() => _repository.onlineStream;
}
