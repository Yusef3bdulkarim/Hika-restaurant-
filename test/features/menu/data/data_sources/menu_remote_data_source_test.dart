import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/firebase/firestore_provider.dart';
import 'package:hika_app/features/menu/data/data_sources/menu_remote_data_source.dart';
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
  late StreamController<_Snapshot> categories;
  late StreamController<_Snapshot> items;
  late StreamController<_Snapshot> meals;
  late MenuRemoteDataSource dataSource;

  void stubCollection(
    _MockFirebaseFirestore firestore,
    String path,
    StreamController<_Snapshot> controller,
  ) {
    final collection = _MockCollectionReference();
    final query = _MockQuery();
    when(() => firestore.collection(path)).thenReturn(collection);
    when(() => collection.where('active', isEqualTo: true)).thenReturn(query);
    when(() => query.snapshots(includeMetadataChanges: true))
        .thenAnswer((_) => controller.stream);
  }

  setUp(() {
    categories = StreamController<_Snapshot>();
    items = StreamController<_Snapshot>();
    meals = StreamController<_Snapshot>();

    final provider = _MockFirestoreProvider();
    final firestore = _MockFirebaseFirestore();
    when(() => provider.instance).thenReturn(firestore);
    stubCollection(firestore, 'menu_categories', categories);
    stubCollection(firestore, 'menu_items', items);
    stubCollection(firestore, 'combos', meals);

    dataSource = MenuRemoteDataSource(provider);
  });

  group('watchMenu', () {
    test('should emit after all 3 collections emitted', () async {
      final values = <MenuRaw>[];
      final subscription = dataSource.watchMenu().listen(values.add);

      categories.add(_snapshot({}));
      items.add(_snapshot({}));
      await pumpEventQueue();
      final beforeMeals = values.length;
      meals.add(_snapshot({}));
      await pumpEventQueue();

      expect(beforeMeals, 0);
      expect(values, hasLength(1));
      await subscription.cancel();
    });

    test('should emit again when one collection changes', () async {
      final values = <MenuRaw>[];
      final subscription = dataSource.watchMenu().listen(values.add);

      categories.add(_snapshot({}));
      items.add(_snapshot({}));
      meals.add(_snapshot({}));
      await pumpEventQueue();
      items.add(
        _snapshot({
          'i1': {'name': 'item'},
        }),
      );
      await pumpEventQueue();

      expect(values, hasLength(2));
      expect(values.last.items.single.id, 'i1');
      await subscription.cancel();
    });

    test('should set fromCache when any snapshot is from cache', () async {
      final values = <MenuRaw>[];
      final subscription = dataSource.watchMenu().listen(values.add);

      categories.add(_snapshot({}));
      items.add(_snapshot({}, fromCache: true));
      meals.add(_snapshot({}));
      await pumpEventQueue();
      items.add(_snapshot({}));
      await pumpEventQueue();

      expect([for (final value in values) value.fromCache], [true, false]);
      await subscription.cancel();
    });

    test('should convert endsAt Timestamp to DateTime', () async {
      final endsAt = DateTime(2026, 12, 31, 23, 59);
      final values = <MenuRaw>[];
      final subscription = dataSource.watchMenu().listen(values.add);

      categories.add(_snapshot({}));
      items.add(
        _snapshot({
          'i1': {
            'name': 'item',
            'discount': {'percent': 15, 'endsAt': Timestamp.fromDate(endsAt)},
          },
        }),
      );
      meals.add(_snapshot({}));
      await pumpEventQueue();

      expect(values.single.items.single.data, {
        'name': 'item',
        'discount': {'percent': 15, 'endsAt': endsAt},
      });
      await subscription.cancel();
    });

    test(
      'should pass discount on unchanged when endsAt is not a Timestamp',
      () async {
        final data = <String, dynamic>{
          'name': 'item',
          'discount': {'percent': 15, 'endsAt': '2026-12-31'},
        };
        final values = <MenuRaw>[];
        final subscription = dataSource.watchMenu().listen(values.add);

        categories.add(_snapshot({}));
        items.add(_snapshot({'i1': data}));
        meals.add(_snapshot({}));
        await pumpEventQueue();

        expect(values.single.items.single.data, data);
        await subscription.cancel();
      },
    );

    test('should pass doc ids with the data', () async {
      final values = <MenuRaw>[];
      final subscription = dataSource.watchMenu().listen(values.add);

      categories.add(
        _snapshot({
          'c1': {'name': 'category'},
        }),
      );
      items.add(
        _snapshot({
          'i1': {'name': 'item'},
        }),
      );
      meals.add(
        _snapshot({
          'm1': {'name': 'meal'},
        }),
      );
      await pumpEventQueue();

      // Records compare maps by identity, so id and data are checked apart.
      final value = values.single;
      expect(
        [value.categories.single.id, value.categories.single.data],
        [
          'c1',
          {'name': 'category'},
        ],
      );
      expect(
        [value.items.single.id, value.items.single.data],
        [
          'i1',
          {'name': 'item'},
        ],
      );
      expect(
        [value.meals.single.id, value.meals.single.data],
        [
          'm1',
          {'name': 'meal'},
        ],
      );
      await subscription.cancel();
    });

    test('should forward a snapshot error', () async {
      final error = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
      );
      final errors = <Object>[];
      final subscription = dataSource.watchMenu().listen(
        (_) {},
        onError: errors.add,
      );

      meals.addError(error);
      await pumpEventQueue();

      expect(errors, [error]);
      await subscription.cancel();
    });
  });
}
