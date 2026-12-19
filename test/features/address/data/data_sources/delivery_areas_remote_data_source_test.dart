import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/firebase/firestore_provider.dart';
import 'package:hika_app/features/address/data/data_sources/delivery_areas_remote_data_source.dart';
import 'package:mocktail/mocktail.dart';

class _MockFirestoreProvider extends Mock implements FirestoreProvider {}

class _MockFirebaseFirestore extends Mock implements FirebaseFirestore {}

// cloud_firestore v7 marks these as sealed, but mocktail mocks work at runtime.
// ignore: subtype_of_sealed_class
class _MockCollectionReference extends Mock
    implements CollectionReference<Map<String, dynamic>> {}

// ignore: subtype_of_sealed_class
class _MockQuerySnapshot extends Mock
    implements QuerySnapshot<Map<String, dynamic>> {}

// ignore: subtype_of_sealed_class
class _MockQueryDocumentSnapshot extends Mock
    implements QueryDocumentSnapshot<Map<String, dynamic>> {}

class _MockSnapshotMetadata extends Mock implements SnapshotMetadata {}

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
  late DeliveryAreasRemoteDataSource dataSource;

  setUp(() {
    snapshots = StreamController<_Snapshot>();

    final provider = _MockFirestoreProvider();
    final firestore = _MockFirebaseFirestore();
    final collection = _MockCollectionReference();
    when(() => provider.instance).thenReturn(firestore);
    // Any other collection or snapshots option is not stubbed, so it fails
    // every test.
    when(() => firestore.collection('delivery_areas')).thenReturn(collection);
    when(() => collection.snapshots(includeMetadataChanges: true))
        .thenAnswer((_) => snapshots.stream);

    dataSource = DeliveryAreasRemoteDataSource(provider);
  });

  List<DeliveryAreasRaw> collect() {
    final values = <DeliveryAreasRaw>[];
    final subscription = dataSource.watchAreas().listen(values.add);
    addTearDown(subscription.cancel);
    return values;
  }

  group('watchAreas', () {
    test('should emit the id and data of every area doc', () async {
      final values = collect();

      snapshots.add(
        _snapshot({
          'downtown': {'fee': 20},
          'village': {'fee': 50},
        }),
      );
      await pumpEventQueue();

      // Records compare maps by identity, so id and data are checked apart.
      final areas = values.single.areas;
      expect([for (final area in areas) area.id], ['downtown', 'village']);
      expect(
        [for (final area in areas) area.data],
        [
          {'fee': 20},
          {'fee': 50},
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

    test('should forward a snapshot error', () async {
      final error = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
      );
      final errors = <Object>[];
      final subscription = dataSource.watchAreas().listen(
        (_) {},
        onError: errors.add,
      );
      addTearDown(subscription.cancel);

      snapshots.addError(error);
      await pumpEventQueue();

      expect(errors, [error]);
    });
  });
}
