import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/firebase/firestore_provider.dart';
import 'package:hika_app/core/firebase/functions_provider.dart';
import 'package:hika_app/features/checkout/data/data_sources/checkout_remote_data_source.dart';
import 'package:mocktail/mocktail.dart';
import 'package:package_info_plus/package_info_plus.dart';

class _MockFunctionsProvider extends Mock implements FunctionsProvider {}

class _MockFirebaseFunctions extends Mock implements FirebaseFunctions {}

class _MockHttpsCallable extends Mock implements HttpsCallable {}

class _MockHttpsCallableResult extends Mock
    implements HttpsCallableResult<Object?> {}

class _MockFirestoreProvider extends Mock implements FirestoreProvider {}

class _MockFirebaseFirestore extends Mock implements FirebaseFirestore {}

// cloud_firestore marks these as sealed, but mocktail mocks work at runtime.
// ignore: subtype_of_sealed_class
class _MockCollectionReference extends Mock
    implements CollectionReference<Map<String, dynamic>> {}

// ignore: subtype_of_sealed_class
class _MockDocumentReference extends Mock
    implements DocumentReference<Map<String, dynamic>> {}

class _MockPackageInfo extends Mock implements PackageInfo {}

void main() {
  const request = <String, dynamic>{'type': 'delivery', 'areaId': 'city-c'};
  const order = <String, dynamic>{'id': 'order-1', 'type': 'pickup'};

  late _MockFirebaseFunctions functions;
  late _MockHttpsCallable callable;
  late _MockHttpsCallableResult callResult;
  late _MockCollectionReference orders;
  late _MockPackageInfo packageInfo;
  late CheckoutRemoteDataSource dataSource;

  setUpAll(() {
    registerFallbackValue(HttpsCallableOptions());
  });

  setUp(() {
    final functionsProvider = _MockFunctionsProvider();
    functions = _MockFirebaseFunctions();
    callable = _MockHttpsCallable();
    callResult = _MockHttpsCallableResult();

    when(() => functionsProvider.instance).thenReturn(functions);
    when(() => functions.httpsCallable(any())).thenReturn(callable);
    when(() => functions.httpsCallable(any(), options: any(named: 'options')))
        .thenReturn(callable);
    when(() => callable.call<Object?>(any<Object?>()))
        .thenAnswer((_) async => callResult);

    final firestoreProvider = _MockFirestoreProvider();
    final firestore = _MockFirebaseFirestore();
    orders = _MockCollectionReference();
    when(() => firestoreProvider.instance).thenReturn(firestore);
    when(() => firestore.collection('orders')).thenReturn(orders);

    packageInfo = _MockPackageInfo();

    dataSource = CheckoutRemoteDataSource(
      functionsProvider,
      firestoreProvider,
      packageInfo,
    );
  });

  group('CheckoutRemoteDataSource', () {
    group('appVersion', () {
      test('should return the version of the package', () {
        // Arrange
        when(() => packageInfo.version).thenReturn('1.2.0');

        // Act + Assert
        expect(dataSource.appVersion, '1.2.0');
      });
    });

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

    group('newOrderId', () {
      late _MockDocumentReference newDoc;

      setUp(() {
        newDoc = _MockDocumentReference();
        when(() => newDoc.id).thenReturn('order-new');
        when(() => orders.doc()).thenReturn(newDoc);
      });

      test('should return the id of a new orders doc', () {
        // Act + Assert
        expect(dataSource.newOrderId(), 'order-new');
      });

      test('should only read the id when called, with no write', () {
        // Act
        dataSource.newOrderId();

        // Assert
        verify(() => orders.doc()).called(1);
        verifyNoMoreInteractions(orders);
        verify(() => newDoc.id).called(1);
        verifyNoMoreInteractions(newDoc);
      });
    });

    group('place', () {
      test('should call placeOrder with a 60-second timeout', () async {
        // Act
        await dataSource.place(order);

        // Assert
        final options =
            verify(
                  () => functions.httpsCallable(
                    'placeOrder',
                    options: captureAny(named: 'options'),
                  ),
                ).captured.single
                as HttpsCallableOptions;
        expect(options.timeout, const Duration(seconds: 60));
      });

      test('should send the order as it is when placing it', () async {
        // Act
        await dataSource.place(order);

        // Assert
        final payload = verify(
          () => callable.call<Object?>(captureAny<Object?>()),
        ).captured.single;
        expect(payload, same(order));
      });

      test(
        'should return the answer as it comes when the call succeeds',
        () async {
          // Arrange
          final answer = <Object?, Object?>{'result': 'placed'};
          when(() => callResult.data).thenReturn(answer);

          // Act
          final result = await dataSource.place(order);

          // Assert
          expect(result, same(answer));
        },
      );

      test('should pass the error through when the call fails', () {
        // Arrange
        final error = FirebaseException(
          plugin: 'firebase_functions',
          code: 'deadline-exceeded',
        );
        when(() => callable.call<Object?>(any<Object?>())).thenThrow(error);

        // Act + Assert
        expect(dataSource.place(order), throwsA(same(error)));
      });
    });
  });
}
