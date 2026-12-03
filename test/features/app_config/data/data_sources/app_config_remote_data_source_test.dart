import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/firebase/firestore_provider.dart';
import 'package:hika_app/features/app_config/data/data_sources/app_config_remote_data_source.dart';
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
  late _MockFirestoreProvider mockProvider;
  late _MockFirebaseFirestore mockFirestore;
  late _MockCollectionReference mockCollection;
  late _MockDocumentReference mockDocRef;
  late _MockDocumentSnapshot mockSnapshot;
  late AppConfigRemoteDataSource dataSource;

  setUp(() {
    mockProvider = _MockFirestoreProvider();
    mockFirestore = _MockFirebaseFirestore();
    mockCollection = _MockCollectionReference();
    mockDocRef = _MockDocumentReference();
    mockSnapshot = _MockDocumentSnapshot();

    when(() => mockProvider.instance).thenReturn(mockFirestore);
    when(() => mockFirestore.collection('config')).thenReturn(mockCollection);
    when(() => mockCollection.doc('app')).thenReturn(mockDocRef);

    dataSource = AppConfigRemoteDataSource(mockProvider);
  });

  group('getAppConfig', () {
    const configData = <String, dynamic>{
      'minSupportedVersion': '1.0.0',
      'latestVersion': '1.2.0',
      'isUnderMaintenance': false,
    };

    test('should return map when document exists', () async {
      when(() => mockDocRef.get()).thenAnswer((_) async => mockSnapshot);
      when(() => mockSnapshot.exists).thenReturn(true);
      when(() => mockSnapshot.data()).thenReturn(configData);

      final result = await dataSource.getAppConfig();

      expect(result, configData);
      verify(() => mockDocRef.get()).called(1);
    });

    test(
      'should convert return time to DateTime when it is a Timestamp',
      () async {
        final returnTime = DateTime(2026, 12, 1, 21, 30);
        when(() => mockDocRef.get()).thenAnswer((_) async => mockSnapshot);
        when(() => mockSnapshot.exists).thenReturn(true);
        when(() => mockSnapshot.data()).thenReturn({
          ...configData,
          'maintenanceReturnTime': Timestamp.fromDate(returnTime),
        });

        final result = await dataSource.getAppConfig();

        expect(result, {...configData, 'maintenanceReturnTime': returnTime});
      },
    );

    test(
      'should pass return time on unchanged when it is not a Timestamp',
      () async {
        final data = {...configData, 'maintenanceReturnTime': '9:30'};
        when(() => mockDocRef.get()).thenAnswer((_) async => mockSnapshot);
        when(() => mockSnapshot.exists).thenReturn(true);
        when(() => mockSnapshot.data()).thenReturn(data);

        final result = await dataSource.getAppConfig();

        expect(result, data);
      },
    );

    test('should throw ServerFailure when document does not exist', () async {
      when(() => mockDocRef.get()).thenAnswer((_) async => mockSnapshot);
      when(() => mockSnapshot.exists).thenReturn(false);

      expect(() => dataSource.getAppConfig(), throwsA(isA<ServerFailure>()));
    });
  });
}
