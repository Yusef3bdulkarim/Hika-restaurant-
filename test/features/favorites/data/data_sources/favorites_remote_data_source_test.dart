import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/firebase/firestore_provider.dart';
import 'package:hika_app/features/favorites/data/data_sources/favorites_remote_data_source.dart';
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

typedef _Snapshot = DocumentSnapshot<Map<String, dynamic>>;

_Snapshot _snapshot({required bool exists}) {
  final snapshot = _MockDocumentSnapshot();
  when(() => snapshot.exists).thenReturn(exists);
  return snapshot;
}

void main() {
  late StreamController<_Snapshot> snapshots;
  late _MockDocumentReference favorite;
  late FavoritesRemoteDataSource dataSource;

  setUp(() {
    snapshots = StreamController<_Snapshot>();
    favorite = _MockDocumentReference();

    // Only the path users/u1/favorites/i1 is stubbed: any other path throws.
    final provider = _MockFirestoreProvider();
    final firestore = _MockFirebaseFirestore();
    final users = _MockCollectionReference();
    final user = _MockDocumentReference();
    final favorites = _MockCollectionReference();
    when(() => provider.instance).thenReturn(firestore);
    when(() => firestore.collection('users')).thenReturn(users);
    when(() => users.doc('u1')).thenReturn(user);
    when(() => user.collection('favorites')).thenReturn(favorites);
    when(() => favorites.doc('i1')).thenReturn(favorite);
    when(() => favorite.snapshots()).thenAnswer((_) => snapshots.stream);
    when(() => favorite.set(any())).thenAnswer((_) async {});
    when(() => favorite.delete()).thenAnswer((_) async {});

    dataSource = FavoritesRemoteDataSource(provider);
  });

  group('watchIsFavorite', () {
    test('should emit whether the doc exists on every snapshot', () async {
      // Arrange
      final values = <bool>[];
      final subscription = dataSource
          .watchIsFavorite('u1', 'i1')
          .listen(values.add);

      // Act
      snapshots
        ..add(_snapshot(exists: false))
        ..add(_snapshot(exists: true))
        ..add(_snapshot(exists: false));
      await pumpEventQueue();

      // Assert
      expect(values, [false, true, false]);
      await subscription.cancel();
    });

    test('should forward a snapshot error', () async {
      // Arrange
      final error = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
      );
      final errors = <Object>[];
      final subscription = dataSource
          .watchIsFavorite('u1', 'i1')
          .listen((_) {}, onError: errors.add);

      // Act
      snapshots.addError(error);
      await pumpEventQueue();

      // Assert
      expect(errors, [error]);
      await subscription.cancel();
    });
  });

  group('addFavorite', () {
    test('should set only a server createdAt when called', () async {
      // Act
      await dataSource.addFavorite('u1', 'i1');

      // Assert
      final body =
          verify(() => favorite.set(captureAny())).captured.single
              as Map<String, dynamic>;
      expect(body, {'createdAt': FieldValue.serverTimestamp()});
    });

    test('should forward a write error', () async {
      // Arrange
      final error = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'unavailable',
      );
      when(() => favorite.set(any())).thenAnswer((_) async => throw error);

      // Act
      final call = dataSource.addFavorite('u1', 'i1');

      // Assert
      await expectLater(call, throwsA(error));
    });
  });

  group('removeFavorite', () {
    test('should delete the doc when called', () async {
      // Act
      await dataSource.removeFavorite('u1', 'i1');

      // Assert
      verify(() => favorite.delete()).called(1);
      verifyNever(() => favorite.set(any()));
    });

    test('should forward a delete error', () async {
      // Arrange
      final error = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'unavailable',
      );
      when(() => favorite.delete()).thenAnswer((_) async => throw error);

      // Act
      final call = dataSource.removeFavorite('u1', 'i1');

      // Assert
      await expectLater(call, throwsA(error));
    });
  });
}
