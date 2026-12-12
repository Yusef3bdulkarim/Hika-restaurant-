import 'dart:async';

import 'package:firebase_core/firebase_core.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/firebase/firebase_failure_mapper.dart';
import '../../../../core/result/api_result.dart';
import '../../domain/entities/menu.dart';
import '../../domain/repositories/menu_repository.dart';
import '../data_sources/menu_remote_data_source.dart';
import '../mappers/menu_mapper.dart';

/// Keeps one live menu listener for the app life and shares its latest
/// value with every subscriber.
class MenuRepositoryImpl implements MenuRepository {
  MenuRepositoryImpl(this._dataSource);

  final MenuRemoteDataSource _dataSource;
  final _controller = StreamController<ApiResult<Menu>>.broadcast();
  StreamSubscription<MenuRaw>? _subscription;
  ApiResult<Menu>? _latest;

  @override
  void startSync() {
    if (_subscription != null) {
      // A retry while the listener lives (empty cache offline) gets the
      // failure again, so the screen does not wait on a value that may not come.
      final latest = _latest;
      if (latest is ApiFailure<Menu>) _controller.add(latest);
      return;
    }
    _subscription = _dataSource.watchMenu().listen(
      (raw) => _emit(_toResult(raw)),
      onError: (Object error) {
        _subscription = null;
        _emit(ApiFailure(_toFailure(error)));
      },
      cancelOnError: true,
    );
  }

  // Latest value and live values are taken in the same synchronous step,
  // so no value can slip in between them.
  @override
  Stream<ApiResult<Menu>> watchMenu() {
    return Stream.multi((subscriber) {
      final latest = _latest;
      if (latest != null) subscriber.add(latest);
      subscriber.addStream(_controller.stream);
    });
  }

  ApiResult<Menu> _toResult(MenuRaw raw) {
    final menu = toMenu(
      categories: raw.categories,
      items: raw.items,
      meals: raw.meals,
    );
    if (menu.isEmpty && raw.fromCache) {
      return const ApiFailure(NetworkFailure());
    }
    return ApiSuccess(menu);
  }

  Failure _toFailure(Object error) => switch (error) {
    FirebaseException() => mapFirebaseException(error),
    _ => const ServerFailure(),
  };

  // Metadata-only snapshot changes can repeat the same menu: skip it.
  // A failure is always emitted, so a retry that fails again is seen.
  void _emit(ApiResult<Menu> result) {
    if (result is ApiSuccess<Menu> && result == _latest) return;
    _latest = result;
    _controller.add(result);
  }
}
