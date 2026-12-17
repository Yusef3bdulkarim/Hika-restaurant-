import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/firebase/firestore_provider.dart';
import 'package:hika_app/features/home/data/data_sources/banners_remote_data_source.dart';
import 'package:mocktail/mocktail.dart';

class _MockFirestoreProvider extends Mock implements FirestoreProvider {}

class _MockFirebaseFirestore extends Mock implements FirebaseFirestore {}

// cloud_firestore v7 marks these as sealed, but mocktail mocks work at runtime.
// ignore: subtype_of_sealed_class
class _MockCollectionReference extends Mock
    implements CollectionReference<Map<String, dynamic>> {}

// ignore: subtype_of_sealed_class
class _MockQuery extends Mock implements Query<Map<String, dynamic>> {}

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
  late BannersRemoteDataSource dataSource;

  setUp(() {
    snapshots = StreamController<_Snapshot>();

    final provider = _MockFirestoreProvider();
    final firestore = _MockFirebaseFirestore();
    final collection = _MockCollectionReference();
    final activeBanners = _MockQuery();
    when(() => provider.instance).thenReturn(firestore);
    // Any other collection, filter or snapshots option is not stubbed, so it
    // fails every test.
    when(() => firestore.collection('banners')).thenReturn(collection);
    when(() => collection.where('active', isEqualTo: true))
        .thenReturn(activeBanners);
    when(() => activeBanners.snapshots(includeMetadataChanges: true))
        .thenAnswer((_) => snapshots.stream);

    dataSource = BannersRemoteDataSource(provider);
  });

  List<BannersRaw> collect() {
    final values = <BannersRaw>[];
    final subscription = dataSource.watchBanners().listen(values.add);
    addTearDown(subscription.cancel);
    return values;
  }

  group('watchBanners', () {
    test('should emit the id and data of every active doc', () async {
      final values = collect();

      snapshots.add(
        _snapshot({
          'tuna': {'order': 1},
          'combo': {'order': 2},
        }),
      );
      await pumpEventQueue();

      // Records compare maps by identity, so id and data are checked apart.
      final banners = values.single.banners;
      expect([for (final banner in banners) banner.id], ['tuna', 'combo']);
      expect(
        [for (final banner in banners) banner.data],
        [
          {'order': 1},
          {'order': 2},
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
      final subscription = dataSource.watchBanners().listen(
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
