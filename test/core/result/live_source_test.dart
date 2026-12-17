import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/result/live_source.dart';

const _offline = ApiFailure<int>(NetworkFailure());
const _serverError = ApiFailure<int>(ServerFailure());

void main() {
  late LiveSource<int> source;

  setUp(() => source = LiveSource<int>());

  group('LiveSource', () {
    test('should wait with no value and no failure when created', () {
      expect(source.isWaiting, isTrue);
      expect(source.value, isNull);
      expect(source.failure, isNull);
    });
  });

  group('take', () {
    test('should keep the value and stop waiting when it is a success', () {
      source.take(const ApiSuccess(1));

      expect(source.value, 1);
      expect(source.isWaiting, isFalse);
    });

    test('should keep the failure and stop waiting when it failed first', () {
      source.take(_offline);

      expect(source.failure, const NetworkFailure());
      expect(source.isWaiting, isFalse);
    });

    test('should keep the new value when a second one arrives', () {
      source
        ..take(const ApiSuccess(1))
        ..take(const ApiSuccess(2));

      expect(source.value, 2);
    });

    test('should keep the new failure when it fails twice', () {
      source
        ..take(_offline)
        ..take(_serverError);

      expect(source.failure, const ServerFailure());
    });

    test('should clear the failure when a value arrives after it', () {
      source
        ..take(_offline)
        ..take(const ApiSuccess(1));

      expect(source.value, 1);
      expect(source.failure, isNull);
    });

    test('should keep the value with no failure when it fails later', () {
      source
        ..take(const ApiSuccess(1))
        ..take(_offline);

      expect(source.value, 1);
      expect(source.failure, isNull);
    });
  });

  group('retry', () {
    test('should wait and keep the failure when the source failed', () {
      source
        ..take(_offline)
        ..retry();

      expect(source.isWaiting, isTrue);
      expect(source.failure, const NetworkFailure());
    });

    test('should not wait when the source has a value', () {
      source
        ..take(const ApiSuccess(1))
        ..retry();

      expect(source.isWaiting, isFalse);
    });

    test('should stop waiting when the source fails again', () {
      source
        ..take(_offline)
        ..retry()
        ..take(_offline);

      expect(source.isWaiting, isFalse);
    });
  });
}
