# app_shell-04-01 — Packages + first-launch flag

## Problem
- الـ splash flow محتاج يعرف الـ app version (لازم `package_info_plus`) ومحتاج يعرف هو أول launch ولا لأ (bool flag في SharedPreferences)

## Assumptions
- الـ `FirstLaunchLocalDataSource` بيستخدم `SharedPreferencesAsync` مباشرة (مش `LocalStorage`) لأن القيمة bool بسيطة ومحتاجتش JSON serialization
- الـ `PackageInfo` DI registration بييجي في task 03 (SplashBloc) مش هنا
- الـ default لـ `isFirstLaunch` هو `true` لما ما فيش قيمة مخزنة

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `SharedPreferencesAsync` مباشرة بدل `LocalStorage` | استخدام `LocalStorage.readJson` / `writeJson` | bool لا يحتاج JSON؛ `LocalStorage` صُمِّم للـ JSON — استخدامه هنا تكلفة بدون فايدة | لو احتجنا بيانات أعقد في المستقبل هنحتاج نغيّر |
| `CacheException` في الـ data source | ترك الـ exception يعدي لفوق كده بكده | يتطابق مع باقي الـ data sources في الـ project — consistent error boundary | — |
| `registerLazySingleton` في DI | `registerFactory` | الـ data source stateless — instance واحد بيكفي | — |

## Thinking steps
1. الـ plan بيقول نضيف `package_info_plus` و`FirstLaunchLocalDataSource`
2. شوفنا إن `LocalStorage` بيتعامل مع JSON — مش مناسب لـ bool بسيط
3. استخدمنا `SharedPreferencesAsync` مباشرة (موجودة في DI كـ lazySingleton)
4. الـ data source بيفرّق بين "مفيش قيمة مخزنة" (default = `true`) و"اتخزن `false`"
5. أضفنا الـ registration في DI قبل `AppConfigRemoteDataSource`
6. شغّلنا `dart analyze` وبعدين الـ tests

## Files
- `pubspec.yaml` — أضفنا `package_info_plus: ^10.2.2`
- `lib/features/app_config/data/data_sources/first_launch_local_data_source.dart` — الـ data source نفسه
- `lib/core/di/injection.dart` — registration كـ `lazySingleton`
- `test/features/app_config/data/data_sources/first_launch_local_data_source_test.dart` — 4 tests

## Principles & patterns
- **Data boundary** — الـ exceptions بتتحوّل لـ `CacheException` في الـ data source نفسه، مش في الـ caller — لو حصل في أي مكان تاني هيبقى inconsistent
- **Single responsibility** — الـ data source بيعمل حاجة واحدة بس: قراءة وكتابة flag واحد
- **DI as composition root** — الـ wiring بيحصل في `injection.dart` بس، مش في الـ data source نفسه

## Tests
- `should return true when no value stored` — يثبت إن الـ default `true` حتى لو ما اتخزنش حاجة قبل كده
- `should return false after markFirstLaunchDone` — يثبت إن الـ write والـ read بيشتغلوا مع بعض (integration of the two methods)
- `should throw CacheException when storage read throws` — الـ data source لازم يغلّف exceptions من الـ plugin
- `should throw CacheException when storage write throws` — نفس السبب للـ write

## Quiz
1. ليه استخدمنا `SharedPreferencesAsync` مباشرة بدل `LocalStorage`؟
2. لو مفيش قيمة مخزنة، الـ `getBool` بيرجع إيه، وإحنا بنعمل إيه؟
3. لو الـ `SplashBloc` احتاج يعرف هو first launch ولا لأ، هييجي منين الـ `FirstLaunchLocalDataSource`؟
4. ليه الـ data source بيعمل `throw CacheException(e)` بدل ما يترك الـ exception يعدي؟
5. إيه الفرق بين `registerLazySingleton` و`registerFactory` في GetIt؟

## Diff

````diff
diff --git a/lib/core/di/injection.dart b/lib/core/di/injection.dart
index 39486b5..d7080e2 100644
--- a/lib/core/di/injection.dart
+++ b/lib/core/di/injection.dart
@@ -3,6 +3,7 @@ import 'package:get_it/get_it.dart';
 import 'package:shared_preferences/shared_preferences.dart';
 
 import '../../features/app_config/data/data_sources/app_config_remote_data_source.dart';
+import '../../features/app_config/data/data_sources/first_launch_local_data_source.dart';
 import '../../features/app_config/data/repositories/app_config_repository_impl.dart';
 import '../../features/app_config/domain/repositories/app_config_repository.dart';
 import '../../features/app_config/domain/usecases/get_app_config.dart';
@@ -22,6 +23,9 @@ void configureDependencies() {
     ..registerLazySingleton<FirestoreProvider>(FirestoreProvider.new)
     ..registerLazySingleton<SharedPreferencesAsync>(SharedPreferencesAsync.new)
     ..registerLazySingleton<LocalStorage>(() => LocalStorage(sl()))
+    ..registerLazySingleton<FirstLaunchLocalDataSource>(
+      () => FirstLaunchLocalDataSource(sl()),
+    )
     ..registerLazySingleton<AppConfigRemoteDataSource>(
       () => AppConfigRemoteDataSource(sl()),
     )
diff --git a/lib/features/app_config/data/data_sources/first_launch_local_data_source.dart b/lib/features/app_config/data/data_sources/first_launch_local_data_source.dart
new file mode 100644
index 0000000..d3d16f8
--- /dev/null
+++ b/lib/features/app_config/data/data_sources/first_launch_local_data_source.dart
@@ -0,0 +1,27 @@
+import 'package:shared_preferences/shared_preferences.dart';
+
+import '../../../../core/error/exceptions.dart';
+
+class FirstLaunchLocalDataSource {
+  const FirstLaunchLocalDataSource(this._prefs);
+
+  final SharedPreferencesAsync _prefs;
+
+  static const _key = 'is_first_launch';
+
+  Future<bool> isFirstLaunch() async {
+    try {
+      return await _prefs.getBool(_key) ?? true;
+    } on Exception catch (e) {
+      throw CacheException(e);
+    }
+  }
+
+  Future<void> markFirstLaunchDone() async {
+    try {
+      await _prefs.setBool(_key, false);
+    } on Exception catch (e) {
+      throw CacheException(e);
+    }
+  }
+}
diff --git a/test/features/app_config/data/data_sources/first_launch_local_data_source_test.dart b/test/features/app_config/data/data_sources/first_launch_local_data_source_test.dart
new file mode 100644
index 0000000..9954b0c
--- /dev/null
+++ b/test/features/app_config/data/data_sources/first_launch_local_data_source_test.dart
@@ -0,0 +1,59 @@
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/error/exceptions.dart';
+import 'package:hika_app/features/app_config/data/data_sources/first_launch_local_data_source.dart';
+import 'package:mocktail/mocktail.dart';
+import 'package:shared_preferences/shared_preferences.dart';
+
+class _MockPrefs extends Mock implements SharedPreferencesAsync {}
+
+void main() {
+  late _MockPrefs prefs;
+  late FirstLaunchLocalDataSource dataSource;
+
+  setUp(() {
+    prefs = _MockPrefs();
+    dataSource = FirstLaunchLocalDataSource(prefs);
+  });
+
+  group('isFirstLaunch', () {
+    test('should return true when no value stored', () async {
+      when(() => prefs.getBool('is_first_launch'))
+          .thenAnswer((_) async => null);
+
+      final result = await dataSource.isFirstLaunch();
+
+      expect(result, isTrue);
+    });
+
+    test('should return false after markFirstLaunchDone', () async {
+      when(() => prefs.setBool('is_first_launch', false))
+          .thenAnswer((_) async {});
+      when(() => prefs.getBool('is_first_launch'))
+          .thenAnswer((_) async => false);
+
+      await dataSource.markFirstLaunchDone();
+      final result = await dataSource.isFirstLaunch();
+
+      expect(result, isFalse);
+    });
+
+    test('should throw CacheException when storage read throws', () async {
+      when(() => prefs.getBool('is_first_launch'))
+          .thenThrow(Exception('io error'));
+
+      expect(dataSource.isFirstLaunch(), throwsA(isA<CacheException>()));
+    });
+  });
+
+  group('markFirstLaunchDone', () {
+    test('should throw CacheException when storage write throws', () async {
+      when(() => prefs.setBool('is_first_launch', false))
+          .thenThrow(Exception('io error'));
+
+      expect(
+        dataSource.markFirstLaunchDone(),
+        throwsA(isA<CacheException>()),
+      );
+    });
+  });
+}
````
