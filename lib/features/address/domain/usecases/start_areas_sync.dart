import '../repositories/delivery_areas_repository.dart';

/// Starts the shared live areas listener (app start, retry after an error).
class StartAreasSync {
  StartAreasSync(this._repository);

  final DeliveryAreasRepository _repository;

  void call() => _repository.startSync();
}
