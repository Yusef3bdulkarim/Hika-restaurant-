# design_system-03-02 — Clock time

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- Times show on tracking, slots, opening hours and order history. The design wants 12h with `ص` / `م` (`9:30 م`, `1:00 ص`) and writes midnight as `12 ص`.

## Assumptions
- Plan assumption 4: only midnight drops the minutes; noon stays `12:00 م`.
- **Added:** non-breaking space before `ص` / `م`, for the same reason as `ج.م` (the period never wraps alone). The design states it only for money.
- `time()` reads the `DateTime`'s own hour and minute (local time). Converting from server UTC is the caller's job, done once in the data layer.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Hand-made 12h math | `DateFormat.jm('ar')` | `intl` with Arabic locales can switch digits / add marks (measured in 03-01); 12h math is 3 lines | Not reused for other date formats (none needed yet) |
| Return a record `({String clock, bool isAm})` | Return the final Arabic string | Pure function knows no Arabic; the l10n extension picks `timeAm` / `timePm` | Two steps instead of one |
| Two ARB keys `timeAm` / `timePm` | One key with an `{period}` placeholder | Each key is a full phrase a translator can reorder; no Arabic word built in code | One more key |
| `ArgumentError` on bad hour / minute | Clamp or wrap | Bad input = caller bug → fail loudly (project rule: no silent defaults) | — |
| Midnight special case only | Drop `:00` for every whole hour | The design writes `1:00 ص` and `12 ص` → only midnight is special | Looks like an inconsistency, but it is the design |

## Thinking steps
1. List the cases from the design: `9:30 م`, `1:00 ص`, `12 ص`; derive the edges: `00:30`, noon, minutes < 10.
2. `hour % 12 == 0 ? 12 : hour % 12` covers both 0 and 12.
3. Midnight check before the general path.
4. Mutation: delete the midnight line → `12 ص` test fails with `12:00 ص` ✔.

## Files
- `lib/core/utils/formatters.dart` — `formatClock`, `HikaFormatters.time`.
- `lib/core/l10n/app_ar.arb` — `timeAm`, `timePm`; generated l10n updated.
- `test/core/utils/formatters_test.dart` — 8 new tests.

## Principles & patterns
- **Records for small multi-value returns** — no class needed — overkill when the values travel far (then a named class).
- **Edge-case-driven tests** — midnight, half past midnight, noon, padding, out of range.
- **Fail loudly** on invalid input.

## Tests
- `formatClock`: `should pad minutes to two digits when minute is below 10` · `should throw ArgumentError when hour is out of range` · `should throw ArgumentError when minute is out of range`.
- `time`: `should show 9:30 م when time is 21:30` · `should show 1:00 ص when time is 01:00` · `should show 12 ص when time is midnight` · `should show 12:30 ص when time is 00:30` · `should show 12:00 م when time is noon`.
- Not tested: `DateTime` with seconds (ignored by design).

## Quiz
1. Why does `hour % 12 == 0 ? 12 : hour % 12` give the right 12h hour for both 0 and 12?
2. Why is midnight `12 ص` but 1 am `1:00 ص`?
3. Why return `isAm` instead of the Arabic word?
4. Why throw on hour 24 instead of treating it as midnight?
5. Where should UTC → local conversion happen, and why not inside `time()`?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Backfilled from commit(s): 61b645e 63ad14d. -->

### 61b645e — feat(design-system): add 12h clock time formatter

````diff
diff --git a/lib/core/l10n/app_ar.arb b/lib/core/l10n/app_ar.arb
index 886117a..1224fb0 100644
--- a/lib/core/l10n/app_ar.arb
+++ b/lib/core/l10n/app_ar.arb
@@ -17,5 +17,25 @@
         "example": "220"
       }
     }
+  },
+  "timeAm": "{time}\u00A0ص",
+  "@timeAm": {
+    "description": "Clock time before noon, 12h (e.g. 9:30 ص). time is pre-formatted with Western digits. Non-breaking space keeps the period on the same line.",
+    "placeholders": {
+      "time": {
+        "type": "String",
+        "example": "9:30"
+      }
+    }
+  },
+  "timePm": "{time}\u00A0م",
+  "@timePm": {
+    "description": "Clock time from noon, 12h (e.g. 9:30 م). time is pre-formatted with Western digits. Non-breaking space keeps the period on the same line.",
+    "placeholders": {
+      "time": {
+        "type": "String",
+        "example": "9:30"
+      }
+    }
   }
 }
diff --git a/lib/core/utils/formatters.dart b/lib/core/utils/formatters.dart
index 79e382d..7057c93 100644
--- a/lib/core/utils/formatters.dart
+++ b/lib/core/utils/formatters.dart
@@ -10,8 +10,29 @@ final _fraction = NumberFormat('#,##0.00', 'en');
 String formatNumber(num value) =>
     (value % 1 == 0 ? _whole : _fraction).format(value);
 
+/// 24h → 12h clock: `(21, 30)` → `9:30` (pm), `(1, 0)` → `1:00` (am).
+/// Midnight is `12` with no minutes, as the design writes it («12 ص»).
+({String clock, bool isAm}) formatClock(int hour, int minute) {
+  if (hour < 0 || hour > 23) {
+    throw ArgumentError.value(hour, 'hour', 'must be 0-23');
+  }
+  if (minute < 0 || minute > 59) {
+    throw ArgumentError.value(minute, 'minute', 'must be 0-59');
+  }
+  final isAm = hour < 12;
+  if (hour == 0 && minute == 0) return (clock: '12', isAm: isAm);
+  final hour12 = hour % 12 == 0 ? 12 : hour % 12;
+  return (clock: '$hour12:${minute.toString().padLeft(2, '0')}', isAm: isAm);
+}
+
 /// Display text built from l10n strings, e.g. `l10n.money(220)`.
 extension HikaFormatters on AppLocalizations {
   /// `220` → `220 ج.م` (non-breaking space). [amount] is in pounds.
   String money(num amount) => moneyAmount(formatNumber(amount));
+
+  /// `21:30` → `9:30 م` (non-breaking space). Uses the local hour and minute.
+  String time(DateTime value) {
+    final (:clock, :isAm) = formatClock(value.hour, value.minute);
+    return isAm ? timeAm(clock) : timePm(clock);
+  }
 }
diff --git a/test/core/utils/formatters_test.dart b/test/core/utils/formatters_test.dart
index b4215f7..ffc6686 100644
--- a/test/core/utils/formatters_test.dart
+++ b/test/core/utils/formatters_test.dart
@@ -30,6 +30,46 @@ void main() {
     });
   });
 
+  group('formatClock', () {
+    test('should pad minutes to two digits when minute is below 10', () {
+      expect(formatClock(9, 5), (clock: '9:05', isAm: true));
+    });
+
+    test('should throw ArgumentError when hour is out of range', () {
+      expect(() => formatClock(24, 0), throwsArgumentError);
+    });
+
+    test('should throw ArgumentError when minute is out of range', () {
+      expect(() => formatClock(10, 60), throwsArgumentError);
+    });
+  });
+
+  group('HikaFormatters.time', () {
+    final l10n = lookupAppLocalizations(const Locale('ar'));
+    String at(int hour, int minute) =>
+        l10n.time(DateTime(2026, 11, 28, hour, minute));
+
+    test('should show 9:30 م when time is 21:30', () {
+      expect(at(21, 30), '9:30$nbspم');
+    });
+
+    test('should show 1:00 ص when time is 01:00', () {
+      expect(at(1, 0), '1:00$nbspص');
+    });
+
+    test('should show 12 ص when time is midnight', () {
+      expect(at(0, 0), '12$nbspص');
+    });
+
+    test('should show 12:30 ص when time is 00:30', () {
+      expect(at(0, 30), '12:30$nbspص');
+    });
+
+    test('should show 12:00 م when time is noon', () {
+      expect(at(12, 0), '12:00$nbspم');
+    });
+  });
+
   group('HikaFormatters.money', () {
     final l10n = lookupAppLocalizations(const Locale('ar'));
 
````

### 63ad14d — fix(design-system): address formatters review nits

````diff
diff --git a/lib/core/utils/formatters.dart b/lib/core/utils/formatters.dart
index 7057c93..ba8a4cb 100644
--- a/lib/core/utils/formatters.dart
+++ b/lib/core/utils/formatters.dart
@@ -6,9 +6,16 @@ import '../l10n/generated/app_localizations.dart';
 final _whole = NumberFormat('#,##0', 'en');
 final _fraction = NumberFormat('#,##0.00', 'en');
 
-/// `25000` → `25,000`, `13.5` → `13.50`. No decimals when [value] is whole.
-String formatNumber(num value) =>
-    (value % 1 == 0 ? _whole : _fraction).format(value);
+/// `25000` → `25,000`, `13.5` → `13.50`. Rounded to 2 decimals first, then
+/// shown with no decimals when whole (`220.004` → `220`, `-0.001` → `0`).
+/// Throws [ArgumentError] for NaN or infinity: a bad amount must not reach the screen.
+String formatNumber(num value) {
+  if (!value.isFinite) {
+    throw ArgumentError.value(value, 'value', 'must be finite');
+  }
+  final rounded = (value * 100).round() / 100;
+  return (rounded % 1 == 0 ? _whole : _fraction).format(rounded);
+}
 
 /// 24h → 12h clock: `(21, 30)` → `9:30` (pm), `(1, 0)` → `1:00` (am).
 /// Midnight is `12` with no minutes, as the design writes it («12 ص»).
@@ -30,7 +37,8 @@ extension HikaFormatters on AppLocalizations {
   /// `220` → `220 ج.م` (non-breaking space). [amount] is in pounds.
   String money(num amount) => moneyAmount(formatNumber(amount));
 
-  /// `21:30` → `9:30 م` (non-breaking space). Uses the local hour and minute.
+  /// `21:30` → `9:30 م` (non-breaking space). Uses [value]'s hour and minute
+  /// as given: convert a UTC time with `toLocal()` first.
   String time(DateTime value) {
     final (:clock, :isAm) = formatClock(value.hour, value.minute);
     return isAm ? timeAm(clock) : timePm(clock);
diff --git a/test/core/utils/formatters_locale_test.dart b/test/core/utils/formatters_locale_test.dart
new file mode 100644
index 0000000..670e63d
--- /dev/null
+++ b/test/core/utils/formatters_locale_test.dart
@@ -0,0 +1,15 @@
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/utils/formatters.dart';
+import 'package:intl/intl.dart';
+
+// Own file = own isolate: the default locale is set before the formatter's
+// cached NumberFormat instances are first created.
+void main() {
+  setUpAll(() => Intl.defaultLocale = 'ar_EG'); // uses Arabic-Indic digits
+
+  group('formatNumber', () {
+    test('should use Western digits when device locale is ar_EG', () {
+      expect(formatNumber(-1234567.89), '-1,234,567.89');
+    });
+  });
+}
diff --git a/test/core/utils/formatters_test.dart b/test/core/utils/formatters_test.dart
index ffc6686..a79d40b 100644
--- a/test/core/utils/formatters_test.dart
+++ b/test/core/utils/formatters_test.dart
@@ -4,29 +4,48 @@ import 'package:hika_app/core/l10n/generated/app_localizations.dart';
 import 'package:hika_app/core/utils/formatters.dart';
 
 void main() {
-  const nbsp = ' ';
+  final nbsp = String.fromCharCode(0xA0);
+  final l10n = lookupAppLocalizations(const Locale('ar'));
 
   group('formatNumber', () {
     test('should group thousands with a comma when value is 25000', () {
       expect(formatNumber(25000), '25,000');
     });
 
-    test('should show no decimals when value is whole', () {
+    test('should show no decimals when value is a whole int', () {
       expect(formatNumber(220), '220');
+    });
+
+    test('should show no decimals when value is a whole double', () {
       expect(formatNumber(220.0), '220');
     });
 
     test('should show two decimals when value has a fraction', () {
       expect(formatNumber(13.35), '13.35');
+    });
+
+    test('should pad to two decimals when fraction has one digit', () {
       expect(formatNumber(13.5), '13.50');
     });
 
+    test('should show no decimals when fraction rounds away', () {
+      expect(formatNumber(220.004), '220');
+    });
+
+    test('should show 0 without a sign when tiny negative rounds to zero', () {
+      expect(formatNumber(-0.001), '0');
+    });
+
     test('should keep the minus sign when value is negative', () {
       expect(formatNumber(-20), '-20');
     });
 
-    test('should use Western digits when value is formatted', () {
-      expect(formatNumber(1234567.89), matches(RegExp(r'^[0-9,.]+$')));
+    test('should throw ArgumentError when value is NaN', () {
+      expect(() => formatNumber(double.nan), throwsArgumentError);
+    });
+
+    test('should throw ArgumentError when value is infinite', () {
+      expect(() => formatNumber(double.infinity), throwsArgumentError);
     });
   });
 
@@ -35,17 +54,32 @@ void main() {
       expect(formatClock(9, 5), (clock: '9:05', isAm: true));
     });
 
-    test('should throw ArgumentError when hour is out of range', () {
+    test('should mark pm when hour is 12', () {
+      expect(formatClock(12, 30), (clock: '12:30', isAm: false));
+    });
+
+    test('should accept 23:59 when it is the last minute of the day', () {
+      expect(formatClock(23, 59), (clock: '11:59', isAm: false));
+    });
+
+    test('should throw ArgumentError when hour is above 23', () {
       expect(() => formatClock(24, 0), throwsArgumentError);
     });
 
-    test('should throw ArgumentError when minute is out of range', () {
+    test('should throw ArgumentError when hour is negative', () {
+      expect(() => formatClock(-1, 0), throwsArgumentError);
+    });
+
+    test('should throw ArgumentError when minute is above 59', () {
       expect(() => formatClock(10, 60), throwsArgumentError);
     });
+
+    test('should throw ArgumentError when minute is negative', () {
+      expect(() => formatClock(10, -1), throwsArgumentError);
+    });
   });
 
   group('HikaFormatters.time', () {
-    final l10n = lookupAppLocalizations(const Locale('ar'));
     String at(int hour, int minute) =>
         l10n.time(DateTime(2026, 11, 28, hour, minute));
 
@@ -71,10 +105,16 @@ void main() {
   });
 
   group('HikaFormatters.money', () {
-    final l10n = lookupAppLocalizations(const Locale('ar'));
-
     test('should join amount and ج.م with a non-breaking space when money is formatted', () {
       expect(l10n.money(25000), '25,000$nbspج.م');
     });
+
+    test('should show two decimals when money has a fraction', () {
+      expect(l10n.money(13.5), '13.50$nbspج.م');
+    });
+
+    test('should keep the minus sign when money is a discount', () {
+      expect(l10n.money(-20), '-20$nbspج.م');
+    });
   });
 }
````
