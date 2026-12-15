import 'dart:async';

import 'package:firebase_core/firebase_core.dart';

import '../error/failure.dart';
import '../firebase/firebase_failure_mapper.dart';
import 'api_result.dart';

/// Keeps one listener on a live [Raw] source and shares its latest result
/// with every subscriber.
class SharedLiveResult<Raw, T> {
  SharedLiveResult({required this._source, required this._toResult});

  final Stream<Raw> Function() _source;
  final ApiResult<T> Function(Raw raw) _toResult;
  final _controller = StreamController<ApiResult<T>>.broadcast();
  StreamSubscription<Raw>? _subscription;
  ApiResult<T>? _latest;

  /// Starts the listener. While it listens, emits the latest failure again if
  /// there is one, else does nothing; after the listener ended with an error,
  /// starts it again.
  void start() {
    if (_subscription != null) {
      // A retry while the listener lives (empty cache offline) gets the
      // failure again, so the screen does not wait on a value that may not come.
      final latest = _latest;
      if (latest is ApiFailure<T>) _controller.add(latest);
      return;
    }
    _subscription = _source().listen(
      (raw) => _emit(_toResult(raw)),
      onError: (Object error) {
        _subscription = null;
        _emit(ApiFailure(_toFailure(error)));
      },
      cancelOnError: true,
    );
  }

  /// Emits the latest result at once if there is one, then every change. Does
  /// not start the listener: values arrive only after [start].
  Stream<ApiResult<T>> watch() {
    // Latest value and live values are taken in the same synchronous step,
    // so no value can slip in between them.
    return Stream.multi((subscriber) {
      final latest = _latest;
      if (latest != null) subscriber.add(latest);
      subscriber.addStream(_controller.stream);
    });
  }

  Failure _toFailure(Object error) => switch (error) {
    FirebaseException() => mapFirebaseException(error),
    _ => const ServerFailure(),
  };

  // Metadata-only snapshot changes can repeat the same value: skip it.
  // A failure is always emitted, so a retry that fails again is seen.
  void _emit(ApiResult<T> result) {
    if (result is ApiSuccess<T> && result == _latest) return;
    _latest = result;
    _controller.add(result);
  }
}
