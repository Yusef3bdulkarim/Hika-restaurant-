import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/firebase/firestore_provider.dart';
import 'package:hika_app/features/auth/data/data_sources/profile_remote_data_source.dart';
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

void main() {
  const uid = 'user-1';

  late _MockFirebaseFirestore mockFirestore;
  late _MockDocumentReference mockDocRef;
  late _MockDocumentSnapshot mockSnapshot;
  late ProfileRemoteDataSource dataSource;

  setUpAll(() {
    registerFallbackValue(const GetOptions());
  });

  setUp(() {
    final mockProvider = _MockFirestoreProvider();
    final mockCollection = _MockCollectionReference();
    mockFirestore = _MockFirebaseFirestore();
    mockDocRef = _MockDocumentReference();
    mockSnapshot = _MockDocumentSnapshot();

    when(() => mockProvider.instance).thenReturn(mockFirestore);
    when(() => mockFirestore.collection('users')).thenReturn(mockCollection);
    when(() => mockCollection.doc(uid)).thenReturn(mockDocRef);
    when(() => mockDocRef.get(any())).thenAnswer((_) async => mockSnapshot);

    dataSource = ProfileRemoteDataSource(mockProvider);
  });

  group('profileExists', () {
    test('should return true when the profile document exists', () async {
      when(() => mockSnapshot.exists).thenReturn(true);

      final result = await dataSource.profileExists(uid);

      expect(result, isTrue);
    });

    test('should return false when the profile document is missing', () async {
      when(() => mockSnapshot.exists).thenReturn(false);

      final result = await dataSource.profileExists(uid);

      expect(result, isFalse);
    });

    test(
      'should read users uid from the server when checking the profile',
      () async {
        when(() => mockSnapshot.exists).thenReturn(true);

        await dataSource.profileExists(uid);

        verify(() => mockFirestore.collection('users')).called(1);
        final options =
            verify(() => mockDocRef.get(captureAny())).captured.single
                as GetOptions;
        expect(options.source, Source.server);
      },
    );

    test('should pass the error through when the read fails', () async {
      final error = FirebaseException(plugin: 'firestore', code: 'unavailable');
      when(() => mockDocRef.get(any())).thenThrow(error);

      expect(() => dataSource.profileExists(uid), throwsA(same(error)));
    });
  });
}
