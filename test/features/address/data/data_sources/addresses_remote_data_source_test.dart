import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/firebase/firestore_provider.dart';
import 'package:hika_app/core/firebase/functions_provider.dart';
import 'package:hika_app/features/address/data/data_sources/addresses_remote_data_source.dart';
import 'package:mocktail/mocktail.dart';

class _MockFirestoreProvider extends Mock implements FirestoreProvider {}

class _MockFirebaseFirestore extends Mock implements FirebaseFirestore {}

// cloud_firestore v7 marks these as sealed, but mocktail mocks work at runtime.
// ignore: subtype_of_sealed_class
class _MockCollectionReference extends Mock
    implements CollectionReference<Map<String, dynamic>> {}

// ignore: subtype_of_sealed_class
class _MockDocumentReference extends Mock
    implements DocumentReference<Map<String, dynamic>> {}

// ignore: subtype_of_sealed_class
class _MockQuery extends Mock implements Query<Map<String, dynamic>> {}

// ignore: subtype_of_sealed_class
class _MockQuerySnapshot extends Mock
    implements QuerySnapshot<Map<String, dynamic>> {}

// ignore: subtype_of_sealed_class
class _MockQueryDocumentSnapshot extends Mock
    implements QueryDocumentSnapshot<Map<String, dynamic>> {}

class _MockSnapshotMetadata extends Mock implements SnapshotMetadata {}

class _MockFunctionsProvider extends Mock implements FunctionsProvider {}

class _MockFirebaseFunctions extends Mock implements FirebaseFunctions {}

class _MockHttpsCallable extends Mock implements HttpsCallable {}

class _MockHttpsCallableResult extends Mock
    implements HttpsCallableResult<void> {}

typedef _Snapshot = QuerySnapshot<Map<String, dynamic>>;

_Snapshot _snapshot(
  Map<String, Map<String, dynamic>> docs, {
  bool fromCache = false,
}) {
  final metadata = _MockSnapshotMetadata();
  when(() => metadata.isFromCache).thenReturn(fromCache);

  // Built before the stub: mocktail refuses `when` inside a stub response.
  final queryDocs = [
    for (final MapEntry(key: id, value: data) in docs.entries) _doc(id, data),
  ];
  final snapshot = _MockQuerySnapshot();
  when(() => snapshot.metadata).thenReturn(metadata);
  when(() => snapshot.docs).thenReturn(queryDocs);
  return snapshot;
}

QueryDocumentSnapshot<Map<String, dynamic>> _doc(
  String id,
  Map<String, dynamic> data,
) {
  final doc = _MockQueryDocumentSnapshot();
  when(() => doc.id).thenReturn(id);
  when(() => doc.data()).thenReturn(data);
  return doc;
}

void main() {
  late StreamController<_Snapshot> snapshots;
  late _MockCollectionReference addresses;
  late _MockFirebaseFunctions functions;
  late AddressesRemoteDataSource dataSource;

  setUp(() {
    snapshots = StreamController<_Snapshot>();
    addresses = _MockCollectionReference();

    // Only the path users/u1/addresses, oldest first, is stubbed: any other
    // path, order or snapshots option fails every test.
    final provider = _MockFirestoreProvider();
    final firestore = _MockFirebaseFirestore();
    final users = _MockCollectionReference();
    final user = _MockDocumentReference();
    final oldestFirst = _MockQuery();
    when(() => provider.instance).thenReturn(firestore);
    when(() => firestore.collection('users')).thenReturn(users);
    when(() => users.doc('u1')).thenReturn(user);
    when(() => user.collection('addresses')).thenReturn(addresses);
    when(() => addresses.orderBy('createdAt')).thenReturn(oldestFirst);
    when(() => oldestFirst.snapshots(includeMetadataChanges: true))
        .thenAnswer((_) => snapshots.stream);

    final functionsProvider = _MockFunctionsProvider();
    functions = _MockFirebaseFunctions();
    when(() => functionsProvider.instance).thenReturn(functions);

    dataSource = AddressesRemoteDataSource(provider, functionsProvider);
  });

  List<AddressesRaw> collect() {
    final values = <AddressesRaw>[];
    final subscription = dataSource.watchAddresses('u1').listen(values.add);
    addTearDown(subscription.cancel);
    return values;
  }

  group('watchAddresses', () {
    test('should emit the id and data of every doc in query order', () async {
      final values = collect();

      snapshots.add(
        _snapshot({
          'b': {'label': 'home'},
          'a': {'label': 'work'},
        }),
      );
      await pumpEventQueue();

      // Records compare maps by identity, so id and data are checked apart.
      final docs = values.single.addresses;
      expect([for (final doc in docs) doc.id], ['b', 'a']);
      expect(
        [for (final doc in docs) doc.data],
        [
          {'label': 'home'},
          {'label': 'work'},
        ],
      );
    });

    test('should emit again when the server confirms the cache', () async {
      final values = collect();

      snapshots
        ..add(_snapshot({}, fromCache: true))
        ..add(_snapshot({}));
      await pumpEventQueue();

      expect([for (final value in values) value.fromCache], [true, false]);
    });

    test('should convert createdAt when it is a Timestamp', () async {
      final createdAt = DateTime(2026, 12, 20, 9, 30);
      final values = collect();

      snapshots.add(
        _snapshot({
          'a': {'label': 'home', 'createdAt': Timestamp.fromDate(createdAt)},
        }),
      );
      await pumpEventQueue();

      expect(values.single.addresses.single.data, {
        'label': 'home',
        'createdAt': createdAt,
      });
    });

    test(
      'should pass createdAt on unchanged when it is no Timestamp',
      () async {
        final values = collect();

        snapshots.add(
          _snapshot({
            'a': {'label': 'home', 'createdAt': '2026-12-20'},
          }),
        );
        await pumpEventQueue();

        expect(values.single.addresses.single.data, {
          'label': 'home',
          'createdAt': '2026-12-20',
        });
      },
    );

    test('should forward a snapshot error', () async {
      final error = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
      );
      final errors = <Object>[];
      final subscription = dataSource
          .watchAddresses('u1')
          .listen((_) {}, onError: errors.add);
      addTearDown(subscription.cancel);

      snapshots.addError(error);
      await pumpEventQueue();

      expect(errors, [error]);
    });
  });

  group('newId', () {
    late _MockDocumentReference newDoc;

    setUp(() {
      newDoc = _MockDocumentReference();
      when(() => newDoc.id).thenReturn('new-id');
      when(() => addresses.doc()).thenReturn(newDoc);
    });

    test('should return the id of a new doc of the customer', () {
      expect(dataSource.newId('u1'), 'new-id');
    });

    test('should only read the id when called, with no write', () {
      dataSource.newId('u1');

      verify(() => newDoc.id).called(1);
      verifyNoMoreInteractions(newDoc);
    });
  });

  // Only the named callable is stubbed: a call to any other fails the test.
  _MockHttpsCallable stubCallable(String name) {
    final callable = _MockHttpsCallable();
    when(() => functions.httpsCallable(name)).thenReturn(callable);
    when(() => callable.call<void>(any<Object?>()))
        .thenAnswer((_) async => _MockHttpsCallableResult());
    return callable;
  }

  final callError = FirebaseException(
    plugin: 'firebase_functions',
    code: 'unavailable',
  );

  group('save', () {
    const request = <String, dynamic>{'id': 'a1', 'label': 'home'};

    test('should send the request as it is to saveAddress', () async {
      final callable = stubCallable('saveAddress');

      await dataSource.save(request);

      final payload = verify(() => callable.call<void>(captureAny<Object?>()))
          .captured
          .single;
      expect(payload, same(request));
    });

    test('should pass the error through when the call fails', () {
      final callable = stubCallable('saveAddress');
      when(() => callable.call<void>(any<Object?>())).thenThrow(callError);

      expect(dataSource.save(request), throwsA(same(callError)));
    });
  });

  group('delete', () {
    test('should send only the id to deleteAddress', () async {
      final callable = stubCallable('deleteAddress');

      await dataSource.delete('a1');

      final payload = verify(() => callable.call<void>(captureAny<Object?>()))
          .captured
          .single;
      expect(payload, {'id': 'a1'});
    });

    test('should pass the error through when the call fails', () {
      final callable = stubCallable('deleteAddress');
      when(() => callable.call<void>(any<Object?>())).thenThrow(callError);

      expect(dataSource.delete('a1'), throwsA(same(callError)));
    });
  });
}
