# app_shell-04-16 — Config fields for store + phone (F7)

## Problem
- The force update and optional update buttons, and the maintenance call button, do nothing (F7). The app does not know the store links or the restaurant phone
- The user decided these values live in `config/app`, so the admin can change them without a new release

## Assumptions
- All 3 fields are nullable. A missing field means "not set yet" (the admin has not filled it). The pages decide what to do with `null` (tasks 18-20: snackbar or hidden button)
- No URL or phone format check here. The launcher service (task 17) returns a failure when a value cannot be opened
- The seed writes `null` for all 3. The real store links do not exist yet (the app is not published), and the phone is not in the brief
- The plan says `functions/scripts/seed-config.ts`, but the file is `functions/seed/seed-config.ts`. Same file, the plan path is wrong

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `as String?` cast in `fromJson` | `is String ? … : null` (ignore bad types) | a wrong type in Firestore fails loudly (CLAUDE.md A5), and the repository maps the error to a `Failure` | one bad optional field blocks the whole config, so the splash shows an error |
| 2 store fields (`androidStoreUrl`, `iosStoreUrl`) | one `storeUrl` · build the link from the package id | the user decided this (2026-12-03). Each store has its own link format | the platform is chosen later, in the launcher (17) |
| Phone as `String` | `int` | keeps `+20` and leading zeros | none |
| Fields in `props` | leave them out of equality | `AppConfigBloc` states compare configs, so a changed link must count as a change | none |

## Thinking steps
1. Read the plan task and the current entity. It already has 2 nullable fields with the same pattern
2. Added the 3 fields in 4 places: constructor, `fromJson`, the `final` fields, `props`
3. Seed script: added the 3 keys as `null`, so the emulator document has the same shape as the real one
4. Tests: present, missing, wrong type, and equality. Mutation: removing `restaurantPhone` from `props` made the equality test fail

## Files
- `lib/features/app_config/domain/entities/app_config.dart` — 3 nullable fields, parsed and in `props`
- `functions/seed/seed-config.ts` — seeds the 3 keys as `null`
- `test/features/app_config/domain/entities/app_config_test.dart` — 2 tests extended, 2 new tests

## Principles & patterns
- **Fail loudly on bad data** — the cast throws on a wrong type, it never falls back to a default — overkill for purely visual data where a fallback is harmless
- **Remote config over hardcoded values** — links and phone change with no release — overkill for values that never change (e.g. the package id)
- **Value equality (`Equatable`)** — every field is in `props` — skip it for objects that are never compared

## Tests
- `should parse all fields when fromJson has complete data` — now checks the 3 new fields too
- `should default optional fields to null when fromJson omits them` — missing = `null`, no crash (an old config document has no such keys)
- `should throw when fromJson has a store or phone field of wrong type` — a number in place of a string throws `TypeError` (an admin typo is caught)
- `should not be equal when only the store or phone fields differ` — guards `props`. Proven with a mutation
- Not tested: `null` written explicitly in JSON. It is the same `as String?` path as a missing key

## Quiz
1. Why does a wrong type throw, when a missing key gives `null`? What does each mean for the admin?
2. What happens on the splash if `restaurantPhone` is the number `201000` in Firestore? Follow it through the layers
3. Why must the new fields be in `props`? Give a bug that would happen without them
4. Why is the phone a `String` and not an `int`?
5. Where should "is this a valid https link" be checked, and why not in `fromJson`?

## Diff
````diff
diff --git a/functions/seed/seed-config.ts b/functions/seed/seed-config.ts
index 41ad0f3..e6e7869 100644
--- a/functions/seed/seed-config.ts
+++ b/functions/seed/seed-config.ts
@@ -13,6 +13,9 @@ const configData = {
   isUnderMaintenance: false,
   maintenanceMessage: null,
   maintenanceReturnTime: null,
+  androidStoreUrl: null,
+  iosStoreUrl: null,
+  restaurantPhone: null,
 };
 
 await db.doc('config/app').set(configData);
diff --git a/lib/features/app_config/domain/entities/app_config.dart b/lib/features/app_config/domain/entities/app_config.dart
index b460ebe..0d15883 100644
--- a/lib/features/app_config/domain/entities/app_config.dart
+++ b/lib/features/app_config/domain/entities/app_config.dart
@@ -7,6 +7,9 @@ final class AppConfig extends Equatable {
     required this.isUnderMaintenance,
     this.maintenanceMessage,
     this.maintenanceReturnTime,
+    this.androidStoreUrl,
+    this.iosStoreUrl,
+    this.restaurantPhone,
   });
 
   factory AppConfig.fromJson(Map<String, dynamic> json) {
@@ -16,6 +19,9 @@ final class AppConfig extends Equatable {
       isUnderMaintenance: json['isUnderMaintenance'] as bool,
       maintenanceMessage: json['maintenanceMessage'] as String?,
       maintenanceReturnTime: json['maintenanceReturnTime'] as String?,
+      androidStoreUrl: json['androidStoreUrl'] as String?,
+      iosStoreUrl: json['iosStoreUrl'] as String?,
+      restaurantPhone: json['restaurantPhone'] as String?,
     );
   }
 
@@ -24,6 +30,9 @@ final class AppConfig extends Equatable {
   final bool isUnderMaintenance;
   final String? maintenanceMessage;
   final String? maintenanceReturnTime;
+  final String? androidStoreUrl;
+  final String? iosStoreUrl;
+  final String? restaurantPhone;
 
   @override
   List<Object?> get props => [
@@ -32,5 +41,8 @@ final class AppConfig extends Equatable {
     isUnderMaintenance,
     maintenanceMessage,
     maintenanceReturnTime,
+    androidStoreUrl,
+    iosStoreUrl,
+    restaurantPhone,
   ];
 }
diff --git a/test/features/app_config/domain/entities/app_config_test.dart b/test/features/app_config/domain/entities/app_config_test.dart
index 595c427..97be82a 100644
--- a/test/features/app_config/domain/entities/app_config_test.dart
+++ b/test/features/app_config/domain/entities/app_config_test.dart
@@ -8,6 +8,10 @@ void main() {
     'isUnderMaintenance': false,
     'maintenanceMessage': 'نرجع قريب',
     'maintenanceReturnTime': '2026-12-01T10:00:00Z',
+    'androidStoreUrl':
+        'https://play.google.com/store/apps/details?id=com.hika.app',
+    'iosStoreUrl': 'https://apps.apple.com/app/id123456789',
+    'restaurantPhone': '+201000000000',
   };
 
   group('AppConfig.fromJson', () {
@@ -19,18 +23,66 @@ void main() {
       expect(config.isUnderMaintenance, false);
       expect(config.maintenanceMessage, 'نرجع قريب');
       expect(config.maintenanceReturnTime, '2026-12-01T10:00:00Z');
+      expect(
+        config.androidStoreUrl,
+        'https://play.google.com/store/apps/details?id=com.hika.app',
+      );
+      expect(config.iosStoreUrl, 'https://apps.apple.com/app/id123456789');
+      expect(config.restaurantPhone, '+201000000000');
     });
 
-    test('should default optional fields to null when fromJson omits them',
-        () {
+    test('should default optional fields to null when fromJson omits them', () {
       final json = Map<String, dynamic>.of(completeJson)
         ..remove('maintenanceMessage')
-        ..remove('maintenanceReturnTime');
+        ..remove('maintenanceReturnTime')
+        ..remove('androidStoreUrl')
+        ..remove('iosStoreUrl')
+        ..remove('restaurantPhone');
 
       final config = AppConfig.fromJson(json);
 
       expect(config.maintenanceMessage, isNull);
       expect(config.maintenanceReturnTime, isNull);
+      expect(config.androidStoreUrl, isNull);
+      expect(config.iosStoreUrl, isNull);
+      expect(config.restaurantPhone, isNull);
+    });
+
+    test(
+      'should throw when fromJson has a store or phone field of wrong type',
+      () {
+        for (final field in [
+          'androidStoreUrl',
+          'iosStoreUrl',
+          'restaurantPhone',
+        ]) {
+          final json = Map<String, dynamic>.of(completeJson)..[field] = 201000;
+
+          expect(
+            () => AppConfig.fromJson(json),
+            throwsA(isA<TypeError>()),
+            reason: 'non-string $field should throw',
+          );
+        }
+      },
+    );
+
+    test('should not be equal when only the store or phone fields differ', () {
+      final config = AppConfig.fromJson(completeJson);
+
+      for (final field in [
+        'androidStoreUrl',
+        'iosStoreUrl',
+        'restaurantPhone',
+      ]) {
+        final json = Map<String, dynamic>.of(completeJson)..remove(field);
+
+        expect(
+          AppConfig.fromJson(json),
+          isNot(config),
+          reason: '$field must be in props',
+        );
+      }
     });
 
     test('should throw when fromJson missing required field', () {
````
