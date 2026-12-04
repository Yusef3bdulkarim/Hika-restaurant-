# app_shell-01-03 — AppConfig entity + data source

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- Need a typed `AppConfig` entity for the 5 gate fields and a Firestore data source that reads `config/app`
- This is the domain + data layer foundation before the repository and Bloc in task 04

## Assumptions
- `fromJson` fails loudly on missing required fields (throws `TypeError` via `as String`) — no `?? ''` defaults
- Data source returns raw `Map<String, dynamic>` — the repository (task 04) will call `AppConfig.fromJson`
- Data source throws `ServerFailure` on missing document, not `NotFoundFailure`, because a missing config doc is a server misconfiguration

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `AppConfig.fromJson` as a factory constructor | Standalone function or static method | Idiomatic Dart; keeps parsing co-located with the entity | None — standard pattern |
| Data source returns raw `Map`, not `AppConfig` | Return `AppConfig` from data source | Keeps data source as a pure I/O boundary; entity mapping is the repository's job | Extra mapping step in the repo |
| `mocktail` mocks for sealed Firestore classes | `fake_cloud_firestore` package | `fake_cloud_firestore` requires `equatable ^2.0.5`, conflicts with our `^3.0.0`; mocktail works at runtime despite `subtype_of_sealed_class` warnings | `// ignore` comments on 3 mock classes |

## Thinking steps
1. Created `AppConfig` entity with 3 required fields (`minSupportedVersion`, `latestVersion`, `isUnderMaintenance`) and 2 optional (`maintenanceMessage`, `maintenanceReturnTime`)
2. Added `fromJson` with strict `as` casts — `null` for a required field throws `TypeError` at the boundary
3. Extended `Equatable` with all 5 fields in `props` — needed for Bloc state equality in task 04
4. Created `AppConfigRemoteDataSource` taking `FirestoreProvider` — reads `config/app`, throws `ServerFailure` if doc missing
5. Tried `fake_cloud_firestore` for tests — version conflict with `equatable ^3.0.0` → switched to `mocktail`
6. cloud_firestore v7 marks `CollectionReference`, `DocumentReference`, `DocumentSnapshot` as sealed — mocktail mocks still work at runtime, added `// ignore: subtype_of_sealed_class`

## Files
- `lib/features/app_config/domain/entities/app_config.dart` — entity with 5 fields, `fromJson`, `Equatable`
- `lib/features/app_config/data/data_sources/app_config_remote_data_source.dart` — reads `config/app` via `FirestoreProvider`
- `test/features/app_config/domain/entities/app_config_test.dart` — 3 entity parsing tests
- `test/features/app_config/data/data_sources/app_config_remote_data_source_test.dart` — 2 data source tests

## Principles & patterns
- **Fail-fast at the boundary** — `as String` casts on required fields catch schema mismatches immediately at parse time, not deep in business logic — overkill on internal DTOs where you control both sides
- **Raw I/O boundary** — data source returns `Map`, not a typed entity; entity mapping belongs to the repository layer — overkill if the data source is the only consumer
- **Sealed class + exhaustive switch** — `AppConfig` is `final class` (not sealed) because it has no subtypes, but `ApiResult` is sealed for exhaustive handling

## Tests
- `should parse all fields when fromJson has complete data` — proves the happy path with all 5 fields
- `should default optional fields to null when fromJson omits them` — proves optional fields are truly optional
- `should throw when fromJson missing required field` — loops over 3 required fields, proves strict validation
- `should return map when document exists` — proves data source returns Firestore data correctly
- `should throw ServerFailure when document does not exist` — proves missing-doc error handling

## Quiz
1. Why does `AppConfig.fromJson` use `json['isUnderMaintenance'] as bool` instead of checking `json.containsKey(...)` first? What error do you get if the key is missing vs. if the value is the wrong type?
2. The data source throws `ServerFailure` when the document does not exist, but the app also has `NotFoundFailure`. When would you use each one?
3. Why does the data source return `Map<String, dynamic>` instead of `AppConfig`? What layer is responsible for calling `fromJson`?
4. cloud_firestore v7 marks its classes as `sealed`. What does `sealed` mean for mocking, and why does `mocktail` still work despite the compile warning?
5. The test file uses `when(() => mockProvider.instance).thenReturn(mockFirestore)` — why `thenReturn` and not `thenAnswer`?

## Diff

````diff
diff --git a/lib/features/app_config/data/data_sources/app_config_remote_data_source.dart b/lib/features/app_config/data/data_sources/app_config_remote_data_source.dart
new file mode 100644
index 0000000..942c284
--- /dev/null
+++ b/lib/features/app_config/data/data_sources/app_config_remote_data_source.dart
@@ -0,0 +1,19 @@
+import '../../../../core/error/failure.dart';
+import '../../../../core/firebase/firestore_provider.dart';
+
+class AppConfigRemoteDataSource {
+  AppConfigRemoteDataSource(this._firestoreProvider);
+
+  final FirestoreProvider _firestoreProvider;
+
+  Future<Map<String, dynamic>> getAppConfig() async {
+    final snapshot =
+        await _firestoreProvider.instance.collection('config').doc('app').get();
+
+    if (!snapshot.exists) {
+      throw const ServerFailure();
+    }
+
+    return snapshot.data()!;
+  }
+}
diff --git a/lib/features/app_config/domain/entities/app_config.dart b/lib/features/app_config/domain/entities/app_config.dart
new file mode 100644
index 0000000..b460ebe
--- /dev/null
+++ b/lib/features/app_config/domain/entities/app_config.dart
@@ -0,0 +1,36 @@
+import 'package:equatable/equatable.dart';
+
+final class AppConfig extends Equatable {
+  const AppConfig({
+    required this.minSupportedVersion,
+    required this.latestVersion,
+    required this.isUnderMaintenance,
+    this.maintenanceMessage,
+    this.maintenanceReturnTime,
+  });
+
+  factory AppConfig.fromJson(Map<String, dynamic> json) {
+    return AppConfig(
+      minSupportedVersion: json['minSupportedVersion'] as String,
+      latestVersion: json['latestVersion'] as String,
+      isUnderMaintenance: json['isUnderMaintenance'] as bool,
+      maintenanceMessage: json['maintenanceMessage'] as String?,
+      maintenanceReturnTime: json['maintenanceReturnTime'] as String?,
+    );
+  }
+
+  final String minSupportedVersion;
+  final String latestVersion;
+  final bool isUnderMaintenance;
+  final String? maintenanceMessage;
+  final String? maintenanceReturnTime;
+
+  @override
+  List<Object?> get props => [
+    minSupportedVersion,
+    latestVersion,
+    isUnderMaintenance,
+    maintenanceMessage,
+    maintenanceReturnTime,
+  ];
+}
diff --git a/test/features/app_config/data/data_sources/app_config_remote_data_source_test.dart b/test/features/app_config/data/data_sources/app_config_remote_data_source_test.dart
new file mode 100644
index 0000000..c946731
--- /dev/null
+++ b/test/features/app_config/data/data_sources/app_config_remote_data_source_test.dart
@@ -0,0 +1,75 @@
+import 'package:cloud_firestore/cloud_firestore.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/error/failure.dart';
+import 'package:hika_app/core/firebase/firestore_provider.dart';
+import 'package:hika_app/features/app_config/data/data_sources/app_config_remote_data_source.dart';
+import 'package:mocktail/mocktail.dart';
+
+class _MockFirestoreProvider extends Mock implements FirestoreProvider {}
+
+class _MockFirebaseFirestore extends Mock implements FirebaseFirestore {}
+
+// cloud_firestore v7 marks these as sealed, but mocktail mocks work at runtime.
+// ignore: subtype_of_sealed_class
+class _MockCollectionReference extends Mock
+    implements CollectionReference<Map<String, dynamic>> {}
+
+// ignore: subtype_of_sealed_class
+class _MockDocumentReference extends Mock
+    implements DocumentReference<Map<String, dynamic>> {}
+
+// ignore: subtype_of_sealed_class
+class _MockDocumentSnapshot extends Mock
+    implements DocumentSnapshot<Map<String, dynamic>> {}
+
+void main() {
+  late _MockFirestoreProvider mockProvider;
+  late _MockFirebaseFirestore mockFirestore;
+  late _MockCollectionReference mockCollection;
+  late _MockDocumentReference mockDocRef;
+  late _MockDocumentSnapshot mockSnapshot;
+  late AppConfigRemoteDataSource dataSource;
+
+  setUp(() {
+    mockProvider = _MockFirestoreProvider();
+    mockFirestore = _MockFirebaseFirestore();
+    mockCollection = _MockCollectionReference();
+    mockDocRef = _MockDocumentReference();
+    mockSnapshot = _MockDocumentSnapshot();
+
+    when(() => mockProvider.instance).thenReturn(mockFirestore);
+    when(() => mockFirestore.collection('config')).thenReturn(mockCollection);
+    when(() => mockCollection.doc('app')).thenReturn(mockDocRef);
+
+    dataSource = AppConfigRemoteDataSource(mockProvider);
+  });
+
+  group('getAppConfig', () {
+    const configData = <String, dynamic>{
+      'minSupportedVersion': '1.0.0',
+      'latestVersion': '1.2.0',
+      'isUnderMaintenance': false,
+    };
+
+    test('should return map when document exists', () async {
+      when(() => mockDocRef.get()).thenAnswer((_) async => mockSnapshot);
+      when(() => mockSnapshot.exists).thenReturn(true);
+      when(() => mockSnapshot.data()).thenReturn(configData);
+
+      final result = await dataSource.getAppConfig();
+
+      expect(result, configData);
+      verify(() => mockDocRef.get()).called(1);
+    });
+
+    test('should throw ServerFailure when document does not exist', () async {
+      when(() => mockDocRef.get()).thenAnswer((_) async => mockSnapshot);
+      when(() => mockSnapshot.exists).thenReturn(false);
+
+      expect(
+        () => dataSource.getAppConfig(),
+        throwsA(isA<ServerFailure>()),
+      );
+    });
+  });
+}
diff --git a/test/features/app_config/domain/entities/app_config_test.dart b/test/features/app_config/domain/entities/app_config_test.dart
new file mode 100644
index 0000000..595c427
--- /dev/null
+++ b/test/features/app_config/domain/entities/app_config_test.dart
@@ -0,0 +1,52 @@
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
+
+void main() {
+  const completeJson = <String, dynamic>{
+    'minSupportedVersion': '1.0.0',
+    'latestVersion': '1.2.0',
+    'isUnderMaintenance': false,
+    'maintenanceMessage': 'نرجع قريب',
+    'maintenanceReturnTime': '2026-12-01T10:00:00Z',
+  };
+
+  group('AppConfig.fromJson', () {
+    test('should parse all fields when fromJson has complete data', () {
+      final config = AppConfig.fromJson(completeJson);
+
+      expect(config.minSupportedVersion, '1.0.0');
+      expect(config.latestVersion, '1.2.0');
+      expect(config.isUnderMaintenance, false);
+      expect(config.maintenanceMessage, 'نرجع قريب');
+      expect(config.maintenanceReturnTime, '2026-12-01T10:00:00Z');
+    });
+
+    test('should default optional fields to null when fromJson omits them',
+        () {
+      final json = Map<String, dynamic>.of(completeJson)
+        ..remove('maintenanceMessage')
+        ..remove('maintenanceReturnTime');
+
+      final config = AppConfig.fromJson(json);
+
+      expect(config.maintenanceMessage, isNull);
+      expect(config.maintenanceReturnTime, isNull);
+    });
+
+    test('should throw when fromJson missing required field', () {
+      for (final field in [
+        'minSupportedVersion',
+        'latestVersion',
+        'isUnderMaintenance',
+      ]) {
+        final json = Map<String, dynamic>.of(completeJson)..remove(field);
+
+        expect(
+          () => AppConfig.fromJson(json),
+          throwsA(isA<TypeError>()),
+          reason: 'missing $field should throw',
+        );
+      }
+    });
+  });
+}
````
