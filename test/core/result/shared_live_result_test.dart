import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/result/shared_live_result.dart';

/// A raw value that the test `toResult` turns into [_offline].
const _noData = -1;

const _offline = ApiFailure<List<int>>(NetworkFailure());
const _serverError = ApiFailure<List<int>>(ServerFailure());

ApiResult<List<int>> _success(int value) => ApiSuccess([value]);

void main() {
  late List<StreamController<int>> sources;
  late SharedLiveResult<int, List<int>> live;

  setUp(() {
    sources = [];
    live = SharedLiveResult(
      source: () {
        final source = StreamController<int>(sync: true);
        sources.add(source);
        return source.stream;
      },
      toResult: (raw) => raw == _noData ? _offline : _success(raw),
    );
  });

  List<ApiResult<List<int>>> collect() {
    final values = <ApiResult<List<int>>>[];
    final subscription = live.watch().listen(values.add);
    addTearDown(subscription.cancel);
    return values;
  }

  group('start', () {
    test('should listen once when called twice', () {
      live
        ..start()
        ..start();

      expect(sources, hasLength(1));
    });

    test('should emit the failure again when called while listening', () async {
      final values = collect();
      live.start();
      sources.single.add(_noData);

      live.start();
      await pumpEventQueue();

      expect(sources, hasLength(1));
      expect(values, [_offline, _offline]);
    });

    test(
      'should emit nothing when called while listening with a success',
      () async {
        final values = collect();
        live.start();
        sources.single.add(1);

        live.start();
        await pumpEventQueue();

        expect(values, [_success(1)]);
      },
    );

    test('should listen again when called after a source error', () async {
      final values = collect();
      live.start();
      sources.single.addError(Exception('boom'));

      live.start();
      sources[1].add(1);
      await pumpEventQueue();

      expect(values, [_serverError, _success(1)]);
    });

    test(
      'should emit the failure again when the new listener fails the same way',
      () async {
        final values = collect();
        live.start();
        sources.single.addError(Exception('boom'));

        live.start();
        sources[1].addError(Exception('boom'));
        await pumpEventQueue();

        expect(values, [_serverError, _serverError]);
      },
    );
  });

  group('watch', () {
    test('should not listen to the source when start was not called', () async {
      final values = collect();
      await pumpEventQueue();

      expect(sources, isEmpty);
      expect(values, isEmpty);
    });

    test('should give the latest then live values with no gap when subscribed late', () async {
      live.start();
      sources.single
        ..add(1)
        ..add(2);

      final values = collect();
      sources.single.add(3);
      await pumpEventQueue();

      expect(values, [_success(2), _success(3)]);
    });

    test('should give the latest failure when subscribed late', () async {
      live.start();
      sources.single.addError(Exception('boom'));

      final values = collect();
      await pumpEventQueue();

      expect(values, [_serverError]);
    });

    test('should give every subscriber the same values', () async {
      final first = collect();
      final second = collect();
      live.start();

      sources.single.add(1);
      await pumpEventQueue();

      expect(first, [_success(1)]);
      expect(second, [_success(1)]);
    });

    test('should keep the source listener when a subscriber leaves', () async {
      live.start();
      await live.watch().listen((_) {}).cancel();

      sources.single.add(1);
      final values = collect();
      await pumpEventQueue();

      expect(values, [_success(1)]);
    });

    test('should not emit again when the success is equal', () async {
      final values = collect();
      live.start();

      sources.single
        ..add(1)
        ..add(1);
      await pumpEventQueue();

      expect(values, [_success(1)]);
    });

    test(
      'should emit the same success again when a failure came between',
      () async {
        final values = collect();
        live.start();

        sources.single
          ..add(1)
          ..add(_noData)
          ..add(1);
        await pumpEventQueue();

        expect(values, [_success(1), _offline, _success(1)]);
      },
    );

    test(
      'should emit the mapped failure when a Firebase error arrives',
      () async {
        final values = collect();
        live.start();

        sources.single.addError(
          FirebaseException(
            plugin: 'cloud_firestore',
            code: 'permission-denied',
          ),
        );
        await pumpEventQueue();

        expect(values, [const ApiFailure<List<int>>(PermissionFailure())]);
      },
    );

    test(
      'should emit ServerFailure when a non Firebase error arrives',
      () async {
        final values = collect();
        live.start();

        sources.single.addError(StateError('boom'));
        await pumpEventQueue();

        expect(values, [_serverError]);
      },
    );
  });
}
