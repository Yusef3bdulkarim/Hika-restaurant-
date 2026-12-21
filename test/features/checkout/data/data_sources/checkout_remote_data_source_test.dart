import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/firebase/functions_provider.dart';
import 'package:hika_app/features/checkout/data/data_sources/checkout_remote_data_source.dart';
import 'package:mocktail/mocktail.dart';

class _MockFunctionsProvider extends Mock implements FunctionsProvider {}

class _MockFirebaseFunctions extends Mock implements FirebaseFunctions {}

class _MockHttpsCallable extends Mock implements HttpsCallable {}

class _MockHttpsCallableResult extends Mock
    implements HttpsCallableResult<Object?> {}

void main() {
  const request = <String, dynamic>{'type': 'delivery', 'areaId': 'city-c'};

  late _MockFirebaseFunctions functions;
  late _MockHttpsCallable callable;
  late _MockHttpsCallableResult callResult;
  late CheckoutRemoteDataSource dataSource;

  setUp(() {
    final provider = _MockFunctionsProvider();
    functions = _MockFirebaseFunctions();
    callable = _MockHttpsCallable();
    callResult = _MockHttpsCallableResult();

    when(() => provider.instance).thenReturn(functions);
    when(() => functions.httpsCallable(any())).thenReturn(callable);
    when(() => callable.call<Object?>(any<Object?>()))
        .thenAnswer((_) async => callResult);

    dataSource = CheckoutRemoteDataSource(provider);
  });

  group('CheckoutRemoteDataSource', () {
    group('options', () {
      test('should call checkoutOptions when asking for the options', () async {
        // Act
        await dataSource.options(request);

        // Assert
        verify(() => functions.httpsCallable('checkoutOptions')).called(1);
      });

      test(
        'should send the request as it is when asking for the options',
        () async {
          // Act
          await dataSource.options(request);

          // Assert
          final payload = verify(
            () => callable.call<Object?>(captureAny<Object?>()),
          ).captured.single;
          expect(payload, same(request));
        },
      );

      test(
        'should return the answer as it comes when the call succeeds',
        () async {
          // Arrange
          final answer = <Object?, Object?>{'place': 'ok'};
          when(() => callResult.data).thenReturn(answer);

          // Act
          final result = await dataSource.options(request);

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
        expect(dataSource.options(request), throwsA(same(error)));
      });
    });
  });
}
