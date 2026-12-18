import '../error/failure.dart';
import 'api_result.dart';

/// What one live source gave so far, for a Bloc that builds one state from
/// several sources.
class LiveSource<T> {
  T? _value;
  Failure? _failure;
  bool _isWaiting = true;

  /// The last good value.
  T? get value => _value;

  /// Set only with no [value]: a good value is kept after a later failure.
  Failure? get failure => _failure;

  /// No answer yet, since the start or since a retry.
  bool get isWaiting => _isWaiting;

  void take(ApiResult<T> result) {
    _isWaiting = false;
    switch (result) {
      case ApiSuccess(:final data):
        _value = data;
        _failure = null;
      case ApiFailure(:final failure):
        if (_value == null) _failure = failure;
    }
  }

  /// Only a failed source has a new answer to wait for: a live one with a
  /// good value stays silent.
  void retry() => _isWaiting = _failure != null;
}
