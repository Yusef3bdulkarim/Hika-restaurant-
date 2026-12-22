import 'dart:convert';
import 'dart:io';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/features/cart/data/models/cart_preview_model.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/checkout/data/data_sources/checkout_remote_data_source.dart';
import 'package:hika_app/features/checkout/data/repositories/checkout_repository_impl.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_options.dart';
import 'package:hika_app/features/checkout/domain/entities/order_request.dart';
import 'package:hika_app/features/checkout/domain/entities/place_order_result.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/orders/domain/entities/order.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemoteDataSource extends Mock implements CheckoutRemoteDataSource {}

/// A callable error as the plugin builds it from an `HttpsError`.
FirebaseFunctionsException _callableError(String code, [Object? details]) =>
    // The constructor is protected: only the plugin builds it in the app.
    // ignore: invalid_use_of_protected_member
    FirebaseFunctionsException(message: code, code: code, details: details);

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

  /// The clock of the repository: tests move it.
  var now = DateTime(2026, 12, 22, 12);

  setUp(() {
    now = DateTime(2026, 12, 22, 12);
    remote = _MockRemoteDataSource();
    repository = CheckoutRepositoryImpl(remote, clock: () => now);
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

    group('options kept answers', () {
      /// The same answer with another ASAP wait: tells two answers apart.
      final laterAnswer = <Object?, Object?>{
        ...answer,
        'asap': <Object?, Object?>{
          'state': 'ok',
          'minutes': 60,
          'transfer': true,
        },
      };
      final laterOptions = CheckoutOptions(
        place: options.place,
        asap: const AsapOk(minutes: 60, transfer: true),
        days: options.days,
        transfers: options.transfers,
      );

      Future<ApiResult<CheckoutOptions>> act({bool fresh = false}) =>
          repository.options(
            method: CheckoutMethod.delivery,
            areaId: 'city-c',
            fresh: fresh,
          );

      setUp(() {
        when(() => remote.options(any())).thenAnswer((_) async => answer);
      });

      test('should not call again when the same method and area are asked '
          'before 30 minutes', () async {
        // Arrange
        await act();
        when(() => remote.options(any())).thenAnswer((_) async => laterAnswer);
        now = now.add(const Duration(minutes: 29, seconds: 59));

        // Act
        final result = await act();

        // Assert
        expect(result, ApiSuccess<CheckoutOptions>(options));
        verify(() => remote.options(any())).called(1);
      });

      test(
        'should call once more when the kept answer is 30 minutes old',
        () async {
          // Arrange
          await act();
          when(() => remote.options(any()))
              .thenAnswer((_) async => laterAnswer);
          now = now.add(const Duration(minutes: 30));

          // Act
          final result = await act();

          // Assert
          expect(result, ApiSuccess<CheckoutOptions>(laterOptions));
          verify(() => remote.options(any())).called(2);
        },
      );

      test(
        'should keep the answer per area and leave the first one kept',
        () async {
          // Arrange
          await act();
          when(() => remote.options(any()))
              .thenAnswer((_) async => laterAnswer);

          // Act
          final other = await repository.options(
            method: CheckoutMethod.delivery,
            areaId: 'city-d',
          );
          final first = await act();

          // Assert
          expect(other, ApiSuccess<CheckoutOptions>(laterOptions));
          expect(first, ApiSuccess<CheckoutOptions>(options));
          verify(() => remote.options(any())).called(2);
        },
      );

      test(
        'should keep the pickup answer apart from the delivery one',
        () async {
          // Arrange
          await act();
          when(() => remote.options(any()))
              .thenAnswer((_) async => laterAnswer);

          // Act
          final pickup = await repository.options(
            method: CheckoutMethod.pickup,
          );
          final delivery = await act();

          // Assert
          expect(pickup, ApiSuccess<CheckoutOptions>(laterOptions));
          expect(delivery, ApiSuccess<CheckoutOptions>(options));
          verify(() => remote.options(any())).called(2);
        },
      );

      test(
        'should call once and replace the kept answer when fresh is set',
        () async {
          // Arrange
          await act();
          when(() => remote.options(any()))
              .thenAnswer((_) async => laterAnswer);

          // Act
          final fresh = await act(fresh: true);
          final kept = await act();

          // Assert
          expect(fresh, ApiSuccess<CheckoutOptions>(laterOptions));
          expect(kept, ApiSuccess<CheckoutOptions>(laterOptions));
          verify(() => remote.options(any())).called(2);
        },
      );

      test('should not keep a failure', () async {
        // Arrange
        when(() => remote.options(any()))
            .thenThrow(_callableError('unavailable'));
        await act();
        when(() => remote.options(any())).thenAnswer((_) async => answer);

        // Act
        final result = await act();

        // Assert
        expect(result, ApiSuccess<CheckoutOptions>(options));
        verify(() => remote.options(any())).called(2);
      });

      test('should leave the kept answer when a fresh call fails', () async {
        // Arrange
        await act();
        when(() => remote.options(any()))
            .thenThrow(_callableError('unavailable'));

        // Act
        final failed = await act(fresh: true);
        final kept = await act();

        // Assert
        expect(failed, const ApiFailure<CheckoutOptions>(NetworkFailure()));
        expect(kept, ApiSuccess<CheckoutOptions>(options));
        verify(() => remote.options(any())).called(2);
      });

      test('should leave the kept answer when the call after 30 minutes '
          'fails', () async {
        // Arrange
        await act();
        when(() => remote.options(any()))
            .thenThrow(_callableError('unavailable'));
        now = now.add(const Duration(minutes: 30));

        // Act
        final failed = await act();
        final kept = await act(fresh: true);

        // Assert
        expect(failed, const ApiFailure<CheckoutOptions>(NetworkFailure()));
        expect(kept, const ApiFailure<CheckoutOptions>(NetworkFailure()));
        verify(() => remote.options(any())).called(3);
      });
    });

    group('newOrderId', () {
      test('should return the id of the data source', () {
        // Arrange
        when(() => remote.newOrderId()).thenReturn('order-new');

        // Act + Assert
        expect(repository.newOrderId(), 'order-new');
      });
    });

    group('place', () {
      // The lines of the `preview_response` fixture, with the dev menu ids.
      final pizza = ItemLine(
        itemId: 'pizza-tuna',
        name: 'بيتزا تونة',
        size: SizeKey.medium,
        addonIds: const ['ranch-sauce', 'extra-olives'],
        note: 'من غير بصل',
        qty: 2,
        unitPrice: 185,
      );
      final meal = MealLine(
        mealId: 'combo-night',
        name: 'كومبو السهرة',
        picks: const [
          MealPick(itemId: 'pizza-mixed-meat', size: SizeKey.medium),
          MealPick(itemId: 'extra-cheese-fries'),
          MealPick(itemId: 'extra-ranch-sauce'),
        ],
        qty: 1,
        unitPrice: 265,
      );

      OrderRequest request({TimeChoice time = const AsapChoice()}) =>
          OrderRequest(
            id: 'order-1',
            lines: [pizza, meal],
            promoCode: 'HIKA20',
            useBalance: true,
            method: CheckoutMethod.pickup,
            addressId: null,
            time: time,
            phone: '01012345678',
            payment: PaymentMethod.cash,
            seen: const SeenBill(discount: 50, deliveryFee: null, balance: 100),
          );

      Map<String, dynamic> bill() => jsonDecode(
        File('test/fixtures/cart/preview_response.json').readAsStringSync(),
      ) as Map<String, dynamic>;

      /// A `changed` answer with maps as the plugin can give them.
      Map<Object?, Object?> changedAnswer() => <Object?, Object?>{
        'result': 'changed',
        'bill': <Object?, Object?>{
          ...bill(),
          'lines': <Object?>[
            for (final line in bill()['lines'] as List<Object?>)
              <Object?, Object?>{...line! as Map<String, dynamic>},
          ],
        },
        'time': 'ended',
        'transferOff': null,
      };

      Future<ApiResult<PlaceOrderResult>> act() => repository.place(request());

      setUp(() {
        when(() => remote.appVersion).thenReturn('1.2.0');
        when(() => remote.place(any())).thenAnswer(
          (_) async => <Object?, Object?>{
            'result': 'placed',
            'number': 1042,
            'status': 'received',
          },
        );
      });

      test('should send the request with the app version', () async {
        // Act
        await act();

        // Assert
        final json =
            verify(() => remote.place(captureAny())).captured.single
                as Map<String, dynamic>;
        expect(json['id'], 'order-1');
        expect(json['appVersion'], '1.2.0');
        expect((json['lines'] as List<Object?>).length, 2);
      });

      test('should return OrderPlaced when the answer is placed', () async {
        // Act
        final result = await act();

        // Assert
        expect(
          result,
          const ApiSuccess<PlaceOrderResult>(
            OrderPlaced(number: 1042, status: OrderStatus.received),
          ),
        );
      });

      test('should return OrderChanged when the answer is changed', () async {
        // Arrange
        when(() => remote.place(any()))
            .thenAnswer((_) async => changedAnswer());

        // Act
        final result = await act();

        // Assert
        expect(
          result,
          ApiSuccess<PlaceOrderResult>(
            OrderChanged(
              preview: cartPreviewFromJson(bill()),
              time: TimeLostReason.asapEnded,
              transferOff: null,
            ),
          ),
        );
      });

      for (final (reason, refusal) in <(String, OrderRefusal)>[
        ('profile', const ProfileMissing()),
        ('maintenance', const UnderMaintenance()),
        ('update', const UpdateNeeded()),
        ('addressMissing', const AddressGone()),
      ]) {
        test('should return OrderRefused when the reason is $reason', () async {
          // Arrange
          when(() => remote.place(any())).thenThrow(
            _callableError('failed-precondition', {'reason': reason}),
          );

          // Act
          final result = await act();

          // Assert
          expect(result, ApiSuccess<PlaceOrderResult>(OrderRefused(refusal)));
        });
      }

      test('should return TransferWaiting with the order id when another '
          'transfer is waiting', () async {
        // Arrange
        when(() => remote.place(any())).thenThrow(
          _callableError('failed-precondition', {
            'reason': 'transferWaiting',
            'orderId': 'order-0',
          }),
        );

        // Act
        final result = await act();

        // Assert
        expect(
          result,
          const ApiSuccess<PlaceOrderResult>(
            OrderRefused(TransferWaiting(orderId: 'order-0')),
          ),
        );
      });

      for (final (shape, details) in <(String, Object?)>[
        ('no orderId', {'reason': 'transferWaiting'}),
        ('a null orderId', {'reason': 'transferWaiting', 'orderId': null}),
        ('an empty orderId', {'reason': 'transferWaiting', 'orderId': ''}),
        (
          'an orderId that is not a string',
          {'reason': 'transferWaiting', 'orderId': 7},
        ),
      ]) {
        test(
          'should return ServerFailure when transferWaiting has $shape',
          () async {
            // Arrange
            when(() => remote.place(any()))
                .thenThrow(_callableError('failed-precondition', details));

            // Act
            final result = await act();

            // Assert
            expect(result, const ApiFailure<PlaceOrderResult>(ServerFailure()));
          },
        );
      }

      for (final (shape, details) in <(String, Object?)>[
        ('an unknown reason', {'reason': 'closed'}),
        ('no details', null),
        ('details that are not a map', 'profile'),
        ('details without a reason', <String, Object?>{}),
      ]) {
        test(
          'should return ServerFailure when failed-precondition has $shape',
          () async {
            // Arrange
            when(() => remote.place(any()))
                .thenThrow(_callableError('failed-precondition', details));

            // Act
            final result = await act();

            // Assert
            expect(result, const ApiFailure<PlaceOrderResult>(ServerFailure()));
          },
        );
      }

      for (final (code, failure) in <(String, Failure)>[
        ('invalid-argument', const ServerFailure()),
        ('unauthenticated', const ServerFailure()),
        ('permission-denied', const PermissionFailure()),
        ('not-found', const NotFoundFailure()),
        ('resource-exhausted', const RateLimitFailure()),
      ]) {
        test('should return $failure when the call fails with $code', () async {
          // Arrange
          when(() => remote.place(any())).thenThrow(_callableError(code));

          // Act
          final result = await act();

          // Assert
          expect(result, ApiFailure<PlaceOrderResult>(failure));
        });
      }

      for (final (platform, code) in <(TargetPlatform, String)>[
        (TargetPlatform.android, 'deadline-exceeded'),
        (TargetPlatform.android, 'unavailable'),
        (TargetPlatform.android, 'unknown'),
        (TargetPlatform.iOS, 'unknown'),
        (TargetPlatform.android, 'internal'),
        (TargetPlatform.android, 'aborted'),
      ]) {
        test('should return OrderUnsure when the call fails with $code on '
            '${platform.name}', () async {
          // Arrange
          debugDefaultTargetPlatformOverride = platform;
          addTearDown(() => debugDefaultTargetPlatformOverride = null);
          when(() => remote.place(any())).thenThrow(_callableError(code));

          // Act
          final result = await act();

          // Assert
          expect(result, const ApiSuccess<PlaceOrderResult>(OrderUnsure()));
        });
      }

      for (final (shape, answer) in <(String, Object?)>[
        ('an unknown result', {'result': 'queued'}),
        (
          'a placed answer without a number',
          {'result': 'placed', 'status': 'received'},
        ),
        ('an answer that is not a map', 'placed'),
        ('a null answer', null),
      ]) {
        test('should return OrderUnsure when the answer is $shape', () async {
          // Arrange
          when(() => remote.place(any())).thenAnswer((_) async => answer);

          // Act
          final result = await act();

          // Assert
          expect(result, const ApiSuccess<PlaceOrderResult>(OrderUnsure()));
        });
      }

      test('should return OrderUnsure when the bill has other lines than the '
          'ones sent', () async {
        // Arrange
        final answer = changedAnswer();
        ((answer['bill']! as Map<Object?, Object?>)['lines']! as List<Object?>)
            .removeLast();
        when(() => remote.place(any())).thenAnswer((_) async => answer);

        // Act
        final result = await act();

        // Assert
        expect(result, const ApiSuccess<PlaceOrderResult>(OrderUnsure()));
      });

      test(
        'should return OrderUnsure when a plain exception is thrown',
        () async {
          // Arrange
          when(() => remote.place(any())).thenThrow(Exception('lost'));

          // Act
          final result = await act();

          // Assert
          expect(result, const ApiSuccess<PlaceOrderResult>(OrderUnsure()));
        },
      );

      test('should throw ArgumentError and send nothing when the request has '
          'no time', () async {
        // Act + Assert
        await expectLater(
          () => repository.place(request(time: const NoTime(lost: null))),
          throwsArgumentError,
        );
        verifyNever(() => remote.place(any()));
      });
    });
  });
}
