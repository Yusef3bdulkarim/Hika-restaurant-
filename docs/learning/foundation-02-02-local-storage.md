# foundation-02-02 — LocalStorage

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- Cart, recent searches and similar small data must survive app restarts (D2). Features should not talk to `shared_preferences` directly or parse JSON themselves.

## Assumptions
- `shared_preferences` 2.5.6 → uses `SharedPreferencesAsync` (the legacy `SharedPreferences` class is the old API).
- JSON only for now; bool/int helpers added by the epic that needs them (E2 first-launch flag).
- Added one test not in the plan: remove failure (same rule as read/write).

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `SharedPreferencesAsync` | Legacy `SharedPreferences`, `SharedPreferencesWithCache` | Current recommended API; always reads the real stored value (no stale cache) | Every read is async |
| Data source **throws** `CacheException`; repository maps to `CacheFailure` | Return `ApiResult` from `LocalStorage` | Same shape as Firebase data sources later: data sources throw, repositories catch → one rule everywhere | Each repository has a try/catch |
| `CacheException(cause)` keeps the original error | No cause | Debugging (`toString`) without exposing it to UI | — |
| Catch `on Exception` / `on FormatException`, not everything | `catch (e)` | `jsonEncode` on a non-JSON object throws an `Error` = programmer bug → should crash in dev, not become a "cache" failure | Bug surfaces as crash (wanted) |
| Prefs injected in constructor | Create `SharedPreferencesAsync()` inside | Mockable in tests; DI decides the instance (task 03) | — |
| Returns `Object?` | `Map<String, dynamic>?` | Covers maps and lists (recent searches); caller casts with `strict-casts` | Caller must cast |

## Thinking steps
1. Define the contract by its consumers: read (may be missing), write, remove.
2. List what can fail: plugin I/O, corrupt stored text → both become `CacheException`.
3. Separate "missing" (`null`, normal) from "broken" (exception, abnormal).
4. Mock the plugin with mocktail; one test per behavior.

## Files
- `lib/core/error/exceptions.dart` — `CacheException`.
- `lib/core/storage/local_storage.dart` — JSON read/write/remove wrapper.
- `test/core/storage/local_storage_test.dart` — 8 tests.
- `pubspec.yaml` / `.lock` — `shared_preferences`.

## Principles & patterns
- **Adapter / wrapper** — hides the plugin behind our own small API — overkill if only one place ever used prefs.
- **Dependency injection via constructor** — enables mocking.
- **Exceptions in data sources, `Failure` from repositories** — the error boundary rule.

## Tests
- Valid JSON → decoded; missing key → `null` (empty state is not an error).
- Corrupt JSON / plugin read / write / remove failure → `CacheException` (no silent failures).
- Write stores exactly the encoded string (`verify`).
- Not tested: real device storage (plugin's responsibility).

## Quiz
1. Why is "key missing" `null` but "corrupt JSON" an exception?
2. Why does `LocalStorage` throw instead of returning `ApiResult`?
3. What happens if someone calls `writeJson(key, DateTime.now())`? Why is that OK?
4. Why inject `SharedPreferencesAsync` instead of creating it inside the class?
5. In a test, what would break if `readJson` used `catch (e)` for everything?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Backfilled from commit(s): cf11e1d 3bf663f. -->

### cf11e1d — feat(core): add LocalStorage wrapper over shared_preferences

````diff
diff --git a/lib/core/error/exceptions.dart b/lib/core/error/exceptions.dart
new file mode 100644
index 0000000..b4aa002
--- /dev/null
+++ b/lib/core/error/exceptions.dart
@@ -0,0 +1,9 @@
+/// Thrown by local data sources; repositories map it to `CacheFailure`.
+final class CacheException implements Exception {
+  const CacheException(this.cause);
+
+  final Object cause;
+
+  @override
+  String toString() => 'CacheException: $cause';
+}
diff --git a/lib/core/storage/local_storage.dart b/lib/core/storage/local_storage.dart
new file mode 100644
index 0000000..d862aca
--- /dev/null
+++ b/lib/core/storage/local_storage.dart
@@ -0,0 +1,45 @@
+import 'dart:convert';
+
+import 'package:shared_preferences/shared_preferences.dart';
+
+import '../error/exceptions.dart';
+
+/// Stores JSON values by key. Throws [CacheException] on any read/write
+/// failure or corrupt stored JSON.
+class LocalStorage {
+  const LocalStorage(this._prefs);
+
+  final SharedPreferencesAsync _prefs;
+
+  /// Returns `null` when [key] has no stored value.
+  Future<Object?> readJson(String key) async {
+    final String? raw;
+    try {
+      raw = await _prefs.getString(key);
+    } on Exception catch (e) {
+      throw CacheException(e);
+    }
+    if (raw == null) return null;
+    try {
+      return jsonDecode(raw);
+    } on FormatException catch (e) {
+      throw CacheException(e);
+    }
+  }
+
+  Future<void> writeJson(String key, Object value) async {
+    try {
+      await _prefs.setString(key, jsonEncode(value));
+    } on Exception catch (e) {
+      throw CacheException(e);
+    }
+  }
+
+  Future<void> remove(String key) async {
+    try {
+      await _prefs.remove(key);
+    } on Exception catch (e) {
+      throw CacheException(e);
+    }
+  }
+}
diff --git a/pubspec.yaml b/pubspec.yaml
index 73f8b49..049ce99 100644
--- a/pubspec.yaml
+++ b/pubspec.yaml
@@ -38,6 +38,7 @@ dependencies:
     sdk: flutter
   intl: ^0.20.3
   equatable: ^3.0.0
+  shared_preferences: ^2.5.6
 
 dev_dependencies:
   flutter_test:
diff --git a/test/core/storage/local_storage_test.dart b/test/core/storage/local_storage_test.dart
new file mode 100644
index 0000000..8be6d27
--- /dev/null
+++ b/test/core/storage/local_storage_test.dart
@@ -0,0 +1,88 @@
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/error/exceptions.dart';
+import 'package:hika_app/core/storage/local_storage.dart';
+import 'package:mocktail/mocktail.dart';
+import 'package:shared_preferences/shared_preferences.dart';
+
+class MockSharedPreferencesAsync extends Mock
+    implements SharedPreferencesAsync {}
+
+void main() {
+  late MockSharedPreferencesAsync prefs;
+  late LocalStorage storage;
+
+  const key = 'cart';
+
+  setUp(() {
+    prefs = MockSharedPreferencesAsync();
+    storage = LocalStorage(prefs);
+  });
+
+  group('readJson', () {
+    test('should return decoded map when key holds valid JSON', () async {
+      when(() => prefs.getString(key)).thenAnswer((_) async => '{"qty":2}');
+
+      final result = await storage.readJson(key);
+
+      expect(result, {'qty': 2});
+    });
+
+    test('should return null when key is missing', () async {
+      when(() => prefs.getString(key)).thenAnswer((_) async => null);
+
+      final result = await storage.readJson(key);
+
+      expect(result, isNull);
+    });
+
+    test(
+      'should throw CacheException when stored value is not valid JSON',
+      () async {
+        when(() => prefs.getString(key)).thenAnswer((_) async => '{broken');
+
+        expect(storage.readJson(key), throwsA(isA<CacheException>()));
+      },
+    );
+
+    test('should throw CacheException when plugin read fails', () async {
+      when(() => prefs.getString(key)).thenThrow(Exception('io'));
+
+      expect(storage.readJson(key), throwsA(isA<CacheException>()));
+    });
+  });
+
+  group('writeJson', () {
+    test('should store encoded JSON when writeJson is called', () async {
+      when(() => prefs.setString(key, any())).thenAnswer((_) async {});
+
+      await storage.writeJson(key, {'qty': 2});
+
+      verify(() => prefs.setString(key, '{"qty":2}')).called(1);
+    });
+
+    test('should throw CacheException when plugin write fails', () async {
+      when(() => prefs.setString(key, any())).thenThrow(Exception('io'));
+
+      expect(
+        storage.writeJson(key, {'qty': 2}),
+        throwsA(isA<CacheException>()),
+      );
+    });
+  });
+
+  group('remove', () {
+    test('should delete key when remove is called', () async {
+      when(() => prefs.remove(key)).thenAnswer((_) async {});
+
+      await storage.remove(key);
+
+      verify(() => prefs.remove(key)).called(1);
+    });
+
+    test('should throw CacheException when plugin remove fails', () async {
+      when(() => prefs.remove(key)).thenThrow(Exception('io'));
+
+      expect(storage.remove(key), throwsA(isA<CacheException>()));
+    });
+  });
+}
````

Generated / asset files (not shown):

```text
 linux/flutter/generated_plugins.cmake         |   1 +
 macos/Flutter/GeneratedPluginRegistrant.swift |   2 +
 pubspec.lock                                  | 167 +++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++-
 windows/flutter/generated_plugins.cmake       |   1 +
 4 files changed, 170 insertions(+), 1 deletion(-)
```

### 3bf663f — fix(core): address core_contracts review nits (only this task's files)

````diff
diff --git a/lib/core/storage/local_storage.dart b/lib/core/storage/local_storage.dart
index d862aca..f34bd82 100644
--- a/lib/core/storage/local_storage.dart
+++ b/lib/core/storage/local_storage.dart
@@ -4,8 +4,9 @@ import 'package:shared_preferences/shared_preferences.dart';
 
 import '../error/exceptions.dart';
 
-/// Stores JSON values by key. Throws [CacheException] on any read/write
-/// failure or corrupt stored JSON.
+/// Stores JSON values by key. Throws [CacheException] on plugin exceptions
+/// and corrupt stored JSON. Non-JSON values passed to [writeJson] throw an
+/// [Error] on purpose (programmer bug).
 class LocalStorage {
   const LocalStorage(this._prefs);
 
````
