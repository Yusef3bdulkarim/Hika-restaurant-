# app_shell-04-20a — Maintenance return time: Timestamp → DateTime?

## Problem
- `maintenanceReturnTime` was a free `String` → the design needs a formatted time («حوالي 6:00 م») and the admin could type any format
- Now Firestore stores a `Timestamp`, the app holds a `DateTime?` and formats it with `l10n.time()`

## Assumptions
- The admin always writes a Firestore `Timestamp` (the admin panel comes later; for now the field is set by hand / REST)
- The device's local time zone is the restaurant's (single branch in Egypt) → `toDate()` (local) is shown as is

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Convert `Timestamp` → `DateTime` in the data source | Cast `Timestamp` in `AppConfig.fromJson` | `fromJson` is in `domain/` → a `cloud_firestore` import there breaks domain purity | The map the data source returns is not 100 % raw Firestore anymore |
| Pass any other type on unchanged | Throw in the data source / ignore it as `null` | One place fails loudly (`fromJson` cast → `TypeError` → repository `ServerFailure`, already tested) | A wrong type blocks the whole config, not only the return time |
| Page keeps the old layout, only `l10n.time()` | Build the design now | Task split: 20a = data + domain, 20b = page per design | The page shows `متوقع العودة 9:30 م` until 20b |

## Thinking steps
1. Who reads the field? Entity (`fromJson` cast), page (text) → type change ripples to both
2. Where may `Timestamp` live? Only in `data/` → convert before the map reaches `fromJson`
3. What if the type is wrong? Follow the existing path: cast throws → repository `on Error` → `ServerFailure` → splash error state
4. Keep the page compiling with the smallest change (`l10n.time(...)`)

## Files
- `data/data_sources/app_config_remote_data_source.dart` — `Timestamp` → `toDate()` before returning the map
- `domain/entities/app_config.dart` — field + cast → `DateTime?`
- `presentation/pages/maintenance_page.dart` — formats the time with `l10n.time()`
- tests: data source (+2), entity (+2, updated fixture), page (fixture → `DateTime`, NBSP in the expected text)

## Principles & patterns
- **Anti-corruption at the data boundary** — SDK types (`Timestamp`) stop in `data/` — overkill if the domain already used a plain type
- **Fail loudly** — no `try`/`?? null` on a wrong type — overkill would be a custom validation layer for one field

## Tests
- `should convert return time to DateTime when it is a Timestamp` — the core of the task (mutation: skipping the conversion makes it fail)
- `should pass return time on unchanged when it is not a Timestamp` — the data source does not hide bad data
- `should throw when fromJson has a return time that is not a DateTime` — wrong type fails loudly
- `should not be equal when only the return time differs` — field is in `props` (Bloc dedupes equal states)
- `should show return time when available` — `21:30` shows as `9:30 م` (the ARB uses a non-breaking space)
- Not tested: time zone conversion — `toDate()` is the SDK's job; testing it would test the package

## Quiz
1. Why can't `AppConfig.fromJson` do `(json['x'] as Timestamp?)?.toDate()`?
2. A `String` arrives in `maintenanceReturnTime` → what does the user see, and which code path leads there?
3. Why does the data source return a new map (`{...data, ...}`) instead of `data['x'] = ...`?
4. The page test looks for `9:30 م`, not `9:30 م` — why?
5. When would converting in the data source be the wrong place (hint: more than one data source)?

## Diff
````diff
diff --git a/lib/features/app_config/data/data_sources/app_config_remote_data_source.dart b/lib/features/app_config/data/data_sources/app_config_remote_data_source.dart
index 942c284..69ddb8d 100644
--- a/lib/features/app_config/data/data_sources/app_config_remote_data_source.dart
+++ b/lib/features/app_config/data/data_sources/app_config_remote_data_source.dart
@@ -1,3 +1,5 @@
+import 'package:cloud_firestore/cloud_firestore.dart';
+
 import '../../../../core/error/failure.dart';
 import '../../../../core/firebase/firestore_provider.dart';
 
@@ -7,13 +9,22 @@ class AppConfigRemoteDataSource {
   final FirestoreProvider _firestoreProvider;
 
   Future<Map<String, dynamic>> getAppConfig() async {
-    final snapshot =
-        await _firestoreProvider.instance.collection('config').doc('app').get();
+    final snapshot = await _firestoreProvider.instance
+        .collection('config')
+        .doc('app')
+        .get();
 
     if (!snapshot.exists) {
       throw const ServerFailure();
     }
 
-    return snapshot.data()!;
+    final data = snapshot.data()!;
+    // Domain stays free of cloud_firestore, so it gets a DateTime. Any other
+    // type is passed on as is and AppConfig.fromJson fails loudly on it.
+    final returnTime = data['maintenanceReturnTime'];
+    if (returnTime is Timestamp) {
+      return {...data, 'maintenanceReturnTime': returnTime.toDate()};
+    }
+    return data;
   }
 }
diff --git a/lib/features/app_config/domain/entities/app_config.dart b/lib/features/app_config/domain/entities/app_config.dart
index 0d15883..4c5bdf5 100644
--- a/lib/features/app_config/domain/entities/app_config.dart
+++ b/lib/features/app_config/domain/entities/app_config.dart
@@ -18,7 +18,7 @@ final class AppConfig extends Equatable {
       latestVersion: json['latestVersion'] as String,
       isUnderMaintenance: json['isUnderMaintenance'] as bool,
       maintenanceMessage: json['maintenanceMessage'] as String?,
-      maintenanceReturnTime: json['maintenanceReturnTime'] as String?,
+      maintenanceReturnTime: json['maintenanceReturnTime'] as DateTime?,
       androidStoreUrl: json['androidStoreUrl'] as String?,
       iosStoreUrl: json['iosStoreUrl'] as String?,
       restaurantPhone: json['restaurantPhone'] as String?,
@@ -29,7 +29,7 @@ final class AppConfig extends Equatable {
   final String latestVersion;
   final bool isUnderMaintenance;
   final String? maintenanceMessage;
-  final String? maintenanceReturnTime;
+  final DateTime? maintenanceReturnTime;
   final String? androidStoreUrl;
   final String? iosStoreUrl;
   final String? restaurantPhone;
diff --git a/lib/features/app_config/presentation/pages/maintenance_page.dart b/lib/features/app_config/presentation/pages/maintenance_page.dart
index 0385fc9..57f04b7 100644
--- a/lib/features/app_config/presentation/pages/maintenance_page.dart
+++ b/lib/features/app_config/presentation/pages/maintenance_page.dart
@@ -7,6 +7,7 @@ import '../../../../core/router/app_routes.dart';
 import '../../../../core/theme/hika_spacing.dart';
 import '../../../../core/theme/hika_system_bars.dart';
 import '../../../../core/theme/theme_context.dart';
+import '../../../../core/utils/formatters.dart';
 import '../../../../core/widgets/hika_button.dart';
 import '../../../../core/widgets/hika_illustration.dart';
 import '../../../../core/widgets/hika_link_button.dart';
@@ -59,7 +60,7 @@ class MaintenancePage extends StatelessWidget {
                         const SizedBox(height: HikaSpacing.sm),
                         Text(
                           l10n.maintenanceReturnTime(
-                            config!.maintenanceReturnTime!,
+                            l10n.time(config!.maintenanceReturnTime!),
                           ),
                           style: context.textStyles.bodySmall.copyWith(
                             color: context.colors.textSecondary,
diff --git a/test/features/app_config/data/data_sources/app_config_remote_data_source_test.dart b/test/features/app_config/data/data_sources/app_config_remote_data_source_test.dart
index c946731..6a35eca 100644
--- a/test/features/app_config/data/data_sources/app_config_remote_data_source_test.dart
+++ b/test/features/app_config/data/data_sources/app_config_remote_data_source_test.dart
@@ -62,14 +62,42 @@ void main() {
       verify(() => mockDocRef.get()).called(1);
     });
 
+    test(
+      'should convert return time to DateTime when it is a Timestamp',
+      () async {
+        final returnTime = DateTime(2026, 12, 1, 21, 30);
+        when(() => mockDocRef.get()).thenAnswer((_) async => mockSnapshot);
+        when(() => mockSnapshot.exists).thenReturn(true);
+        when(() => mockSnapshot.data()).thenReturn({
+          ...configData,
+          'maintenanceReturnTime': Timestamp.fromDate(returnTime),
+        });
+
+        final result = await dataSource.getAppConfig();
+
+        expect(result, {...configData, 'maintenanceReturnTime': returnTime});
+      },
+    );
+
+    test(
+      'should pass return time on unchanged when it is not a Timestamp',
+      () async {
+        final data = {...configData, 'maintenanceReturnTime': '9:30'};
+        when(() => mockDocRef.get()).thenAnswer((_) async => mockSnapshot);
+        when(() => mockSnapshot.exists).thenReturn(true);
+        when(() => mockSnapshot.data()).thenReturn(data);
+
+        final result = await dataSource.getAppConfig();
+
+        expect(result, data);
+      },
+    );
+
     test('should throw ServerFailure when document does not exist', () async {
       when(() => mockDocRef.get()).thenAnswer((_) async => mockSnapshot);
       when(() => mockSnapshot.exists).thenReturn(false);
 
-      expect(
-        () => dataSource.getAppConfig(),
-        throwsA(isA<ServerFailure>()),
-      );
+      expect(() => dataSource.getAppConfig(), throwsA(isA<ServerFailure>()));
     });
   });
 }
diff --git a/test/features/app_config/domain/entities/app_config_test.dart b/test/features/app_config/domain/entities/app_config_test.dart
index 97be82a..c729585 100644
--- a/test/features/app_config/domain/entities/app_config_test.dart
+++ b/test/features/app_config/domain/entities/app_config_test.dart
@@ -2,12 +2,12 @@ import 'package:flutter_test/flutter_test.dart';
 import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
 
 void main() {
-  const completeJson = <String, dynamic>{
+  final completeJson = <String, dynamic>{
     'minSupportedVersion': '1.0.0',
     'latestVersion': '1.2.0',
     'isUnderMaintenance': false,
     'maintenanceMessage': 'نرجع قريب',
-    'maintenanceReturnTime': '2026-12-01T10:00:00Z',
+    'maintenanceReturnTime': DateTime(2026, 12, 1, 10),
     'androidStoreUrl':
         'https://play.google.com/store/apps/details?id=com.hika.app',
     'iosStoreUrl': 'https://apps.apple.com/app/id123456789',
@@ -22,7 +22,7 @@ void main() {
       expect(config.latestVersion, '1.2.0');
       expect(config.isUnderMaintenance, false);
       expect(config.maintenanceMessage, 'نرجع قريب');
-      expect(config.maintenanceReturnTime, '2026-12-01T10:00:00Z');
+      expect(config.maintenanceReturnTime, DateTime(2026, 12, 1, 10));
       expect(
         config.androidStoreUrl,
         'https://play.google.com/store/apps/details?id=com.hika.app',
@@ -67,6 +67,23 @@ void main() {
       },
     );
 
+    test(
+      'should throw when fromJson has a return time that is not a DateTime',
+      () {
+        final json = Map<String, dynamic>.of(completeJson)
+          ..['maintenanceReturnTime'] = '2026-12-01T10:00:00Z';
+
+        expect(() => AppConfig.fromJson(json), throwsA(isA<TypeError>()));
+      },
+    );
+
+    test('should not be equal when only the return time differs', () {
+      final json = Map<String, dynamic>.of(completeJson)
+        ..['maintenanceReturnTime'] = DateTime(2026, 12, 1, 11);
+
+      expect(AppConfig.fromJson(json), isNot(AppConfig.fromJson(completeJson)));
+    });
+
     test('should not be equal when only the store or phone fields differ', () {
       final config = AppConfig.fromJson(completeJson);
 
diff --git a/test/features/app_config/presentation/pages/maintenance_page_test.dart b/test/features/app_config/presentation/pages/maintenance_page_test.dart
index 79000b7..13ba1be 100644
--- a/test/features/app_config/presentation/pages/maintenance_page_test.dart
+++ b/test/features/app_config/presentation/pages/maintenance_page_test.dart
@@ -31,7 +31,7 @@ class _MockAppConfigBloc extends Mock implements AppConfigBloc {
 
 AppConfig _makeConfig({
   String? maintenanceMessage,
-  String? maintenanceReturnTime,
+  DateTime? maintenanceReturnTime,
 }) {
   return AppConfig(
     minSupportedVersion: '1.0.0',
@@ -98,11 +98,13 @@ void main() {
 
     testWidgets('should show return time when available', (tester) async {
       final bloc = _MockAppConfigBloc(
-        AppConfigLoaded(_makeConfig(maintenanceReturnTime: '9:30 م')),
+        AppConfigLoaded(
+          _makeConfig(maintenanceReturnTime: DateTime(2026, 12, 1, 21, 30)),
+        ),
       );
       await _pump(tester, bloc);
 
-      expect(find.textContaining('9:30 م'), findsOneWidget);
+      expect(find.textContaining('9:30\u00A0م'), findsOneWidget);
     });
 
     testWidgets('should hide return time when null', (tester) async {
````
