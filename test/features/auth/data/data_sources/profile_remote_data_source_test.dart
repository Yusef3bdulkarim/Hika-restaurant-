import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/firebase/firestore_provider.dart';
import 'package:hika_app/core/firebase/functions_provider.dart';
import 'package:hika_app/features/auth/data/data_sources/profile_remote_data_source.dart';
import 'package:mocktail/mocktail.dart';

class _MockFirestoreProvider extends Mock implements FirestoreProvider {}

class _MockFirebaseFirestore extends Mock implements FirebaseFirestore {}

class _MockFunctionsProvider extends Mock implements FunctionsProvider {}

class _MockFirebaseFunctions extends Mock implements FirebaseFunctions {}

class _MockHttpsCallable extends Mock implements HttpsCallable {}

class _MockHttpsCallableResult extends Mock
    implements HttpsCallableResult<void> {}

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

// ignore: subtype_of_sealed_class
class _MockSnapshotMetadata extends Mock implements SnapshotMetadata {}

void main() {
  const uid = 'user-1';

  late _MockFirebaseFirestore mockFirestore;
  late _MockDocumentReference mockDocRef;
  late _MockDocumentSnapshot mockSnapshot;
  late _MockFirebaseFunctions mockFunctions;
  late _MockHttpsCallable mockCallable;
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

    final mockFunctionsProvider = _MockFunctionsProvider();
    mockFunctions = _MockFirebaseFunctions();
    mockCallable = _MockHttpsCallable();

    when(() => mockFunctionsProvider.instance).thenReturn(mockFunctions);
    when(() => mockFunctions.httpsCallable(any())).thenReturn(mockCallable);
    when(() => mockCallable.call<void>(any<Object?>()))
        .thenAnswer((_) async => _MockHttpsCallableResult());

    dataSource = ProfileRemoteDataSource(mockProvider, mockFunctionsProvider);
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

  group('readProfile', () {
    const data = {'phone': '01012345678'};

    test('should return the data when the profile document exists', () async {
      when(() => mockSnapshot.data()).thenReturn(data);

      final result = await dataSource.readProfile(uid);

      expect(result, data);
    });

    test(
      'should return the data when it comes from the copy on the phone',
      () async {
        final metadata = _MockSnapshotMetadata();
        when(() => metadata.isFromCache).thenReturn(true);
        when(() => mockSnapshot.metadata).thenReturn(metadata);
        when(() => mockSnapshot.data()).thenReturn(data);

        final result = await dataSource.readProfile(uid);

        expect(result, data);
      },
    );

    test('should return null when the profile document is missing', () async {
      when(() => mockSnapshot.data()).thenReturn(null);

      final result = await dataSource.readProfile(uid);

      expect(result, isNull);
    });

    test(
      'should read users uid with a plain get when reading the profile',
      () async {
        when(() => mockSnapshot.data()).thenReturn(data);

        await dataSource.readProfile(uid);

        verify(() => mockFirestore.collection('users')).called(1);
        final options = verify(() => mockDocRef.get(captureAny()))
            .captured
            .single;
        expect(options, isNull);
      },
    );

    test('should pass the error through when the read fails', () async {
      final error = FirebaseException(plugin: 'firestore', code: 'unavailable');
      when(() => mockDocRef.get(any())).thenThrow(error);

      expect(() => dataSource.readProfile(uid), throwsA(same(error)));
    });
  });

  group('completeProfile', () {
    const phone = '01012345678';

    test('should call completeProfile when saving the profile', () async {
      await dataSource.completeProfile(phone);

      verify(() => mockFunctions.httpsCallable('completeProfile')).called(1);
    });

    test('should send only the phone when saving the profile', () async {
      await dataSource.completeProfile(phone);

      final payload = verify(
        () => mockCallable.call<void>(captureAny<Object?>()),
      ).captured.single;
      expect(payload, {'phone': phone});
    });

    test('should pass the error through when the call fails', () async {
      final error = FirebaseException(
        plugin: 'firebase_functions',
        code: 'already-exists',
      );
      when(() => mockCallable.call<void>(any<Object?>())).thenThrow(error);

      expect(() => dataSource.completeProfile(phone), throwsA(same(error)));
    });
  });
}
