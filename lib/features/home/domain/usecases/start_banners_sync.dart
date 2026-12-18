import '../repositories/banners_repository.dart';

/// Starts the shared live banners listener (app start, retry after an error).
class StartBannersSync {
  StartBannersSync(this._repository);

  final BannersRepository _repository;

  void call() => _repository.startSync();
}
