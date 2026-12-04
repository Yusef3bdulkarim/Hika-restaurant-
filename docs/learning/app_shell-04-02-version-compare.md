# app_shell-04-02 — Version comparison utility

## Problem
- السبلاش Bloc محتاج يقارن version strings عشان يقرر: force update / optional update / continue. محتاج pure function في الـdomain layer.

## Assumptions
- الـversions دايما بالصيغة `major.minor.patch` (3 segments بالظبط) — مفيش validation لأن الـvalues بتيجي من AppConfig اللي بيجي من Firestore ومفروض تكون صح.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `int compareVersions(String a, String b)` — sign like `Comparable` (negative / 0 / positive) | return `enum` (less/equal/greater) أو `bool isLess(a, b)` | الـsign convention متعارف عليه في كل اللغات (`Comparable`, `strcmp`), وبيخلي الـcaller يكتب `< 0` / `== 0` / `> 0` بشكل طبيعي | الـcaller لازم يعرف الـconvention — مش self-documenting زي enum |
| top-level function مش static method في class | static method | 3 lines of logic ما بتستاهلش class — no state, no injection | لو احتجنا نـmock الـcomparison في testing هنحتاج نغلفها |
| `domain/utils/` folder | مكانها في `core/utils/` | الـfunction خاصة بـapp_config domain logic (version gates). لو اتستخدمت في أكتر من feature ننقلها لـcore | زيادة folder لـ3 lines |

## Thinking steps
1. الـplan قال "splits on `.`, compares each segment as `int`" — الـlogic واضح
2. `int.parse` هيـthrow لو الـsegment مش valid integer — اللي هو السلوك الصح لـinternal data
3. نفف الـloop على 3 segments، لو فيه diff نرجعه، لو لأ نرجع 0
4. الـtests تغطي: equal / a<b / a>b / minor dominates / patch dominates

## Files
- [lib/features/app_config/domain/utils/version_compare.dart](../../../lib/features/app_config/domain/utils/version_compare.dart) — pure function: splits version string, compares segment by segment
- [test/features/app_config/domain/utils/version_compare_test.dart](../../../test/features/app_config/domain/utils/version_compare_test.dart) — 5 tests covering all comparison cases

## Principles & patterns
- **Pure function** — no side effects, no dependencies → trivial to test, trivial to reason about → overkill لو الـlogic محتاج state أو external data
- **Domain purity** — no Flutter imports, no data layer dependencies → لو حطيت `flutter/material.dart` هنا هيـviolate الـarchitecture rule في CLAUDE.md

## Tests
- `should return 0 when versions are equal` — الـbase case: نفس الـversion = no gate triggered
- `should return negative when a < b` — `1.0.0 < 2.0.0`: الـmajor يفرق
- `should return positive when a > b` — `2.0.0 > 1.0.0`: عكس الحالة اللي فاتت
- `should compare minor when major is equal` — لو الـmajor متساوي، الـminor يفرق
- `should compare patch when major and minor are equal` — الـpatch هو الـtiebreaker الأخير

## Quiz
1. ليه `compareVersions` بترجع `int` وليس `bool`؟ وإمتى ده بيفيد الـcaller؟
2. لو الـversion string جه `"1.2"` بدل `"1.2.3"` — الكود هيعمل إيه؟ وليه ده مش مشكلة في السياق ده؟
3. إيه الفرق بين حط الـfunction دي في `domain/utils/` و`core/utils/`؟ وامتى ننقلها لـcore؟

## Diff

````diff
diff --git a/lib/features/app_config/domain/utils/version_compare.dart b/lib/features/app_config/domain/utils/version_compare.dart
new file mode 100644
index 0000000..61a8c2b
--- /dev/null
+++ b/lib/features/app_config/domain/utils/version_compare.dart
@@ -0,0 +1,9 @@
+int compareVersions(String a, String b) {
+  final aParts = a.split('.').map(int.parse).toList();
+  final bParts = b.split('.').map(int.parse).toList();
+  for (var i = 0; i < 3; i++) {
+    final diff = aParts[i] - bParts[i];
+    if (diff != 0) return diff;
+  }
+  return 0;
+}
diff --git a/test/features/app_config/domain/utils/version_compare_test.dart b/test/features/app_config/domain/utils/version_compare_test.dart
new file mode 100644
index 0000000..82e999b
--- /dev/null
+++ b/test/features/app_config/domain/utils/version_compare_test.dart
@@ -0,0 +1,28 @@
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/features/app_config/domain/utils/version_compare.dart';
+
+void main() {
+  group('compareVersions', () {
+    test('should return 0 when versions are equal', () {
+      expect(compareVersions('1.2.3', '1.2.3'), 0);
+    });
+
+    test('should return negative when a < b', () {
+      expect(compareVersions('1.0.0', '2.0.0'), isNegative);
+    });
+
+    test('should return positive when a > b', () {
+      expect(compareVersions('2.0.0', '1.0.0'), isPositive);
+    });
+
+    test('should compare minor when major is equal', () {
+      expect(compareVersions('1.1.0', '1.2.0'), isNegative);
+      expect(compareVersions('1.3.0', '1.2.0'), isPositive);
+    });
+
+    test('should compare patch when major and minor are equal', () {
+      expect(compareVersions('1.2.3', '1.2.4'), isNegative);
+      expect(compareVersions('1.2.5', '1.2.4'), isPositive);
+    });
+  });
+}
````
