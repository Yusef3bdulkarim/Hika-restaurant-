import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/firebase/firestore_provider.dart';
import 'package:hika_app/features/orders/data/data_sources/orders_remote_data_source.dart';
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
class _MockDocumentSnapshot extends Mock
    implements DocumentSnapshot<Map<String, dynamic>> {}

class _MockSnapshotMetadata extends Mock implements SnapshotMetadata {}

typedef _Snapshot = DocumentSnapshot<Map<String, dynamic>>;

const _id = 'order-1';

_Snapshot _snapshot(Map<String, dynamic>? data, {bool fromCache = false}) {
  final metadata = _MockSnapshotMetadata();
  when(() => metadata.isFromCache).thenReturn(fromCache);

  final snapshot = _MockDocumentSnapshot();
  when(() => snapshot.metadata).thenReturn(metadata);
  when(() => snapshot.exists).thenReturn(data != null);
  when(() => snapshot.data()).thenReturn(data);
  return snapshot;
}

void main() {
  late StreamController<_Snapshot> snapshots;
  late _MockDocumentReference order;
  late OrdersRemoteDataSource dataSource;

  setUpAll(() {
    registerFallbackValue(const GetOptions());
  });

  setUp(() {
    snapshots = StreamController<_Snapshot>();
    order = _MockDocumentReference();

    // Only the path orders/order-1 is stubbed: any other path or snapshots
    // option fails every test.
    final provider = _MockFirestoreProvider();
    final firestore = _MockFirebaseFirestore();
    final orders = _MockCollectionReference();
    when(() => provider.instance).thenReturn(firestore);
    when(() => firestore.collection('orders')).thenReturn(orders);
    when(() => orders.doc(_id)).thenReturn(order);
    when(() => order.snapshots(includeMetadataChanges: true))
        .thenAnswer((_) => snapshots.stream);

    dataSource = OrdersRemoteDataSource(provider);
  });

  List<OrderDoc> collect() {
    final values = <OrderDoc>[];
    final subscription = dataSource.watchOrder(_id).listen(values.add);
    addTearDown(subscription.cancel);
    return values;
  }

  group('watchOrder', () {
    test('should emit the data of the doc when it is there', () async {
      final values = collect();

      snapshots.add(_snapshot({'number': 1001}));
      await pumpEventQueue();

      // Records compare maps by identity, so the fields are checked apart.
      expect(values.single.exists, isTrue);
      expect(values.single.data, {'number': 1001});
      expect(values.single.fromCache, isFalse);
    });

    test('should emit no data when the doc is missing', () async {
      final values = collect();

      snapshots.add(_snapshot(null, fromCache: true));
      await pumpEventQueue();

      expect(values.single.exists, isFalse);
      expect(values.single.data, isNull);
      expect(values.single.fromCache, isTrue);
    });

    test('should emit again when the server confirms the cache', () async {
      final values = collect();

      snapshots
        ..add(_snapshot({'number': 1001}, fromCache: true))
        ..add(_snapshot({'number': 1001}));
      await pumpEventQueue();

      expect([for (final value in values) value.fromCache], [true, false]);
    });

    test('should convert a Timestamp at the top level', () async {
      final createdAt = DateTime(2026, 1, 15, 21);
      final values = collect();

      snapshots.add(
        _snapshot({'number': 1001, 'createdAt': Timestamp.fromDate(createdAt)}),
      );
      await pumpEventQueue();

      expect(values.single.data, {'number': 1001, 'createdAt': createdAt});
    });

    test('should convert Timestamps nested in maps at every depth', () async {
      final expectedAt = DateTime(2026, 1, 15, 21, 45);
      final sentAt = DateTime(2026, 1, 15, 21, 10);
      final values = collect();

      snapshots.add(
        _snapshot({
          'time': {
            'kind': 'asap',
            'expectedAt': Timestamp.fromDate(expectedAt),
          },
          'payment': {
            'method': 'cash',
            'receipt': {'sentAt': Timestamp.fromDate(sentAt)},
          },
        }),
      );
      await pumpEventQueue();

      expect(values.single.data, {
        'time': {'kind': 'asap', 'expectedAt': expectedAt},
        'payment': {
          'method': 'cash',
          'receipt': {'sentAt': sentAt},
        },
      });
    });

    test('should convert Timestamps inside a list of maps', () async {
      final at = DateTime(2026, 1, 15, 22);
      final values = collect();

      snapshots.add(
        _snapshot({
          'lines': [
            {'qty': 1, 'at': Timestamp.fromDate(at)},
            {'qty': 2},
          ],
        }),
      );
      await pumpEventQueue();

      expect(values.single.data, {
        'lines': [
          {'qty': 1, 'at': at},
          {'qty': 2},
        ],
      });
    });

    test(
      'should convert Timestamps in a nested map with untyped keys',
      () async {
        final holdUntil = DateTime(2026, 1, 15, 23);
        final values = collect();

        snapshots.add(
          _snapshot({
            'payment': <Object?, Object?>{
              'holdUntil': Timestamp.fromDate(holdUntil),
            },
          }),
        );
        await pumpEventQueue();

        expect(values.single.data, {
          'payment': {'holdUntil': holdUntil},
        });
      },
    );

    test('should pass every other value on unchanged', () async {
      final values = collect();

      snapshots.add(
        _snapshot({
          'number': 1001,
          'code': null,
          'createdAt': '2026-01-15',
          'bill': {'total': 733, 'deliveryFree': false},
          'tags': ['a', 2],
        }),
      );
      await pumpEventQueue();

      expect(values.single.data, {
        'number': 1001,
        'code': null,
        'createdAt': '2026-01-15',
        'bill': {'total': 733, 'deliveryFree': false},
        'tags': ['a', 2],
      });
    });

    test('should forward a snapshot error', () async {
      final error = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
      );
      final errors = <Object>[];
      final subscription = dataSource
          .watchOrder(_id)
          .listen((_) {}, onError: errors.add);
      addTearDown(subscription.cancel);

      snapshots.addError(error);
      await pumpEventQueue();

      expect(errors, [error]);
    });
  });

  group('exists', () {
    test('should return true when the doc is on the server', () async {
      when(() => order.get(any())).thenAnswer((_) async => _snapshot({}));

      expect(await dataSource.exists(_id), isTrue);
    });

    test('should return false when the doc is not on the server', () async {
      when(() => order.get(any())).thenAnswer((_) async => _snapshot(null));

      expect(await dataSource.exists(_id), isFalse);
    });

    test('should read from the server only', () async {
      when(() => order.get(any())).thenAnswer((_) async => _snapshot({}));

      await dataSource.exists(_id);

      final options =
          verify(() => order.get(captureAny())).captured.single as GetOptions;
      expect(options.source, Source.server);
    });

    test('should pass the error through when the read fails', () {
      final error = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'unavailable',
      );
      when(() => order.get(any())).thenThrow(error);

      expect(dataSource.exists(_id), throwsA(same(error)));
    });
  });
}
