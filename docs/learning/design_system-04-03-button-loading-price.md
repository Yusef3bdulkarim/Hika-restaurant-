# design_system-04-03 — HikaButton: loading + price

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- While an action runs (submit order, sign up), the button shows a spinner, ignores taps (no double submit) and keeps its width (no layout jump).
- On item details, the add button shows a live price («إضافة إلى السلة · 220 ج.م») that changes smoothly with each choice.

## Assumptions
- Loading keeps the **enabled colors**, as in the design. The look doesn't say "disabled", only "working".
- `price` is only on `.primary` (the design shows it only there). It is a pre-formatted `String` (`l10n.money(...)`), so the button knows nothing about money.
- The spinner keeps spinning under reduced motion. It's a progress cue, not decoration, the same as the platform's own spinners.
- The disabled reason is hidden while loading (the button isn't "blocked", it's busy).

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Hide the label with `Opacity(0)` inside a `Stack`, spinner on top | replace the label with the spinner + measure the width (`GlobalKey`) / a fixed width | The hidden label still takes its space → same width, no measuring | The hidden text is still laid out (cheap) |
| Taps blocked by passing `onTap: null` to `HikaPressable` | an `if (isLoading) return` inside the callback | One rule: null = no taps. The 04-01 `didUpdateWidget` fix clears a stuck pressed look | Semantics says "disabled" too (the label says loading) |
| Loading label from ARB `buttonLoading` → `semanticLabel` | `Semantics(value: ...)` | Same text as the design's `aria-label`. The 04-01 `semanticLabel` replaces the hidden label | none |
| `AnimatedSwitcher` + `ValueKey(text)` | `AnimatedDefaultTextStyle`, a custom tween | A new key = a new child → a cross-fade for free | The whole label fades, not only the digits |
| `Duration.zero` under reduced motion | skip the switcher | Same tree in both modes, simpler | none |
| Spinner size on `HikaButtonSize` (`spinner: 22 / 20`) | a `switch` in the body | The size data stays in one place | none |
| `buttonWithPrice` ARB key «{label} · {price}» | string concatenation | Word order and separator are translatable text (project rule) | One more key |

## Thinking steps
1. Turn the design's states into rules: loading = spinner, same width, no taps, announced.
2. Find the trick for "same width": keep the label in the tree, invisible.
3. Reuse 04-01: `onTap: null` + `semanticLabel` already give "no taps" and "custom announcement".
4. Price: the text changes → a keyed `AnimatedSwitcher`, with the reduced-motion rule from the plan.
5. Wire l10n into the tests and the gallery test (the button now reads `AppLocalizations`).

## Files
- `lib/core/widgets/hika_button.dart` — `isLoading`, `price`, spinner, fade.
- `lib/core/l10n/app_ar.arb` + `generated/*` — `buttonLoading`, `buttonWithPrice`.
- `lib/core/dev/design_gallery/control_sections.dart` — loading + price samples.
- `test/core/widgets/hika_button_test.dart` — 11 new tests, plus l10n and reduced-motion options in `pump`.
- `test/core/dev/design_gallery/design_gallery_page_test.dart` — l10n delegates (the buttons need them now).

## Principles & patterns
- **Reserve layout space** (invisible placeholder) — avoids layout shift. Overkill when the width is fixed anyway (full-width buttons). Here it matters for text / danger.
- **Keyed widget identity** — a changed `Key` makes Flutter treat the child as new, which drives `AnimatedSwitcher`.
- **Single source of truth for "can tap"** — `onTap == null` in `HikaPressable`.

## Tests
- Spinner shown / label hidden / spinner 22 on large — the visual contract.
- Same width when loading (text variant, where width depends on the label) — the main bug this prevents.
- Enabled colors kept, no tap, the screen reader hears «…، جارٍ التحميل», reason hidden.
- Price joined, cross-fade mid-way (both texts at 100 ms), instant switch under reduced motion.
- Checked by 8 mutations: each one failed a test.
- Not tested: the spinner track opacity (0.3 / 0.2), which is a pure visual constant.

## Quiz
1. Why does `Opacity(0)` keep the width, while `if (!isLoading) label` doesn't?
2. What would happen to the pressed look without the 04-01 `didUpdateWidget` fix, when loading starts on tap?
3. Why does `AnimatedSwitcher` need `ValueKey(text)` to animate a text change?
4. Why is `price` a `String` and not a `num`?
5. Why must the gallery test now add `localizationsDelegates`?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Same as the task commit. -->

````diff
diff --git a/lib/core/dev/design_gallery/control_sections.dart b/lib/core/dev/design_gallery/control_sections.dart
index d08968a..cd60e3f 100644
--- a/lib/core/dev/design_gallery/control_sections.dart
+++ b/lib/core/dev/design_gallery/control_sections.dart
@@ -33,8 +33,28 @@ class ButtonsSection extends StatelessWidget {
             disabledReason: 'لم يتم اختيار المنطقة',
           ),
           gap,
+          HikaButton.primary(
+            label: 'تأكيد الطلب',
+            size: HikaButtonSize.large,
+            onPressed: _noop,
+            isLoading: true,
+          ),
+          gap,
+          HikaButton.primary(
+            label: 'إضافة إلى السلة',
+            size: HikaButtonSize.large,
+            onPressed: _noop,
+            price: '220 ج.م',
+          ),
+          gap,
           HikaButton.primary(label: 'إنشاء حساب', onPressed: _noop),
           gap,
+          HikaButton.secondary(
+            label: 'إعادة المحاولة',
+            onPressed: _noop,
+            isLoading: true,
+          ),
+          gap,
           HikaButton.secondary(
             label: 'إضافة عنوان آخر',
             size: HikaButtonSize.large,
@@ -49,6 +69,11 @@ class ButtonsSection extends StatelessWidget {
           gap,
           HikaButton.text(label: 'تغيير العنوان', onPressed: _noop),
           HikaButton.text(label: 'تغيير العنوان', onPressed: null),
+          HikaButton.text(
+            label: 'تغيير العنوان',
+            onPressed: _noop,
+            isLoading: true,
+          ),
           gap,
           HikaButton.danger(
             label: 'إلغاء الطلب',
diff --git a/lib/core/l10n/app_ar.arb b/lib/core/l10n/app_ar.arb
index 1224fb0..5ab0799 100644
--- a/lib/core/l10n/app_ar.arb
+++ b/lib/core/l10n/app_ar.arb
@@ -37,5 +37,29 @@
         "example": "9:30"
       }
     }
+  },
+  "buttonLoading": "{label}، جارٍ التحميل",
+  "@buttonLoading": {
+    "description": "Screen-reader label of a button while its action runs. label is the button's own text.",
+    "placeholders": {
+      "label": {
+        "type": "String",
+        "example": "تأكيد الطلب"
+      }
+    }
+  },
+  "buttonWithPrice": "{label} · {price}",
+  "@buttonWithPrice": {
+    "description": "Button text followed by a price, e.g. on the item details add button. price is already formatted with money().",
+    "placeholders": {
+      "label": {
+        "type": "String",
+        "example": "إضافة إلى السلة"
+      },
+      "price": {
+        "type": "String",
+        "example": "220 ج.م"
+      }
+    }
   }
 }
diff --git a/lib/core/widgets/hika_button.dart b/lib/core/widgets/hika_button.dart
index d3c2b29..9a18ce5 100644
--- a/lib/core/widgets/hika_button.dart
+++ b/lib/core/widgets/hika_button.dart
@@ -1,6 +1,8 @@
 import 'package:flutter/material.dart';
 
+import '../l10n/generated/app_localizations.dart';
 import '../theme/hika_colors.dart';
+import '../theme/hika_motion.dart';
 import '../theme/hika_spacing.dart';
 import '../theme/theme_context.dart';
 import 'hika_icon.dart';
@@ -10,12 +12,13 @@ enum HikaButtonVariant { primary, secondary, text, danger }
 
 /// Height: [large] 52 for fixed bottom buttons, [medium] 48 everywhere else.
 enum HikaButtonSize {
-  large(52),
-  medium(48);
+  large(52, spinner: 22),
+  medium(48, spinner: 20);
 
-  const HikaButtonSize(this.height);
+  const HikaButtonSize(this.height, {required this.spinner});
 
   final double height;
+  final double spinner;
 }
 
 /// The app's text button (design `M1-Buttons`).
@@ -25,11 +28,17 @@ enum HikaButtonSize {
 ///
 /// A null `onPressed` disables it. A [disabledReason] is then shown under it
 /// and read by screen readers as the button's hint.
+///
+/// [isLoading] swaps the label for a spinner at the same width and ignores taps.
+/// [HikaButton.primary] can show a [price] (already formatted with `l10n.money`)
+/// after the label. A price change fades over [HikaMotion.base].
 class HikaButton extends StatelessWidget {
   const HikaButton.primary({
     required this.label,
     required this.onPressed,
     this.size = HikaButtonSize.medium,
+    this.isLoading = false,
+    this.price,
     this.disabledReason,
     super.key,
   }) : variant = HikaButtonVariant.primary,
@@ -39,34 +48,42 @@ class HikaButton extends StatelessWidget {
     required this.label,
     required this.onPressed,
     this.size = HikaButtonSize.medium,
+    this.isLoading = false,
     this.disabledReason,
     super.key,
   }) : variant = HikaButtonVariant.secondary,
-       icon = null;
+       icon = null,
+       price = null;
 
   const HikaButton.text({
     required this.label,
     required this.onPressed,
+    this.isLoading = false,
     this.disabledReason,
     super.key,
   }) : variant = HikaButtonVariant.text,
        size = HikaButtonSize.medium,
-       icon = null;
+       icon = null,
+       price = null;
 
   const HikaButton.danger({
     required this.label,
     required this.onPressed,
     this.icon,
+    this.isLoading = false,
     this.disabledReason,
     super.key,
   }) : variant = HikaButtonVariant.danger,
-       size = HikaButtonSize.medium;
+       size = HikaButtonSize.medium,
+       price = null;
 
   final String label;
   final VoidCallback? onPressed;
   final HikaButtonVariant variant;
   final HikaButtonSize size;
   final HikaIcons? icon;
+  final bool isLoading;
+  final String? price;
   final String? disabledReason;
 
   // Design values with no spacing token: label ↔ reason, icon ↔ label.
@@ -80,15 +97,24 @@ class HikaButton extends StatelessWidget {
   @override
   Widget build(BuildContext context) {
     final enabled = onPressed != null;
-    final reason = enabled ? null : disabledReason;
+    final reason = enabled || isLoading ? null : disabledReason;
+    final price = this.price;
+    final text = price == null
+        ? label
+        : AppLocalizations.of(context).buttonWithPrice(label, price);
 
     final button = HikaPressable(
-      onTap: onPressed,
+      onTap: isLoading ? null : onPressed,
+      semanticLabel: isLoading
+          ? AppLocalizations.of(context).buttonLoading(label)
+          : null,
       semanticHint: reason,
       builder: (context, pressed) => _ButtonBody(
-        label: label,
+        text: text,
         icon: icon,
-        height: size.height,
+        size: size,
+        isLoading: isLoading,
+        spinnerTrackOpacity: variant == HikaButtonVariant.primary ? 0.3 : 0.2,
         style: _ButtonStyle.of(context.colors, variant, enabled, pressed),
       ),
     );
@@ -130,23 +156,55 @@ class HikaButton extends StatelessWidget {
 
 class _ButtonBody extends StatelessWidget {
   const _ButtonBody({
-    required this.label,
+    required this.text,
     required this.icon,
-    required this.height,
+    required this.size,
+    required this.isLoading,
+    required this.spinnerTrackOpacity,
     required this.style,
   });
 
-  final String label;
+  final String text;
   final HikaIcons? icon;
-  final double height;
+  final HikaButtonSize size;
+  final bool isLoading;
+  final double spinnerTrackOpacity;
   final _ButtonStyle style;
 
   @override
   Widget build(BuildContext context) {
     final icon = this.icon;
+    final content = Row(
+      mainAxisSize: MainAxisSize.min,
+      mainAxisAlignment: MainAxisAlignment.center,
+      children: [
+        if (icon != null) ...[
+          HikaIcon(icon, size: HikaButton._iconSize, color: style.foreground),
+          const SizedBox(width: HikaButton._gap),
+        ],
+        Flexible(
+          child: AnimatedSwitcher(
+            duration: MediaQuery.disableAnimationsOf(context)
+                ? Duration.zero
+                : HikaMotion.base,
+            child: Text(
+              text,
+              // A new key per text, so a price change fades instead of snapping.
+              key: ValueKey(text),
+              textAlign: TextAlign.center,
+              style: context.textStyles.bodyStrong.copyWith(
+                fontWeight: FontWeight.w600,
+                color: style.foreground,
+              ),
+            ),
+          ),
+        ),
+      ],
+    );
+
     return Container(
       // minHeight, not height: a long label at a large font scale wraps instead of overflowing.
-      constraints: BoxConstraints(minHeight: height),
+      constraints: BoxConstraints(minHeight: size.height),
       padding: const EdgeInsets.symmetric(horizontal: HikaSpacing.lg),
       decoration: ShapeDecoration(
         color: style.background,
@@ -156,24 +214,23 @@ class _ButtonBody extends StatelessWidget {
               : BorderSide(color: style.border!),
         ),
       ),
-      child: Row(
-        mainAxisSize: MainAxisSize.min,
-        mainAxisAlignment: MainAxisAlignment.center,
+      // The hidden label keeps its space, so the width doesn't jump while loading.
+      child: Stack(
+        alignment: Alignment.center,
         children: [
-          if (icon != null) ...[
-            HikaIcon(icon, size: HikaButton._iconSize, color: style.foreground),
-            const SizedBox(width: HikaButton._gap),
-          ],
-          Flexible(
-            child: Text(
-              label,
-              textAlign: TextAlign.center,
-              style: context.textStyles.bodyStrong.copyWith(
-                fontWeight: FontWeight.w600,
+          Opacity(opacity: isLoading ? 0 : 1, child: content),
+          if (isLoading)
+            SizedBox.square(
+              dimension: size.spinner,
+              child: CircularProgressIndicator(
+                strokeWidth: 2.5,
+                strokeCap: StrokeCap.round,
                 color: style.foreground,
+                backgroundColor: style.foreground.withValues(
+                  alpha: spinnerTrackOpacity,
+                ),
               ),
             ),
-          ),
         ],
       ),
     );
diff --git a/test/core/dev/design_gallery/design_gallery_page_test.dart b/test/core/dev/design_gallery/design_gallery_page_test.dart
index a579eb4..9beef98 100644
--- a/test/core/dev/design_gallery/design_gallery_page_test.dart
+++ b/test/core/dev/design_gallery/design_gallery_page_test.dart
@@ -1,6 +1,7 @@
 import 'package:flutter/material.dart';
 import 'package:flutter_test/flutter_test.dart';
 import 'package:hika_app/core/dev/design_gallery/design_gallery_page.dart';
+import 'package:hika_app/core/l10n/generated/app_localizations.dart';
 import 'package:hika_app/core/theme/hika_theme.dart';
 
 void main() {
@@ -32,6 +33,9 @@ void main() {
           await tester.pumpWidget(
             MaterialApp(
               theme: HikaTheme.light(),
+              locale: const Locale('ar'),
+              localizationsDelegates: AppLocalizations.localizationsDelegates,
+              supportedLocales: AppLocalizations.supportedLocales,
               home: MediaQuery(
                 data: MediaQueryData(
                   size: size,
diff --git a/test/core/widgets/hika_button_test.dart b/test/core/widgets/hika_button_test.dart
index a6cc796..4523e96 100644
--- a/test/core/widgets/hika_button_test.dart
+++ b/test/core/widgets/hika_button_test.dart
@@ -1,5 +1,6 @@
 import 'package:flutter/material.dart';
 import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/l10n/generated/app_localizations.dart';
 import 'package:hika_app/core/theme/hika_colors.dart';
 import 'package:hika_app/core/theme/hika_theme.dart';
 import 'package:hika_app/core/widgets/hika_button.dart';
@@ -13,25 +14,34 @@ void main() {
 
   void noop() {}
 
-  Future<void> pump(WidgetTester tester, HikaButton button) =>
-      tester.pumpWidget(
-        MaterialApp(
-          theme: HikaTheme.light(),
-          home: Directionality(
-            textDirection: TextDirection.rtl,
-            child: Center(
-              child: SizedBox(
-                width: width,
-                child: Column(
-                  mainAxisSize: MainAxisSize.min,
-                  crossAxisAlignment: CrossAxisAlignment.start,
-                  children: [button],
-                ),
+  Future<void> pump(
+    WidgetTester tester,
+    HikaButton button, {
+    bool disableAnimations = false,
+  }) => tester.pumpWidget(
+    MaterialApp(
+      theme: HikaTheme.light(),
+      locale: const Locale('ar'),
+      localizationsDelegates: AppLocalizations.localizationsDelegates,
+      supportedLocales: AppLocalizations.supportedLocales,
+      home: Builder(
+        builder: (context) => MediaQuery(
+          data: MediaQuery.of(context)
+              .copyWith(disableAnimations: disableAnimations),
+          child: Center(
+            child: SizedBox(
+              width: width,
+              child: Column(
+                mainAxisSize: MainAxisSize.min,
+                crossAxisAlignment: CrossAxisAlignment.start,
+                children: [button],
               ),
             ),
           ),
         ),
-      );
+      ),
+    ),
+  );
 
   Finder body() => find.descendant(
     of: find.byType(HikaButton),
@@ -296,4 +306,177 @@ void main() {
       expect(taps, 1);
     });
   });
+
+  group('HikaButton loading', () {
+    double labelOpacity(WidgetTester tester) => tester
+        .widget<Opacity>(
+          find.ancestor(of: find.text(label), matching: find.byType(Opacity)),
+        )
+        .opacity;
+
+    testWidgets('should show spinner when loading', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaButton.primary(label: label, onPressed: noop, isLoading: true),
+      );
+
+      // Assert
+      expect(find.byType(CircularProgressIndicator), findsOneWidget);
+    });
+
+    testWidgets('should hide label when loading', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaButton.primary(label: label, onPressed: noop, isLoading: true),
+      );
+
+      // Assert
+      expect(labelOpacity(tester), 0);
+    });
+
+    testWidgets('should size spinner 22 when size is large', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaButton.primary(
+          label: label,
+          size: HikaButtonSize.large,
+          onPressed: noop,
+          isLoading: true,
+        ),
+      );
+
+      // Assert
+      expect(
+        tester.getSize(find.byType(CircularProgressIndicator)),
+        const Size.square(22),
+      );
+    });
+
+    testWidgets('should keep the same width when loading', (tester) async {
+      // Arrange: text hugs its label, so its width depends on the label.
+      await pump(tester, HikaButton.text(label: label, onPressed: noop));
+      final idleWidth = tester.getSize(body()).width;
+
+      // Act
+      await pump(
+        tester,
+        HikaButton.text(label: label, onPressed: noop, isLoading: true),
+      );
+
+      // Assert
+      expect(tester.getSize(body()).width, idleWidth);
+    });
+
+    testWidgets('should keep enabled colors when loading', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        HikaButton.primary(label: label, onPressed: noop, isLoading: true),
+      );
+
+      // Assert
+      expect(decoration(tester).color, colors.primary);
+    });
+
+    testWidgets('should not call onPressed when loading', (tester) async {
+      // Arrange
+      var taps = 0;
+      await pump(
+        tester,
+        HikaButton.primary(
+          label: label,
+          onPressed: () => taps++,
+          isLoading: true,
+        ),
+      );
+
+      // Act
+      await tester.tap(find.byType(HikaButton));
+
+      // Assert
+      expect(taps, 0);
+    });
+
+    testWidgets('should announce label and loading when loading', (
+      tester,
+    ) async {
+      // Arrange
+      final semantics = tester.ensureSemantics();
+
+      // Act
+      await pump(
+        tester,
+        HikaButton.primary(label: label, onPressed: noop, isLoading: true),
+      );
+
+      // Assert
+      expect(find.bySemanticsLabel('$label، جارٍ التحميل'), findsOneWidget);
+      semantics.dispose();
+    });
+
+    testWidgets('should hide disabled reason when loading', (tester) async {
+      // Arrange + Act
+      await pump(
+        tester,
+        const HikaButton.primary(
+          label: label,
+          onPressed: null,
+          isLoading: true,
+          disabledReason: reason,
+        ),
+      );
+
+      // Assert
+      expect(find.text(reason), findsNothing);
+    });
+  });
+
+  group('HikaButton price', () {
+    const addLabel = 'إضافة إلى السلة';
+
+    HikaButton priced(String price) =>
+        HikaButton.primary(label: addLabel, onPressed: noop, price: price);
+
+    testWidgets('should show label and price joined when price is given', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await pump(tester, priced('220'));
+
+      // Assert
+      expect(find.text('$addLabel · 220'), findsOneWidget);
+    });
+
+    testWidgets('should fade between prices when price changes', (
+      tester,
+    ) async {
+      // Arrange
+      await pump(tester, priced('220'));
+
+      // Act: halfway through HikaMotion.base (200 ms).
+      await pump(tester, priced('530'));
+      await tester.pump(const Duration(milliseconds: 100));
+
+      // Assert: both texts are on screen mid-fade.
+      expect(find.text('$addLabel · 220'), findsOneWidget);
+      expect(find.text('$addLabel · 530'), findsOneWidget);
+    });
+
+    testWidgets('should switch price at once when animations are disabled', (
+      tester,
+    ) async {
+      // Arrange
+      await pump(tester, priced('220'), disableAnimations: true);
+
+      // Act
+      await pump(tester, priced('530'), disableAnimations: true);
+      await tester.pump();
+
+      // Assert
+      expect(find.text('$addLabel · 220'), findsNothing);
+    });
+  });
 }
````
