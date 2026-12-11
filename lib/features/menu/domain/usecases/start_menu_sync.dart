import '../repositories/menu_repository.dart';

/// Starts the shared live menu listener (app start, retry after an error).
class StartMenuSync {
  StartMenuSync(this._repository);

  final MenuRepository _repository;

  void call() => _repository.startSync();
}
