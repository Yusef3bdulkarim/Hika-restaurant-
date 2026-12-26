import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/firebase/functions_provider.dart';
import 'package:hika_app/features/cart/data/data_sources/cart_pricing_remote_data_source.dart';
import 'package:mocktail/mocktail.dart';

class _MockFunctionsProvider extends Mock implements FunctionsProvider {}

class _MockFirebaseFunctions extends Mock implements FirebaseFunctions {}

class _MockHttpsCallable extends Mock implements HttpsCallable {}

class _MockHttpsCallableResult extends Mock
    implements HttpsCallableResult<Object?> {}

void main() {
  const request = <String, dynamic>{'useBalance': true};

  late _MockFirebaseFunctions functions;
  late _MockHttpsCallable callable;
  late _MockHttpsCallableResult callResult;
  late CartPricingRemoteDataSource dataSource;

  setUp(() {
    final provider = _MockFunctionsProvider();
    functions = _MockFirebaseFunctions();
    callable = _MockHttpsCallable();
    callResult = _MockHttpsCallableResult();

    when(() => provider.instance).thenReturn(functions);
    when(() => functions.httpsCallable(any(), options: any(named: 'options')))
        .thenReturn(callable);
    when(() => callable.call<Object?>(any<Object?>()))
        .thenAnswer((_) async => callResult);

    dataSource = CartPricingRemoteDataSource(provider);
  });

  group('CartPricingRemoteDataSource', () {
    group('preview', () {
      test('should call previewCart with a 10-second timeout', () async {
        // Act
        await dataSource.preview(request);

        // Assert
        final options =
            verify(
                  () => functions.httpsCallable(
                    'previewCart',
                    options: captureAny(named: 'options'),
                  ),
                ).captured.single
                as HttpsCallableOptions;
        expect(options.timeout, const Duration(seconds: 10));
      });

      test('should send the request as it is when pricing the cart', () async {
        // Act
        await dataSource.preview(request);

        // Assert
        final payload = verify(
          () => callable.call<Object?>(captureAny<Object?>()),
        ).captured.single;
        expect(payload, same(request));
      });

      test(
        'should return the answer as it comes when the call succeeds',
        () async {
          // Arrange
          final answer = <Object?, Object?>{'total': 485};
          when(() => callResult.data).thenReturn(answer);

          // Act
          final result = await dataSource.preview(request);

          // Assert
          expect(result, same(answer));
        },
      );

      test('should pass the error through when the call fails', () {
        // Arrange
        final error = FirebaseException(
          plugin: 'firebase_functions',
          code: 'unavailable',
        );
        when(() => callable.call<Object?>(any<Object?>())).thenThrow(error);

        // Act + Assert
        expect(dataSource.preview(request), throwsA(same(error)));
      });
    });
  });
}
