import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/orders/data/data_sources/transfer_remote_data_source.dart';
import 'package:hika_app/features/orders/data/repositories/transfer_repository_impl.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';
import 'package:mocktail/mocktail.dart';

class _MockTransferRemoteDataSource extends Mock
    implements TransferRemoteDataSource {}

/// A callable error as the plugin builds it from an `HttpsError`.
FirebaseFunctionsException _callableError(String code, [Object? details]) =>
    // The constructor is protected: only the plugin builds it in the app.
    // ignore: invalid_use_of_protected_member
    FirebaseFunctionsException(message: code, code: code, details: details);

const _orderId = 'o1';
const _file = 'receipts/o1/abc.jpg';

/// The five refusals of the plan table, with the failure each one gives.
const _refusals = <(String, Map<String, String>)>[
  ('orderMissing', {'order': 'missing'}),
  ('notWaiting', {'order': 'notWaiting'}),
  ('holdOver', {'order': 'holdOver'}),
  ('methodOff', {'method': 'off'}),
  ('pictureMissing', {'picture': 'missing'}),
];

/// Errors that all four calls map the same way.
final _callErrors = <(String, TargetPlatform, Object, Failure)>[
  for (final (code, platform, failure) in <(String, TargetPlatform, Failure)>[
    ('unavailable', TargetPlatform.android, const NetworkFailure()),
    ('deadline-exceeded', TargetPlatform.android, const NetworkFailure()),
    ('unknown', TargetPlatform.iOS, const NetworkFailure()),
    ('unknown', TargetPlatform.android, const ServerFailure()),
    ('unauthenticated', TargetPlatform.android, const ServerFailure()),
    ('internal', TargetPlatform.android, const ServerFailure()),
    ('invalid-argument', TargetPlatform.android, const ServerFailure()),
    ('permission-denied', TargetPlatform.android, const PermissionFailure()),
    ('resource-exhausted', TargetPlatform.android, const RateLimitFailure()),
  ])
    (
      'the call fails with $code on ${platform.name}',
      platform,
      _callableError(code),
      failure,
    ),
  (
    'an unknown exception is thrown',
    TargetPlatform.android,
    Exception('unknown'),
    const ServerFailure(),
  ),
];

/// `failed-precondition` answers the app cannot read.
const _badPreconditions = <(String, Object?)>[
  ('no details', null),
  ('details that are not a map', 'orderMissing'),
  ('a map without a reason', {'file': 'x'}),
  ('a reason that is not a string', {'reason': 5}),
  ('a null reason', {'reason': null}),
  ('a reason the app does not know', {'reason': 'blocked'}),
];

void main() {
  late _MockTransferRemoteDataSource dataSource;
  late TransferRepositoryImpl repository;

  setUp(() {
    dataSource = _MockTransferRemoteDataSource();
    repository = TransferRepositoryImpl(dataSource);
  });

  void onPlatform(TargetPlatform platform) {
    debugDefaultTargetPlatformOverride = platform;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
  }

  group('startUpload', () {
    void stubAnswer(Object? answer) =>
        when(() => dataSource.startUpload(_orderId))
            .thenAnswer((_) async => answer);

    void stubError(Object error) =>
        when(() => dataSource.startUpload(_orderId)).thenThrow(error);

    test('should return the file name when the answer has one', () async {
      stubAnswer(const {'file': _file});

      expect(
        await repository.startUpload(_orderId),
        const ApiSuccess<String>(_file),
      );
    });

    test('should read a map typed as the plugin gives it', () async {
      stubAnswer(<Object?, Object?>{'file': _file});

      expect(
        await repository.startUpload(_orderId),
        const ApiSuccess<String>(_file),
      );
    });

    for (final (reason, answer) in const <(String, Object?)>[
      ('the answer is null', null),
      ('the answer is not a map', _file),
      ('the answer has no file key', {'name': _file}),
      ('the file is empty', {'file': ''}),
      ('the file is not a string', {'file': 5}),
    ]) {
      test('should return ServerFailure when $reason', () async {
        stubAnswer(answer);

        expect(
          await repository.startUpload(_orderId),
          const ApiFailure<String>(ServerFailure()),
        );
      });
    }

    for (final (reason, errors) in _refusals) {
      test('should return $errors when the reason is $reason', () async {
        stubError(_callableError('failed-precondition', {'reason': reason}));

        expect(
          await repository.startUpload(_orderId),
          ApiFailure<String>(ValidationFailure(errors)),
        );
      });
    }

    for (final (shape, details) in _badPreconditions) {
      test(
        'should return ServerFailure when failed-precondition has $shape',
        () async {
          stubError(_callableError('failed-precondition', details));

          expect(
            await repository.startUpload(_orderId),
            const ApiFailure<String>(ServerFailure()),
          );
        },
      );
    }

    for (final (reason, platform, error, failure) in _callErrors) {
      test('should return ${failure.runtimeType} when $reason', () async {
        onPlatform(platform);
        stubError(error);

        expect(
          await repository.startUpload(_orderId),
          ApiFailure<String>(failure),
        );
      });
    }

    test('should not hide a bug when an Error is thrown', () {
      stubError(StateError('bug'));

      expect(repository.startUpload(_orderId), throwsStateError);
    });
  });

  group('submitReceipt', () {
    Future<ApiResult<void>> submit({String? sender = '01012345678'}) =>
        repository.submitReceipt(
          orderId: _orderId,
          file: _file,
          sender: sender,
        );

    void stubError(Object error) => when(
      () => dataSource.submitReceipt(
        orderId: any(named: 'orderId'),
        file: any(named: 'file'),
        sender: any(named: 'sender'),
      ),
    ).thenThrow(error);

    setUp(() {
      when(
        () => dataSource.submitReceipt(
          orderId: any(named: 'orderId'),
          file: any(named: 'file'),
          sender: any(named: 'sender'),
        ),
      ).thenAnswer((_) async {});
    });

    test('should return success when the receipt is submitted', () async {
      expect(await submit(), const ApiSuccess<void>(null));
    });

    test('should pass the order id, file and sender on', () async {
      await submit();

      verify(
        () => dataSource.submitReceipt(
          orderId: _orderId,
          file: _file,
          sender: '01012345678',
        ),
      ).called(1);
    });

    test('should pass a null sender on when there is none', () async {
      await submit(sender: null);

      verify(
        () => dataSource.submitReceipt(
          orderId: _orderId,
          file: _file,
          sender: null,
        ),
      ).called(1);
    });

    test(
      'should return the picture failure when the reason is pictureMissing',
      () async {
        stubError(
          _callableError('failed-precondition', {'reason': 'pictureMissing'}),
        );

        expect(
          await submit(),
          const ApiFailure<void>(ValidationFailure({'picture': 'missing'})),
        );
      },
    );

    test(
      'should return ServerFailure when failed-precondition has no details',
      () async {
        stubError(_callableError('failed-precondition'));

        expect(await submit(), const ApiFailure<void>(ServerFailure()));
      },
    );

    for (final (reason, platform, error, failure) in _callErrors) {
      test('should return ${failure.runtimeType} when $reason', () async {
        onPlatform(platform);
        stubError(error);

        expect(await submit(), ApiFailure<void>(failure));
      });
    }

    test('should not hide a bug when an Error is thrown', () {
      stubError(StateError('bug'));

      expect(submit(), throwsStateError);
    });
  });

  group('changePayment', () {
    Future<ApiResult<void>> change([
      PaymentMethod method = PaymentMethod.instapay,
    ]) => repository.changePayment(orderId: _orderId, method: method);

    void stubError(Object error) => when(
      () => dataSource.changePayment(
        orderId: any(named: 'orderId'),
        method: any(named: 'method'),
      ),
    ).thenThrow(error);

    setUp(() {
      when(
        () => dataSource.changePayment(
          orderId: any(named: 'orderId'),
          method: any(named: 'method'),
        ),
      ).thenAnswer((_) async {});
    });

    test('should return success when the payment is changed', () async {
      expect(await change(), const ApiSuccess<void>(null));
    });

    for (final method in PaymentMethod.values) {
      test('should send the name of ${method.name}', () async {
        await change(method);

        verify(
          () =>
              dataSource.changePayment(orderId: _orderId, method: method.name),
        ).called(1);
      });
    }

    test(
      'should return the method failure when the reason is methodOff',
      () async {
        stubError(
          _callableError('failed-precondition', {'reason': 'methodOff'}),
        );

        expect(
          await change(),
          const ApiFailure<void>(ValidationFailure({'method': 'off'})),
        );
      },
    );

    test(
      'should return ServerFailure when failed-precondition has no details',
      () async {
        stubError(_callableError('failed-precondition'));

        expect(await change(), const ApiFailure<void>(ServerFailure()));
      },
    );

    for (final (reason, platform, error, failure) in _callErrors) {
      test('should return ${failure.runtimeType} when $reason', () async {
        onPlatform(platform);
        stubError(error);

        expect(await change(), ApiFailure<void>(failure));
      });
    }

    test('should not hide a bug when an Error is thrown', () {
      stubError(StateError('bug'));

      expect(change(), throwsStateError);
    });
  });

  group('cancelWaiting', () {
    void stubError(Object error) =>
        when(() => dataSource.cancelWaiting(_orderId)).thenThrow(error);

    setUp(() {
      when(() => dataSource.cancelWaiting(_orderId)).thenAnswer((_) async {});
    });

    test('should return success when the order is cancelled', () async {
      expect(
        await repository.cancelWaiting(_orderId),
        const ApiSuccess<void>(null),
      );
    });

    test('should pass the order id on', () async {
      await repository.cancelWaiting(_orderId);

      verify(() => dataSource.cancelWaiting(_orderId)).called(1);
    });

    test(
      'should return the order failure when the reason is notWaiting',
      () async {
        stubError(
          _callableError('failed-precondition', {'reason': 'notWaiting'}),
        );

        expect(
          await repository.cancelWaiting(_orderId),
          const ApiFailure<void>(ValidationFailure({'order': 'notWaiting'})),
        );
      },
    );

    test(
      'should return ServerFailure when failed-precondition has no details',
      () async {
        stubError(_callableError('failed-precondition'));

        expect(
          await repository.cancelWaiting(_orderId),
          const ApiFailure<void>(ServerFailure()),
        );
      },
    );

    for (final (reason, platform, error, failure) in _callErrors) {
      test('should return ${failure.runtimeType} when $reason', () async {
        onPlatform(platform);
        stubError(error);

        expect(
          await repository.cancelWaiting(_orderId),
          ApiFailure<void>(failure),
        );
      });
    }

    test('should not hide a bug when an Error is thrown', () {
      stubError(StateError('bug'));

      expect(repository.cancelWaiting(_orderId), throwsStateError);
    });
  });
}
