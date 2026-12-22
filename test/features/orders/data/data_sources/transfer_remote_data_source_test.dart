import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/firebase/functions_provider.dart';
import 'package:hika_app/features/orders/data/data_sources/transfer_remote_data_source.dart';
import 'package:mocktail/mocktail.dart';

class _MockFunctionsProvider extends Mock implements FunctionsProvider {}

class _MockFirebaseFunctions extends Mock implements FirebaseFunctions {}

class _MockHttpsCallable extends Mock implements HttpsCallable {}

class _MockHttpsCallableResult<T> extends Mock
    implements HttpsCallableResult<T> {}

void main() {
  late _MockFirebaseFunctions functions;
  late TransferRemoteDataSource dataSource;

  final callError = FirebaseException(
    plugin: 'firebase_functions',
    code: 'unavailable',
  );

  setUp(() {
    final provider = _MockFunctionsProvider();
    functions = _MockFirebaseFunctions();
    when(() => provider.instance).thenReturn(functions);
    dataSource = TransferRemoteDataSource(provider);
  });

  // Only the named callable is stubbed: a call to any other fails the test.
  _MockHttpsCallable stubVoidCallable(String name) {
    final callable = _MockHttpsCallable();
    when(() => functions.httpsCallable(name)).thenReturn(callable);
    when(() => callable.call<void>(any<Object?>()))
        .thenAnswer((_) async => _MockHttpsCallableResult<void>());
    return callable;
  }

  group('startUpload', () {
    late _MockHttpsCallable callable;
    late _MockHttpsCallableResult<Object?> result;

    setUp(() {
      callable = _MockHttpsCallable();
      result = _MockHttpsCallableResult<Object?>();
      when(() => functions.httpsCallable('startReceiptUpload'))
          .thenReturn(callable);
      when(() => callable.call<Object?>(any<Object?>()))
          .thenAnswer((_) async => result);
    });

    test('should send only the order id to startReceiptUpload', () async {
      when(() => result.data).thenReturn(null);

      await dataSource.startUpload('o1');

      final payload = verify(
        () => callable.call<Object?>(captureAny<Object?>()),
      ).captured.single;
      expect(payload, {'orderId': 'o1'});
    });

    test('should return the answer data as it comes', () async {
      const answer = {'file': 'receipts/o1/abc.jpg'};
      when(() => result.data).thenReturn(answer);

      expect(await dataSource.startUpload('o1'), same(answer));
    });

    test('should pass the error through when the call fails', () {
      when(() => callable.call<Object?>(any<Object?>())).thenThrow(callError);

      expect(dataSource.startUpload('o1'), throwsA(same(callError)));
    });
  });

  group('submitReceipt', () {
    test(
      'should send the order id, file and sender to submitReceipt',
      () async {
        final callable = stubVoidCallable('submitReceipt');

        await dataSource.submitReceipt(
          orderId: 'o1',
          file: 'receipts/o1/abc.jpg',
          sender: '01012345678',
        );

        final payload = verify(() => callable.call<void>(captureAny<Object?>()))
            .captured
            .single;
        expect(payload, {
          'orderId': 'o1',
          'file': 'receipts/o1/abc.jpg',
          'sender': '01012345678',
        });
      },
    );

    test('should send the sender key as null when there is none', () async {
      final callable = stubVoidCallable('submitReceipt');

      await dataSource.submitReceipt(
        orderId: 'o1',
        file: 'receipts/o1/abc.jpg',
        sender: null,
      );

      final payload =
          verify(() => callable.call<void>(captureAny<Object?>()))
                  .captured
                  .single
              as Map<String, dynamic>;
      expect(payload.containsKey('sender'), isTrue);
      expect(payload, {
        'orderId': 'o1',
        'file': 'receipts/o1/abc.jpg',
        'sender': null,
      });
    });

    test('should pass the error through when the call fails', () {
      final callable = stubVoidCallable('submitReceipt');
      when(() => callable.call<void>(any<Object?>())).thenThrow(callError);

      expect(
        dataSource.submitReceipt(orderId: 'o1', file: 'f', sender: null),
        throwsA(same(callError)),
      );
    });
  });

  group('changePayment', () {
    test('should send the order id and method to changePayment', () async {
      final callable = stubVoidCallable('changePayment');

      await dataSource.changePayment(orderId: 'o1', method: 'instapay');

      final payload = verify(() => callable.call<void>(captureAny<Object?>()))
          .captured
          .single;
      expect(payload, {'orderId': 'o1', 'method': 'instapay'});
    });

    test('should pass the error through when the call fails', () {
      final callable = stubVoidCallable('changePayment');
      when(() => callable.call<void>(any<Object?>())).thenThrow(callError);

      expect(
        dataSource.changePayment(orderId: 'o1', method: 'cash'),
        throwsA(same(callError)),
      );
    });
  });

  group('cancelWaiting', () {
    test('should send only the order id to cancelWaitingOrder', () async {
      final callable = stubVoidCallable('cancelWaitingOrder');

      await dataSource.cancelWaiting('o1');

      final payload = verify(() => callable.call<void>(captureAny<Object?>()))
          .captured
          .single;
      expect(payload, {'orderId': 'o1'});
    });

    test('should pass the error through when the call fails', () {
      final callable = stubVoidCallable('cancelWaitingOrder');
      when(() => callable.call<void>(any<Object?>())).thenThrow(callError);

      expect(dataSource.cancelWaiting('o1'), throwsA(same(callError)));
    });
  });
}
