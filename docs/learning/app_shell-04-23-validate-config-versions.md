# app_shell-04-23 — Validate config versions at the data boundary

## Problem
- A malformed version in Firestore (`""`, `1.2.0-beta`, `1.0.0+3`) made `compareVersions` (`int.parse`) throw inside the `StartSplash` handler → splash stuck on loading, no retry (review finding R1)

## Assumptions
- Valid version = numeric parts separated by dots, any count (`1`, `1.2`, `1.2.3.4`) — no pre-release or build suffix in the config
- The app's own version (from `package_info`) is trusted; only remote input is validated

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Validate in `AppConfig.fromJson` | try/catch in `SplashBloc` · make `compareVersions` tolerant | Bad remote data stops at the boundary; bloc and utils get clean input | `fromJson` grows a small helper |
| Throw `FormatException` | return `null` / default `0.0.0` | Fails loudly (project rule: no silent defaults); repo already maps it to `ServerFailure` → splash problem state + retry | One bad field blocks the whole config |
| Regex `^\d+(\.\d+)*$` | `Version` package (pub_semver) | No new dependency for a 1-line check | No semver features (not needed) |
| `compareVersions` unchanged | harden it too | Single point of validation; plan said so | Relies on callers passing validated input |

## Thinking steps
1. Trace the crash: Firestore → `fromJson` (accepts any `String`) → bloc → `int.parse` throws outside any `ApiResult`
2. Find where errors are already converted: repository catches exceptions → `ServerFailure`
3. Move the failure earlier, into `fromJson`, so the existing path handles it
4. Write failing tests first (entity + repository), then add `_version`

## Files
- `lib/features/app_config/domain/entities/app_config.dart` — `_version` helper + `_versionPattern`, used for both version fields
- `test/.../domain/entities/app_config_test.dart` — malformed versions rejected, valid ones accepted
- `test/.../data/repositories/app_config_repository_impl_test.dart` — malformed version → `ServerFailure`

## Principles & patterns
- **Validate at the boundary** — remote JSON checked once on entry — overkill for values the app produces itself
- **Fail loudly** — `FormatException` instead of a fallback version — a default would silently skip a forced update
- **Reuse the existing error path** — no new `Failure` type — a new type would only help if the UI needed a different message

## Tests
- `should throw FormatException when minSupportedVersion is malformed` / `... latestVersion ...` — 5 bad inputs each (empty, pre-release, build, empty part, leading space)
- `should accept versions with one to many numeric parts` — guards against an over-strict regex
- `should return ServerFailure when a version is malformed` — proves the splash gets a `Failure`, not an exception
- Not tested: huge numbers that pass the regex but overflow `int.parse` — unrealistic for a version, low value

## Quiz
1. Why validate in `fromJson` instead of wrapping `compareVersions` in try/catch inside the bloc?
2. What would go wrong if an invalid version fell back to `0.0.0`?
3. Why does `1.0` vs `1.0.0` still compare as equal?
4. Which existing piece turns the `FormatException` into a retryable splash state?
5. Name an input that passes the regex but could still break `int.parse`.

## Diff
````diff
diff --git a/lib/features/app_config/domain/entities/app_config.dart b/lib/features/app_config/domain/entities/app_config.dart
index 4c5bdf5..5017435 100644
--- a/lib/features/app_config/domain/entities/app_config.dart
+++ b/lib/features/app_config/domain/entities/app_config.dart
@@ -14,8 +14,8 @@ final class AppConfig extends Equatable {
 
   factory AppConfig.fromJson(Map<String, dynamic> json) {
     return AppConfig(
-      minSupportedVersion: json['minSupportedVersion'] as String,
-      latestVersion: json['latestVersion'] as String,
+      minSupportedVersion: _version(json, 'minSupportedVersion'),
+      latestVersion: _version(json, 'latestVersion'),
       isUnderMaintenance: json['isUnderMaintenance'] as bool,
       maintenanceMessage: json['maintenanceMessage'] as String?,
       maintenanceReturnTime: json['maintenanceReturnTime'] as DateTime?,
@@ -25,6 +25,18 @@ final class AppConfig extends Equatable {
     );
   }
 
+  /// Numeric parts only (`1`, `1.2`, `1.2.3`), so `compareVersions` can
+  /// trust its input. Anything else fails the whole config loudly.
+  static String _version(Map<String, dynamic> json, String key) {
+    final value = json[key] as String;
+    if (!_versionPattern.hasMatch(value)) {
+      throw FormatException('Invalid $key', value);
+    }
+    return value;
+  }
+
+  static final _versionPattern = RegExp(r'^\d+(\.\d+)*$');
+
   final String minSupportedVersion;
   final String latestVersion;
   final bool isUnderMaintenance;
diff --git a/test/features/app_config/data/repositories/app_config_repository_impl_test.dart b/test/features/app_config/data/repositories/app_config_repository_impl_test.dart
index 3b44fe5..f2e2210 100644
--- a/test/features/app_config/data/repositories/app_config_repository_impl_test.dart
+++ b/test/features/app_config/data/repositories/app_config_repository_impl_test.dart
@@ -85,5 +85,17 @@ void main() {
       final failure = (result as ApiFailure<AppConfig>).failure;
       expect(failure, isA<ServerFailure>());
     });
+
+    test('should return ServerFailure when a version is malformed', () async {
+      when(() => mockDataSource.getAppConfig()).thenAnswer(
+        (_) async => {...configJson, 'latestVersion': '1.2.0-beta'},
+      );
+
+      final result = await repository.getAppConfig();
+
+      expect(result, isA<ApiFailure<AppConfig>>());
+      final failure = (result as ApiFailure<AppConfig>).failure;
+      expect(failure, isA<ServerFailure>());
+    });
   });
 }
diff --git a/test/features/app_config/domain/entities/app_config_test.dart b/test/features/app_config/domain/entities/app_config_test.dart
index c729585..8227aaf 100644
--- a/test/features/app_config/domain/entities/app_config_test.dart
+++ b/test/features/app_config/domain/entities/app_config_test.dart
@@ -102,6 +102,30 @@ void main() {
       }
     });
 
+    for (final field in ['minSupportedVersion', 'latestVersion']) {
+      test('should throw FormatException when $field is malformed', () {
+        for (final version in ['', '1.2.0-beta', '1.0.0+3', '1..0', ' 1.0']) {
+          final json = Map<String, dynamic>.of(completeJson)..[field] = version;
+
+          expect(
+            () => AppConfig.fromJson(json),
+            throwsA(isA<FormatException>()),
+            reason: '"$version" should be rejected',
+          );
+        }
+      });
+    }
+
+    test('should accept versions with one to many numeric parts', () {
+      for (final version in ['1', '1.0', '1.0.0', '10.20.30.4']) {
+        final json = Map<String, dynamic>.of(completeJson)
+          ..['minSupportedVersion'] = version
+          ..['latestVersion'] = version;
+
+        expect(AppConfig.fromJson(json).latestVersion, version);
+      }
+    });
+
     test('should throw when fromJson missing required field', () {
       for (final field in [
         'minSupportedVersion',
````
