import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/checkout/data/data_sources/checkout_remote_data_source.dart';
import 'package:hika_app/features/checkout/data/repositories/checkout_repository_impl.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_options.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemoteDataSource extends Mock implements CheckoutRemoteDataSource {}

/// A callable error as the plugin builds it from an `HttpsError`.
FirebaseFunctionsException _callableError(String code) =>
    // The constructor is protected: only the plugin builds it in the app.
    // ignore: invalid_use_of_protected_member
    FirebaseFunctionsException(message: code, code: code);

void main() {
  late _MockRemoteDataSource remote;
  late CheckoutRepositoryImpl repository;

  /// A server answer with maps as the plugin can give them.
  final answer = <Object?, Object?>{
    'place': 'ok',
    'asap': <Object?, Object?>{'state': 'ok', 'minutes': 45, 'transfer': true},
    'days': <Object?>[
      <Object?, Object?>{
        'day': 'today',
        'date': '2026-12-22',
        'slots': <Object?>[
          <Object?, Object?>{
            'start': '2026-12-22T21:30:00.000Z',
            'from': 1410,
            'to': 0,
            'transfer': true,
          },
        ],
      },
    ],
    'transfers': <Object?>['vodafoneCash'],
  };

  final options = CheckoutOptions(
    place: PlaceState.ok,
    asap: const AsapOk(minutes: 45, transfer: true),
    days: [
      SlotDay(
        day: SlotDayKind.today,
        date: DateTime(2026, 12, 22),
        slots: [
          TimeSlot(
            start: DateTime.utc(2026, 12, 22, 21, 30),
            from: 1410,
            to: 0,
            transfer: true,
          ),
        ],
      ),
    ],
    transfers: const [PaymentMethod.vodafoneCash],
  );

  setUp(() {
    remote = _MockRemoteDataSource();
    repository = CheckoutRepositoryImpl(remote);
  });

  group('CheckoutRepositoryImpl', () {
    group('options', () {
      Future<ApiResult<CheckoutOptions>> act() =>
          repository.options(method: CheckoutMethod.delivery, areaId: 'city-c');

      setUp(() {
        when(() => remote.options(any())).thenAnswer((_) async => answer);
      });

      test('should send the request of the method and area', () async {
        // Act
        await act();

        // Assert
        final request = verify(() => remote.options(captureAny()))
            .captured
            .single;
        expect(request, {'type': 'delivery', 'areaId': 'city-c'});
      });

      test('should send only the type when the method is pickup', () async {
        // Act
        await repository.options(method: CheckoutMethod.pickup);

        // Assert
        final request = verify(() => remote.options(captureAny()))
            .captured
            .single;
        expect(request, {'type': 'pickup'});
      });

      test('should return the options when the answer is read', () async {
        // Act
        final result = await act();

        // Assert
        expect(result, ApiSuccess<CheckoutOptions>(options));
      });

      test(
        'should return ServerFailure when the answer has an unknown place',
        () async {
          // Arrange
          when(() => remote.options(any()))
              .thenAnswer((_) async => {...answer, 'place': 'open'});

          // Act
          final result = await act();

          // Assert
          expect(result, const ApiFailure<CheckoutOptions>(ServerFailure()));
        },
      );

      test(
        'should return ServerFailure when the answer misses a field',
        () async {
          // Arrange
          when(() => remote.options(any()))
              .thenAnswer((_) async => {...answer}..remove('days'));

          // Act
          final result = await act();

          // Assert
          expect(result, const ApiFailure<CheckoutOptions>(ServerFailure()));
        },
      );

      test(
        'should return ServerFailure when the answer is not a map',
        () async {
          // Arrange
          when(() => remote.options(any())).thenAnswer((_) async => 'ok');

          // Act
          final result = await act();

          // Assert
          expect(result, const ApiFailure<CheckoutOptions>(ServerFailure()));
        },
      );

      for (final (code, failure) in <(String, Failure)>[
        ('unavailable', const NetworkFailure()),
        ('deadline-exceeded', const NetworkFailure()),
        ('permission-denied', const PermissionFailure()),
        ('unauthenticated', const ServerFailure()),
        ('invalid-argument', const ServerFailure()),
        ('internal', const ServerFailure()),
      ]) {
        test('should return $failure when the call fails with $code', () async {
          // Arrange
          when(() => remote.options(any())).thenThrow(_callableError(code));

          // Act
          final result = await act();

          // Assert
          expect(result, ApiFailure<CheckoutOptions>(failure));
        });
      }

      for (final (platform, code, failure)
          in <(TargetPlatform, String, Failure)>[
            (TargetPlatform.android, 'unavailable', const NetworkFailure()),
            (TargetPlatform.iOS, 'unknown', const NetworkFailure()),
            (TargetPlatform.android, 'unknown', const ServerFailure()),
          ]) {
        test('should return $failure when the call fails with $code on '
            '${platform.name}', () async {
          // Arrange
          debugDefaultTargetPlatformOverride = platform;
          addTearDown(() => debugDefaultTargetPlatformOverride = null);
          when(() => remote.options(any())).thenThrow(_callableError(code));

          // Act
          final result = await act();

          // Assert
          expect(result, ApiFailure<CheckoutOptions>(failure));
        });
      }

      test(
        'should return ServerFailure when an unknown exception is thrown',
        () async {
          // Arrange
          when(() => remote.options(any())).thenThrow(Exception('unknown'));

          // Act
          final result = await act();

          // Assert
          expect(result, const ApiFailure<CheckoutOptions>(ServerFailure()));
        },
      );
    });

    group('newOrderId', () {
      test('should throw UnimplementedError until task 13', () {
        // Act + Assert
        expect(repository.newOrderId, throwsUnimplementedError);
      });
    });
  });
}
