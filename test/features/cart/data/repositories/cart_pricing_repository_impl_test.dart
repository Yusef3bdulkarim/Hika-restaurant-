import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/exceptions.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/storage/local_storage.dart';
import 'package:hika_app/features/cart/data/data_sources/cart_pricing_local_data_source.dart';
import 'package:hika_app/features/cart/data/data_sources/cart_pricing_remote_data_source.dart';
import 'package:hika_app/features/cart/data/models/cart_preview_model.dart';
import 'package:hika_app/features/cart/data/repositories/cart_pricing_repository_impl.dart';
import 'package:hika_app/features/cart/domain/entities/bill_rules.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_bill.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/offers/domain/entities/promo_code.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockRemoteDataSource extends Mock
    implements CartPricingRemoteDataSource {}

class _MockLocalDataSource extends Mock implements CartPricingLocalDataSource {}

class _MockSharedPreferencesAsync extends Mock
    implements SharedPreferencesAsync {}

/// A callable error as the plugin builds it from an `HttpsError`.
FirebaseFunctionsException _callableError(String code) =>
    // The constructor is protected: only the plugin builds it in the app.
    // ignore: invalid_use_of_protected_member
    FirebaseFunctionsException(message: code, code: code);

void main() {
  late _MockRemoteDataSource remote;
  late _MockLocalDataSource local;
  late CartPricingRepositoryImpl repository;

  final pizza = ItemLine(
    itemId: 'margherita',
    name: 'بيتزا مارجريتا',
    qty: 2,
    unitPrice: 130,
  );
  final fries = ItemLine(itemId: 'fries', name: 'بطاطس', qty: 1, unitPrice: 40);
  final cart = Cart(lines: [pizza, fries], promoCode: 'HIKA20');

  Map<Object?, Object?> lineJson(CartLine line) => {
    'key': line.key,
    'status': 'ok',
    'unitPrice': line.unitPrice,
    'oldUnitPrice': null,
    'outItemId': null,
  };

  /// A server answer for [lines], with maps as the plugin can give them.
  Map<Object?, Object?> answer(List<CartLine> lines) => {
    'lines': <Object?>[for (final line in lines) lineJson(line)],
    'subtotal': 300,
    'code': <Object?, Object?>{
      'code': 'HIKA20',
      'state': 'applied',
      'discount': 50,
    },
    'codeRule': <Object?, Object?>{
      'type': 'amount',
      'value': 50,
      'maxDiscount': null,
      'minOrder': null,
      'endsAt': '2026-12-31T22:00:00.000Z',
    },
    'freeDelivery': null,
    'balance': null,
    'points': null,
    'earn': <Object?, Object?>{'rate': 3, 'pointsPerPound': 20},
    'deliveryFee': null,
    'delivery': null,
    'savings': 50,
    'total': 250,
  };

  final rule = CodeRule(
    value: const AmountOff(50),
    minOrder: null,
    endsAt: DateTime.utc(2026, 12, 31, 22).toLocal(),
  );
  const earn = EarnRate(rate: 3, pointsPerPound: 20);
  final preview = CartPreview(
    lines: {
      pizza.key: const LineOk(unitPrice: 130),
      fries.key: const LineOk(unitPrice: 40),
    },
    subtotal: 300,
    code: const CodeApplied(code: 'HIKA20', discount: 50),
    codeRule: rule,
    freeDelivery: null,
    balance: null,
    points: null,
    earn: earn,
    deliveryFee: null,
    delivery: null,
    savings: 50,
    total: 250,
  );
  final priced = PricedCart(
    cart: cart,
    useBalance: true,
    areaId: null,
    preview: preview,
  );

  /// [answer] priced with [areaId].
  Map<Object?, Object?> answerFor(String areaId) => answer([pizza, fries])
    ..['deliveryFee'] = 25
    ..['delivery'] = <Object?, Object?>{
      'areaId': areaId,
      'state': 'ok',
      'fee': 25,
      'free': false,
    };

  setUp(() {
    remote = _MockRemoteDataSource();
    local = _MockLocalDataSource();
    repository = CartPricingRepositoryImpl(remote, local);
  });

  group('CartPricingRepositoryImpl', () {
    group('preview', () {
      void stubAnswer(Object? response) =>
          when(() => remote.preview(any())).thenAnswer((_) async => response);

      Future<ApiResult<CartPreview>> act({String? areaId}) => repository
          .preview(uid: 'u1', cart: cart, useBalance: true, areaId: areaId);

      setUp(() {
        stubAnswer(answer([pizza, fries]));
        when(() => local.write(any(), any())).thenAnswer((_) async {});
      });

      for (final areaId in ['city-c', null]) {
        test(
          'should send the request of the cart when the area is $areaId',
          () async {
            // Act
            await act(areaId: areaId);

            // Assert
            final request = verify(() => remote.preview(captureAny()))
                .captured
                .single;
            expect(
              request,
              previewRequestToJson(cart, useBalance: true, areaId: areaId),
            );
          },
        );
      }

      test(
        'should return the preview when the answer is for the area sent',
        () async {
          // Arrange
          stubAnswer(answerFor('city-c'));

          // Act
          final result = await act(areaId: 'city-c');

          // Assert
          expect(
            result,
            isA<ApiSuccess<CartPreview>>().having(
              (success) => success.data.delivery,
              'delivery',
              const DeliveryPriced(areaId: 'city-c', fee: 25, isFree: false),
            ),
          );
        },
      );

      test('should store the area with the answer when one was sent', () async {
        // Arrange
        stubAnswer(answerFor('city-c'));

        // Act
        await act(areaId: 'city-c');

        // Assert
        final stored = verify(() => local.write('u1', captureAny()))
            .captured
            .single;
        expect(
          stored,
          pricedCartToJson(cart, true, 'city-c', answerFor('city-c')),
        );
      });

      for (final (reason, sent, response) in [
        ('is for another area', 'city-c', answerFor('village-a')),
        ('has a delivery and no area was sent', null, answerFor('city-c')),
        (
          'has no delivery and an area was sent',
          'city-c',
          answer([pizza, fries]),
        ),
      ]) {
        test('should return ServerFailure when the answer $reason', () async {
          // Arrange
          stubAnswer(response);

          // Act
          final result = await act(areaId: sent);

          // Assert
          expect(result, const ApiFailure<CartPreview>(ServerFailure()));
        });

        test('should store nothing when the answer $reason', () async {
          // Arrange
          stubAnswer(response);

          // Act
          await act(areaId: sent);

          // Assert
          verifyZeroInteractions(local);
        });
      }

      test('should not hide a bug when an Error is thrown', () {
        // Arrange
        when(() => remote.preview(any())).thenThrow(StateError('bug'));

        // Act and Assert
        expect(act(), throwsStateError);
      });

      test('should return the preview when the answer is valid', () async {
        // Act
        final result = await act();

        // Assert
        expect(result, ApiSuccess(preview));
      });

      test(
        'should store the raw answer with what it priced when it is valid',
        () async {
          // Act
          await act();

          // Assert
          final stored = verify(() => local.write('u1', captureAny()))
              .captured
              .single;
          expect(
            stored,
            pricedCartToJson(cart, true, null, answer([pizza, fries])),
          );
        },
      );

      test('should still return the preview when storing it fails', () async {
        // Arrange
        when(() => local.write(any(), any()))
            .thenThrow(const CacheException('disk error'));

        // Act
        final result = await act();

        // Assert
        expect(result, ApiSuccess(preview));
      });

      for (final (code, failure) in <(String, Failure)>[
        ('unavailable', const NetworkFailure()),
        ('deadline-exceeded', const NetworkFailure()),
        ('unauthenticated', const ServerFailure()),
        ('failed-precondition', const ServerFailure()),
        ('invalid-argument', const ServerFailure()),
        ('internal', const ServerFailure()),
      ]) {
        test('should return $failure when the call fails with $code', () async {
          // Arrange
          when(() => remote.preview(any())).thenThrow(_callableError(code));

          // Act
          final result = await act();

          // Assert
          expect(result, ApiFailure<CartPreview>(failure));
        });
      }

      for (final (platform, code, failure)
          in <(TargetPlatform, String, Failure)>[
            (TargetPlatform.iOS, 'unknown', const NetworkFailure()),
            (TargetPlatform.iOS, 'internal', const ServerFailure()),
            (TargetPlatform.android, 'unknown', const ServerFailure()),
          ]) {
        test('should return $failure when the call fails with $code on '
            '${platform.name}', () async {
          // Arrange
          debugDefaultTargetPlatformOverride = platform;
          addTearDown(() => debugDefaultTargetPlatformOverride = null);
          when(() => remote.preview(any())).thenThrow(_callableError(code));

          // Act
          final result = await act();

          // Assert
          expect(result, ApiFailure<CartPreview>(failure));
        });
      }

      test(
        'should return ServerFailure when an unknown exception is thrown',
        () async {
          // Arrange
          when(() => remote.preview(any())).thenThrow(Exception('unknown'));

          // Act
          final result = await act();

          // Assert
          expect(result, const ApiFailure<CartPreview>(ServerFailure()));
        },
      );

      test('should store nothing when the call fails', () async {
        // Arrange
        when(() => remote.preview(any()))
            .thenThrow(_callableError('unavailable'));

        // Act
        await act();

        // Assert
        verifyZeroInteractions(local);
      });

      for (final (reason, response) in <(String, Object?)>[
        ('is null', null),
        ('misses a required field', answer([pizza, fries])..remove('total')),
        (
          'has an unknown code state',
          answer([pizza, fries])
            ..['code'] = {'code': 'HIKA20', 'state': 'paused'},
        ),
        ('has the lines out of order', answer([fries, pizza])),
        ('misses a line', answer([pizza])),
        (
          'has a line that is not in the cart',
          answer([
            pizza,
            fries,
            ItemLine(itemId: 'cola', name: 'كولا', qty: 1, unitPrice: 20),
          ]),
        ),
      ]) {
        test('should return ServerFailure when the answer $reason', () async {
          // Arrange
          stubAnswer(response);

          // Act
          final result = await act();

          // Assert
          expect(result, const ApiFailure<CartPreview>(ServerFailure()));
        });

        test('should store nothing when the answer $reason', () async {
          // Arrange
          stubAnswer(response);

          // Act
          await act();

          // Assert
          verifyZeroInteractions(local);
        });
      }
    });

    Map<String, dynamic> stored() => {
      ...pricedCartToJson(cart, true, null, answer([pizza, fries])),
    };

    group('lastPreview', () {
      test('should return null when nothing is stored', () async {
        // Arrange
        when(() => local.read('u1')).thenAnswer((_) async => null);

        // Act
        final result = await repository.lastPreview('u1');

        // Assert
        expect(result, const ApiSuccess<PricedCart?>(null));
      });

      for (final (reason, value) in <(String, Object)>[
        ('a required field is missing', stored()..remove('useBalance')),
        ('it has no area key as in E5', stored()..remove('areaId')),
        (
          'the answer does not parse',
          stored()..['response'] = (answer([pizza])..remove('code')),
        ),
        (
          'a cart line qty is 0',
          stored()
            ..['cart'] = {
              'lines': [
                {
                  'type': 'item',
                  'itemId': 'margherita',
                  'name': 'بيتزا مارجريتا',
                  'addonIds': <String>[],
                  'flavors': <String, dynamic>{},
                  'qty': 0,
                  'unitPrice': 130,
                },
              ],
            },
        ),
        (
          'the answer is from before the rules',
          stored()
            ..['response'] = (answer([pizza, fries])
              ..remove('codeRule')
              ..remove('earn')),
        ),
        ('the value is not a map', 'pricing'),
      ]) {
        test('should remove it and return null when $reason', () async {
          // Arrange
          when(() => local.read('u1')).thenAnswer((_) async => value);
          when(() => local.remove('u1')).thenAnswer((_) async {});

          // Act
          final result = await repository.lastPreview('u1');

          // Assert
          expect(result, const ApiSuccess<PricedCart?>(null));
          verify(() => local.remove('u1')).called(1);
        });
      }

      test(
        'should still return null when removing a bad value fails',
        () async {
          // Arrange
          when(() => local.read('u1')).thenAnswer((_) async => 'pricing');
          when(() => local.remove('u1'))
              .thenThrow(const CacheException('disk error'));

          // Act
          final result = await repository.lastPreview('u1');

          // Assert
          expect(result, const ApiSuccess<PricedCart?>(null));
        },
      );

      test('should return CacheFailure when the read fails', () async {
        // Arrange
        when(() => local.read('u1'))
            .thenThrow(const CacheException('disk error'));

        // Act
        final result = await repository.lastPreview('u1');

        // Assert
        expect(result, const ApiFailure<PricedCart?>(CacheFailure()));
        verifyNever(() => local.remove(any()));
      });
    });

    group('lastRules', () {
      test(
        'should return the rules of the last answer when one is stored',
        () async {
          // Arrange
          when(() => local.read('u1')).thenAnswer((_) async => stored());

          // Act
          final result = await repository.lastRules('u1');

          // Assert
          expect(
            result,
            ApiSuccess<BillRules?>(
              BillRules(
                balance: null,
                earn: earn,
                code: GoodCode(code: 'HIKA20', rule: rule),
              ),
            ),
          );
        },
      );

      test('should return null when nothing is stored', () async {
        // Arrange
        when(() => local.read('u1')).thenAnswer((_) async => null);

        // Act
        final result = await repository.lastRules('u1');

        // Assert
        expect(result, const ApiSuccess<BillRules?>(null));
      });

      test('should remove the answer and return null when it is from before '
          'the rules', () async {
        // Arrange
        final old = answer([pizza, fries])
          ..remove('codeRule')
          ..remove('earn');
        when(() => local.read('u1'))
            .thenAnswer((_) async => stored()..['response'] = old);
        when(() => local.remove('u1')).thenAnswer((_) async {});

        // Act
        final result = await repository.lastRules('u1');

        // Assert
        expect(result, const ApiSuccess<BillRules?>(null));
        verify(() => local.remove('u1')).called(1);
      });

      test('should return CacheFailure when the read fails', () async {
        // Arrange
        when(() => local.read('u1'))
            .thenThrow(const CacheException('disk error'));

        // Act
        final result = await repository.lastRules('u1');

        // Assert
        expect(result, const ApiFailure<BillRules?>(CacheFailure()));
      });
    });

    group('on the real storage', () {
      late _MockSharedPreferencesAsync prefs;

      setUp(() {
        prefs = _MockSharedPreferencesAsync();
        repository = CartPricingRepositoryImpl(
          remote,
          CartPricingLocalDataSource(LocalStorage(prefs)),
        );
      });

      test('should read back the last preview when one was stored', () async {
        // Arrange
        final values = <String, String>{};
        when(() => prefs.setString(any(), any())).thenAnswer((call) async {
          values[call.positionalArguments[0] as String] =
              call.positionalArguments[1] as String;
        });
        when(() => prefs.getString('pricing_u1'))
            .thenAnswer((_) async => values['pricing_u1']);
        when(() => remote.preview(any()))
            .thenAnswer((_) async => answer([pizza, fries]));
        await repository.preview(
          uid: 'u1',
          cart: cart,
          useBalance: true,
          areaId: null,
        );

        // Act
        final result = await repository.lastPreview('u1');

        // Assert
        expect(result, ApiSuccess<PricedCart?>(priced));
      });

      test(
        'should remove it and return null when the value is not JSON',
        () async {
          // Arrange
          when(() => prefs.getString('pricing_u1'))
              .thenAnswer((_) async => '{"cart":');
          when(() => prefs.remove('pricing_u1')).thenAnswer((_) async {});

          // Act
          final result = await repository.lastPreview('u1');

          // Assert
          expect(result, const ApiSuccess<PricedCart?>(null));
          verify(() => prefs.remove('pricing_u1')).called(1);
        },
      );
    });
  });
}
