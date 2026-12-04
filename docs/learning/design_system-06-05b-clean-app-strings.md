# design_system-06-05b — Clean app strings (no tashkeel, no punctuation)

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- New user rule (2026-11-29, `CLAUDE.md` «App text»): Arabic UI text has no tashkeel and no punctuation.
- Existing ARB values, gallery samples and test strings broke it («تعذّر», «جداً», «1 من 5، سيئ», «{label} · {price}»).

## Assumptions
- Scope = user-facing Arabic text: ARB values, gallery samples, test strings that copy them (user answer). Chat and docs are not in scope.
- Allowed (user answers): `ج.م`, number / time formatting (`25,000`, `13.50`, `9:30`), and `{count}/{max}` as a number format.
- `·` in `buttonWithPrice` removed (user answer): «إضافة إلى السلة 220 ج.م».
- Test names (English, e.g. `«تراجع»` inside the name) are not app text → unchanged.
- `بـ` keeps its tatweel: it's a letter joiner, not tashkeel.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Guard test that reads `app_ar.arb` | Lint rule · review only | Breaks the build when a new key breaks the rule; no package needed | Covers the ARB only, not gallery samples (dev-only, never ship) |
| Two tests (tashkeel / punctuation) | One test | One behavior per test; the failure says which rule broke | — |
| Strip allowed parts (`ج.م`, `{…}`, numbers) then match | Allow-list per key | No list to keep in sync | A number-like typo such as `1.2.3` would pass |
| Scripted exact replacements (map of old → new) | Regex that strips all harakat / punctuation everywhere | Exact strings can't touch code, comments or English text by accident | Needed a scan first to build the map |

## Thinking steps
1. Ask the scope (app text / chat / docs), which punctuation, what to do with existing text, `ج.م`, numbers → record the rule in `CLAUDE.md` + plan.
2. Scan string literals with Arabic letters for harakat (`U+064B–U+0652`, `U+0670`) and punctuation; drop false positives (English ARB descriptions, test names).
3. Replace with an exact old → new map, UTF-8 safe, line endings kept; `flutter gen-l10n`; rescan = clean.
4. Write the ARB guard test → it caught `buttonWithPrice` (`·`, no Arabic letters, so the first scan missed it) → asked, removed, fixed the 4 price tests.
5. Mutations: add tashkeel, a comma, a `·` → each fails; `1,250.50 ج.م 9:30` passes.

## Files
- `lib/core/l10n/app_ar.arb` (+ generated) — `buttonLoading`, `buttonWithPrice`, `ratingStar1-5`
- `lib/core/dev/design_gallery/*_sections.dart` — sample texts
- `lib/core/widgets/hika_switch.dart` — doc comment example only
- `test/core/l10n/app_ar_text_test.dart` — new guard (2 tests)
- `test/core/widgets/*_test.dart` — strings that must match the ARB / samples

## Principles & patterns
- **Executable rules** — a written rule + a test that enforces it; overkill for a one-off taste choice.
- **Scan → map → rescan** — safe bulk text edits: you see every change before it's made.

## Tests
- `should have no tashkeel when reading every value` — any harakat in any ARB value fails.
- `should have no punctuation when reading every value` — Arabic and Latin punctuation fail; `ج.م`, numbers, times, placeholders pass.
- Not tested: gallery samples (dev-only page); screen-reader pause lost when the comma in `buttonLoading` / ratings went (TalkBack check on device).

## Quiz
1. Why did the first scan miss `buttonWithPrice`, and what caught it?
2. Why strip `ج.م` and numbers before matching instead of adding them to an allow-list per key?
3. What does TalkBack lose when «تأكيد الطلب، جار التحميل» loses its comma?
4. Why exact replacements instead of one regex that deletes all harakat in `lib/`?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Same as the task commit. -->

````diff
diff --git a/lib/core/dev/design_gallery/control_sections.dart b/lib/core/dev/design_gallery/control_sections.dart
index 89ed0b1..ea13284 100644
--- a/lib/core/dev/design_gallery/control_sections.dart
+++ b/lib/core/dev/design_gallery/control_sections.dart
@@ -115,7 +115,7 @@ class ButtonsSection extends StatelessWidget {
               ),
               HikaIconButton.tint(
                 icon: HikaIcons.plus,
-                semanticLabel: 'إضافة إلى السلة، الصنف نفد',
+                semanticLabel: 'إضافة إلى السلة الصنف نفد',
                 onPressed: null,
               ),
             ],
diff --git a/lib/core/dev/design_gallery/feedback_sections.dart b/lib/core/dev/design_gallery/feedback_sections.dart
index 21b432c..1014dfe 100644
--- a/lib/core/dev/design_gallery/feedback_sections.dart
+++ b/lib/core/dev/design_gallery/feedback_sections.dart
@@ -24,7 +24,7 @@ class BadgesSection extends StatelessWidget {
         crossAxisAlignment: WrapCrossAlignment.center,
         children: [
           HikaBadge(label: 'توفير 20$_nbspج.م', tone: HikaBadgeTone.positive),
-          const HikaBadge(label: 'الأكثر طلباً', tone: HikaBadgeTone.brand),
+          const HikaBadge(label: 'الأكثر طلبا', tone: HikaBadgeTone.brand),
           const HikaBadge(label: 'جديد', tone: HikaBadgeTone.neutral),
           const HikaBadge(label: 'نفد اليوم', tone: HikaBadgeTone.inverse),
           const HikaCountBadge(count: 1),
@@ -55,12 +55,12 @@ class AlertsSection extends StatelessWidget {
           const InlineAlert(
             tone: InlineAlertTone.success,
             title: 'تم قبول الإيصال',
-            message: 'جارٍ تحضير طلبك',
+            message: 'جار تحضير طلبك',
           ),
           const InlineAlert(
             tone: InlineAlertTone.info,
             title: 'الدفع قيد المراجعة',
-            message: 'نراجع الدفع خلال 10 دقائق عادةً',
+            message: 'نراجع الدفع خلال 10 دقائق عادة',
           ),
           InlineAlert(
             tone: InlineAlertTone.warning,
@@ -70,19 +70,19 @@ class AlertsSection extends StatelessWidget {
           ),
           const InlineAlert(
             tone: InlineAlertTone.error,
-            title: 'تعذّر تحديث الأسعار',
+            title: 'تعذر تحديث الأسعار',
             message: 'يمكن المحاولة مرة أخرى بعد لحظات',
             actionLabel: 'إعادة المحاولة',
             onAction: _noop,
           ),
           InlineAlert(
             tone: InlineAlertTone.neutral,
-            title: 'الحد الأدنى للتوصيل إلى [منطقة ج] 100$_nbspج.م',
+            title: 'الحد الأدنى للتوصيل إلى منطقة ج 100$_nbspج.م',
           ),
           const InlineAlert(
             tone: InlineAlertTone.info,
             icon: HikaIcons.moon,
-            title: 'مغلق الآن · نفتح 11:00 ص',
+            title: 'مغلق الآن نفتح 11:00 ص',
             message: 'يمكن الطلب لوقت لاحق',
           ),
         ],
@@ -126,7 +126,7 @@ class SnackbarSection extends StatelessWidget {
             label: 'Error',
             onPressed: () => showHikaSnackbar(
               context,
-              'تعذّرت إضافة الصنف بسبب ضعف الاتصال',
+              'تعذرت إضافة الصنف بسبب ضعف الاتصال',
               tone: HikaSnackbarTone.error,
               actionLabel: 'إعادة المحاولة',
               onAction: _noop,
@@ -134,7 +134,7 @@ class SnackbarSection extends StatelessWidget {
           ),
           HikaButton.secondary(
             label: 'Plain',
-            onPressed: () => showHikaSnackbar(context, 'شكراً على تقييمك'),
+            onPressed: () => showHikaSnackbar(context, 'شكرا على تقييمك'),
           ),
           HikaButton.secondary(
             label: 'Undo',
diff --git a/lib/core/dev/design_gallery/input_sections.dart b/lib/core/dev/design_gallery/input_sections.dart
index 7332969..e638d75 100644
--- a/lib/core/dev/design_gallery/input_sections.dart
+++ b/lib/core/dev/design_gallery/input_sections.dart
@@ -74,7 +74,7 @@ class _InputsSectionState extends State<InputsSection> {
             controller: _error,
             ltr: true,
             keyboardType: TextInputType.phone,
-            errorText: 'الرقم ناقص. رقم الهاتف 11 رقماً ويبدأ بـ 01',
+            errorText: 'الرقم ناقص رقم الهاتف 11 رقما ويبدأ بـ 01',
           ),
           gap,
           HikaTextField(
@@ -104,7 +104,7 @@ class _InputsSectionState extends State<InputsSection> {
             label: 'وصف المكان وأقرب علامة مميزة',
             controller: _description,
             maxLength: 150,
-            placeholder: 'البيت المجاور لمسجد النور، البوابة الخضراء',
+            placeholder: 'البيت المجاور لمسجد النور البوابة الخضراء',
           ),
           gap,
           HikaMultilineField(
@@ -132,7 +132,7 @@ class _InputsSectionState extends State<InputsSection> {
           HikaSearchField(
             semanticLabel: 'البحث في القائمة',
             controller: _searchEmpty,
-            placeholder: 'بيتزا ميكس لحوم، فطير حلو، كريب...',
+            placeholder: 'بيتزا ميكس لحوم فطير حلو كريب',
           ),
           gap,
           HikaSearchField(
diff --git a/lib/core/dev/design_gallery/selection_sections.dart b/lib/core/dev/design_gallery/selection_sections.dart
index ab1c69d..092e7d6 100644
--- a/lib/core/dev/design_gallery/selection_sections.dart
+++ b/lib/core/dev/design_gallery/selection_sections.dart
@@ -145,14 +145,14 @@ class ChecksSection extends StatelessWidget {
           ),
           HikaRadioCard(
             title: 'Vodafone Cash',
-            subtitle: 'تحويل، ثم رفع صورة الإيصال',
+            subtitle: 'تحويل ثم رفع صورة الإيصال',
             icon: HikaIcons.mobileWallet,
             selected: false,
             onTap: _noopTap,
           ),
           HikaRadioCard(
             title: 'InstaPay',
-            subtitle: 'تحويل، ثم رفع صورة الإيصال',
+            subtitle: 'تحويل ثم رفع صورة الإيصال',
             icon: HikaIcons.transfer,
             selected: false,
             onTap: _noopTap,
@@ -250,7 +250,7 @@ class _SegmentedSectionState extends State<SegmentedSection> {
           HikaSwitchRow(
             title: 'استخدام الرصيد',
             subtitle: _useBalance
-                ? 'سيُخصم 17 ج.م من الإجمالي'
+                ? 'سيخصم 17 ج.م من الإجمالي'
                 : 'رصيدك 17 ج.م',
             value: _useBalance,
             positive: true,
@@ -263,7 +263,7 @@ class _SegmentedSectionState extends State<SegmentedSection> {
           ),
           const HikaSwitchRow(
             title: 'استخدام الرصيد',
-            subtitle: 'يُستخدم الرصيد بدءاً من 15 ج.م، ورصيدك 12 ج.م',
+            subtitle: 'يستخدم الرصيد بدءا من 15 ج.م ورصيدك 12 ج.م',
             value: false,
             onChanged: null,
           ),
diff --git a/lib/core/dev/design_gallery/token_sections.dart b/lib/core/dev/design_gallery/token_sections.dart
index a771dc0..f628761 100644
--- a/lib/core/dev/design_gallery/token_sections.dart
+++ b/lib/core/dev/design_gallery/token_sections.dart
@@ -144,17 +144,17 @@ class TypeSection extends StatelessWidget {
   static List<(String, TextStyle, String)> _samples(HikaTextStyles s) => [
     ('display', s.display, 'كومبو السهرة'),
     ('h1', s.h1, 'تم تأكيد طلبك'),
-    ('h2', s.h2, 'الأكثر طلباً'),
+    ('h2', s.h2, 'الأكثر طلبا'),
     ('h3', s.h3, 'بيتزا ميكس لحوم'),
-    ('title', s.title, 'مساء الخير، أحمد'),
-    ('body', s.body, 'عجينة رفيعة، صلصة طماطم، موتزاريلا'),
-    ('bodyStrong', s.bodyStrong, 'جارٍ تحضير طلبك'),
+    ('title', s.title, 'مساء الخير أحمد'),
+    ('body', s.body, 'عجينة رفيعة صلصة طماطم موتزاريلا'),
+    ('bodyStrong', s.bodyStrong, 'جار تحضير طلبك'),
     ('bodySemibold', s.bodySemibold, 'أضف للسلة'),
     ('bodySmall', s.bodySmall, 'ستظهر الأصناف هنا عند إضافتها'),
     ('label', s.label, 'وصف المكان وأقرب علامة مميزة'),
     ('labelStrong', s.labelStrong, 'إعادة المحاولة'),
-    ('caption', s.caption, 'تبقّى 5,000$_nbspج.م للوصول إلى المستوى الفضي'),
-    ('micro', s.micro, 'الأكثر طلباً'),
+    ('caption', s.caption, 'تبقى 5,000$_nbspج.م للوصول إلى المستوى الفضي'),
+    ('micro', s.micro, 'الأكثر طلبا'),
     ('price', s.price, '220$_nbspج.م'),
     ('priceLarge', s.priceLarge, '265$_nbspج.م'),
   ];
diff --git a/lib/core/l10n/app_ar.arb b/lib/core/l10n/app_ar.arb
index 2dae99f..47d4acf 100644
--- a/lib/core/l10n/app_ar.arb
+++ b/lib/core/l10n/app_ar.arb
@@ -38,7 +38,7 @@
       }
     }
   },
-  "buttonLoading": "{label}، جارٍ التحميل",
+  "buttonLoading": "{label} جار التحميل",
   "@buttonLoading": {
     "description": "Screen-reader label of a button while its action runs. label is the button's own text.",
     "placeholders": {
@@ -48,7 +48,7 @@
       }
     }
   },
-  "buttonWithPrice": "{label} · {price}",
+  "buttonWithPrice": "{label} {price}",
   "@buttonWithPrice": {
     "description": "Button text followed by a price, e.g. on the item details add button. price is already formatted with money().",
     "placeholders": {
@@ -110,23 +110,23 @@
       }
     }
   },
-  "ratingStar1": "1 من 5، سيئ جداً",
+  "ratingStar1": "1 من 5 سيئ جدا",
   "@ratingStar1": {
     "description": "Screen-reader label of star 1 in the order rating."
   },
-  "ratingStar2": "2 من 5، سيئ",
+  "ratingStar2": "2 من 5 سيئ",
   "@ratingStar2": {
     "description": "Screen-reader label of star 2 in the order rating."
   },
-  "ratingStar3": "3 من 5، مقبول",
+  "ratingStar3": "3 من 5 مقبول",
   "@ratingStar3": {
     "description": "Screen-reader label of star 3 in the order rating."
   },
-  "ratingStar4": "4 من 5، جيد",
+  "ratingStar4": "4 من 5 جيد",
   "@ratingStar4": {
     "description": "Screen-reader label of star 4 in the order rating."
   },
-  "ratingStar5": "5 من 5، ممتاز",
+  "ratingStar5": "5 من 5 ممتاز",
   "@ratingStar5": {
     "description": "Screen-reader label of star 5 in the order rating."
   },
diff --git a/lib/core/widgets/hika_switch.dart b/lib/core/widgets/hika_switch.dart
index 7e73e8b..da56703 100644
--- a/lib/core/widgets/hika_switch.dart
+++ b/lib/core/widgets/hika_switch.dart
@@ -65,7 +65,7 @@ class HikaSwitch extends StatelessWidget {
 ///
 /// The whole row toggles. Title, subtitle and the switch are read as one
 /// toggle node. With [positive] on, the subtitle turns `positiveDeep`
-/// («سيُخصم 17 ج.م من الإجمالي»). A null [onChanged] disables the row.
+/// («سيخصم 17 ج.م من الإجمالي»). A null [onChanged] disables the row.
 class HikaSwitchRow extends StatelessWidget {
   const HikaSwitchRow({
     required this.title,
diff --git a/test/core/l10n/app_ar_text_test.dart b/test/core/l10n/app_ar_text_test.dart
new file mode 100644
index 0000000..03174d8
--- /dev/null
+++ b/test/core/l10n/app_ar_text_test.dart
@@ -0,0 +1,43 @@
+import 'dart:convert';
+import 'dart:io';
+
+import 'package:flutter_test/flutter_test.dart';
+
+// App-text rule (CLAUDE.md): no tashkeel and no punctuation in Arabic UI text.
+// Allowed: the currency `ج.م`, number / time formatting and `{placeholders}`.
+void main() {
+  final arb = jsonDecode(
+    File('lib/core/l10n/app_ar.arb').readAsStringSync(),
+  ) as Map<String, dynamic>;
+
+  // Message values only (`@key` entries are English metadata).
+  final values = {
+    for (final MapEntry(:key, :value) in arb.entries)
+      if (!key.startsWith('@')) key: value as String,
+  };
+
+  String checked(String value) => value
+      .replaceAll('ج.م', '')
+      .replaceAll(RegExp(r'\{[^}]*\}'), '')
+      .replaceAll(RegExp(r'\d[\d,.:]*\d'), '');
+
+  group('app_ar.arb', () {
+    test('should have no tashkeel when reading every value', () {
+      final tashkeel = RegExp('[ً-ْٰ]');
+
+      expect(
+        values.entries.where((e) => tashkeel.hasMatch(checked(e.value))),
+        isEmpty,
+      );
+    });
+
+    test('should have no punctuation when reading every value', () {
+      final punctuation = RegExp(r'[،؛؟!.:«»()\[\]·…;,?\-]');
+
+      expect(
+        values.entries.where((e) => punctuation.hasMatch(checked(e.value))),
+        isEmpty,
+      );
+    });
+  });
+}
diff --git a/test/core/widgets/hika_button_test.dart b/test/core/widgets/hika_button_test.dart
index af95b1a..24240e0 100644
--- a/test/core/widgets/hika_button_test.dart
+++ b/test/core/widgets/hika_button_test.dart
@@ -594,7 +594,7 @@ void main() {
       );
 
       // Assert
-      expect(find.bySemanticsLabel('$label، جارٍ التحميل'), findsOneWidget);
+      expect(find.bySemanticsLabel('$label جار التحميل'), findsOneWidget);
       semantics.dispose();
     });
 
@@ -628,7 +628,7 @@ void main() {
       await pump(tester, priced('220'));
 
       // Assert
-      expect(find.text('$addLabel · 220'), findsOneWidget);
+      expect(find.text('$addLabel 220'), findsOneWidget);
     });
 
     testWidgets('should fade between prices when price changes', (
@@ -642,8 +642,8 @@ void main() {
       await tester.pump(const Duration(milliseconds: 100));
 
       // Assert: both texts are on screen mid-fade.
-      expect(find.text('$addLabel · 220'), findsOneWidget);
-      expect(find.text('$addLabel · 530'), findsOneWidget);
+      expect(find.text('$addLabel 220'), findsOneWidget);
+      expect(find.text('$addLabel 530'), findsOneWidget);
     });
 
     testWidgets('should switch price at once when animations are disabled', (
@@ -657,7 +657,7 @@ void main() {
       await tester.pump();
 
       // Assert
-      expect(find.text('$addLabel · 220'), findsNothing);
+      expect(find.text('$addLabel 220'), findsNothing);
     });
   });
 }
diff --git a/test/core/widgets/hika_icon_button_test.dart b/test/core/widgets/hika_icon_button_test.dart
index ae10f4e..7b08ad8 100644
--- a/test/core/widgets/hika_icon_button_test.dart
+++ b/test/core/widgets/hika_icon_button_test.dart
@@ -285,7 +285,7 @@ void main() {
       );
 
       // Assert
-      expect(find.bySemanticsLabel('$label، جارٍ التحميل'), findsOneWidget);
+      expect(find.bySemanticsLabel('$label جار التحميل'), findsOneWidget);
       semantics.dispose();
     });
 
diff --git a/test/core/widgets/hika_search_field_test.dart b/test/core/widgets/hika_search_field_test.dart
index 1f56dfc..6d50d16 100644
--- a/test/core/widgets/hika_search_field_test.dart
+++ b/test/core/widgets/hika_search_field_test.dart
@@ -9,7 +9,7 @@ import 'package:hika_app/core/widgets/hika_search_field.dart';
 
 void main() {
   const semanticLabel = 'البحث في القائمة';
-  const placeholder = 'بيتزا ميكس لحوم، فطير حلو، كريب...';
+  const placeholder = 'بيتزا ميكس لحوم فطير حلو كريب';
   const reason = 'البحث غير متاح دون إنترنت';
 
   late TextEditingController controller;
diff --git a/test/core/widgets/hika_switch_test.dart b/test/core/widgets/hika_switch_test.dart
index 58df60e..e5ef232 100644
--- a/test/core/widgets/hika_switch_test.dart
+++ b/test/core/widgets/hika_switch_test.dart
@@ -7,7 +7,7 @@ import 'package:hika_app/core/widgets/hika_switch.dart';
 void main() {
   const colors = HikaColors.light;
   const title = 'استخدام الرصيد';
-  const subtitle = 'سيُخصم 17 ج.م من الإجمالي';
+  const subtitle = 'سيخصم 17 ج.م من الإجمالي';
 
   const on = {WidgetState.selected};
   const off = <WidgetState>{};
diff --git a/test/core/widgets/inline_alert_test.dart b/test/core/widgets/inline_alert_test.dart
index 3821932..9e3a6f7 100644
--- a/test/core/widgets/inline_alert_test.dart
+++ b/test/core/widgets/inline_alert_test.dart
@@ -8,7 +8,7 @@ import 'package:hika_app/core/widgets/inline_alert.dart';
 
 void main() {
   const colors = HikaColors.light;
-  const title = 'تعذّر تحديث الأسعار';
+  const title = 'تعذر تحديث الأسعار';
   const message = 'يمكن المحاولة مرة أخرى بعد لحظات';
 
   Future<void> pump(WidgetTester tester, InlineAlert alert) =>
diff --git a/test/core/widgets/star_rating_test.dart b/test/core/widgets/star_rating_test.dart
index 35431f1..4be0fa9 100644
--- a/test/core/widgets/star_rating_test.dart
+++ b/test/core/widgets/star_rating_test.dart
@@ -95,11 +95,11 @@ void main() {
 
       // Assert: only the chosen star reads as checked.
       const labels = [
-        '1 من 5، سيئ جداً',
-        '2 من 5، سيئ',
-        '3 من 5، مقبول',
-        '4 من 5، جيد',
-        '5 من 5، ممتاز',
+        '1 من 5 سيئ جدا',
+        '2 من 5 سيئ',
+        '3 من 5 مقبول',
+        '4 من 5 جيد',
+        '5 من 5 ممتاز',
       ];
       for (var n = 1; n <= StarRating.maxStars; n++) {
         expect(
````
