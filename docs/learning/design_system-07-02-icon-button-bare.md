# design_system-07-02 — `HikaIconButton.bare`

## Problem
- The app bar (back, actions) and the sheet close need a 48 icon button with nothing behind the icon. The sheet had its own copy; the app bar would be a 2nd and 3rd.

## Assumptions
- Icon 24 for every bare button. The design draws app bar actions and the sheet close at 22; one size keeps one API (the sheet already used 24).
- No loading state on bare (no design for it): the ctor sets `isLoading = false`.
- Disabled = `textDisabled` icon; pressed = scale only (no design color).

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Named ctor `.bare` on `HikaIconButton` | a new `HikaBareIconButton` widget | same press, semantics and 48 area; callers find all icon buttons in one place | `build` has one early branch |
| Private `enum _Look` instead of `bool _tint` | a 2nd bool `_bare` | 3 looks in one field, no impossible pair (`tint` + `bare`) | small rename in the class |
| Sheet close switched to `.bare` | leave the sheet copy | core rule: code used in 2+ places lives once in `core/` | touches a finished file (its tests still pass unchanged) |

## Thinking steps
1. Find every bare icon button in the design: app bar back + actions, sheet close.
2. Compare with `.neutral` / `.tint`: same touch area and semantics, only the circle differs → one more look, not a new widget.
3. Return early for bare (no circle `Container`), keep the circle path as it was.
4. Replace the sheet's private copy; run its tests to prove the look and label did not change.

## Files
- `lib/core/widgets/hika_icon_button.dart` — `.bare` ctor, `_Look` enum, bare branch in `build`
- `lib/core/widgets/hika_bottom_sheet.dart` — close uses `.bare`
- `lib/core/dev/design_gallery/control_sections.dart` — 2 bare buttons in `Buttons` (enabled back, disabled close)
- `test/core/widgets/hika_icon_button_test.dart` — `bare` group

## Principles & patterns
- **Named constructors for variants** — one widget, one look per ctor — overkill if the looks share nothing
- **Enum over booleans** — `_Look` makes impossible states impossible — overkill for a true two-state flag
- **DRY in `core/`** — the sheet close and the app bar share one button — not worth it for a one-off

## Tests
- `should be 48 × 48 with nothing behind the icon` — touch area + no circle `Container`
- `should use a 24 textPrimary icon when enabled` — failed when the color was swapped to `textSecondary`
- `should use a textDisabled icon when onPressed is null` — failed when the disabled branch was removed
- `should call onPressed when tapped`
- Sheet tests (`48 and «إغلاق»`, `close when close is tapped`) pass unchanged → the switch kept the behavior
- Not tested: pressed scale (covered by `HikaPressable` tests)

## Quiz
1. Why an early `return` for bare instead of a transparent 40 circle?
2. What impossible state does `_Look` remove compared with two booleans?
3. Why is the sheet change safe without new sheet tests?
4. When would a separate widget be better than a named constructor?

## Diff
````diff
diff --git a/lib/core/dev/design_gallery/control_sections.dart b/lib/core/dev/design_gallery/control_sections.dart
index ea13284..476d52d 100644
--- a/lib/core/dev/design_gallery/control_sections.dart
+++ b/lib/core/dev/design_gallery/control_sections.dart
@@ -118,6 +118,16 @@ class ButtonsSection extends StatelessWidget {
                 semanticLabel: 'إضافة إلى السلة الصنف نفد',
                 onPressed: null,
               ),
+              HikaIconButton.bare(
+                icon: HikaIcons.back,
+                semanticLabel: 'رجوع',
+                onPressed: _noop,
+              ),
+              HikaIconButton.bare(
+                icon: HikaIcons.close,
+                semanticLabel: 'إغلاق',
+                onPressed: null,
+              ),
             ],
           ),
         ],
diff --git a/lib/core/widgets/hika_bottom_sheet.dart b/lib/core/widgets/hika_bottom_sheet.dart
index 0f00bd3..99a7371 100644
--- a/lib/core/widgets/hika_bottom_sheet.dart
+++ b/lib/core/widgets/hika_bottom_sheet.dart
@@ -7,7 +7,7 @@ import '../theme/hika_shadows.dart';
 import '../theme/hika_spacing.dart';
 import '../theme/theme_context.dart';
 import 'hika_icon.dart';
-import 'hika_pressable.dart';
+import 'hika_icon_button.dart';
 
 /// Shows a modal sheet with a handle, a [title], a close button and a
 /// scrolling [child] (design `HO-C-Overlays`).
@@ -106,15 +106,10 @@ class _HikaBottomSheet extends StatelessWidget {
                       child: Text(title, style: context.textStyles.h2),
                     ),
                   ),
-                  HikaPressable(
-                    onTap: () => Navigator.of(context).pop(),
+                  HikaIconButton.bare(
+                    icon: HikaIcons.close,
                     semanticLabel: AppLocalizations.of(context).sheetClose,
-                    builder: (context, _) => SizedBox.square(
-                      dimension: HikaSpacing.minTouchTarget,
-                      child: Center(
-                        child: HikaIcon(HikaIcons.close, color: c.textPrimary),
-                      ),
-                    ),
+                    onPressed: () => Navigator.of(context).pop(),
                   ),
                 ],
               ),
diff --git a/lib/core/widgets/hika_icon_button.dart b/lib/core/widgets/hika_icon_button.dart
index c3a3820..af113fc 100644
--- a/lib/core/widgets/hika_icon_button.dart
+++ b/lib/core/widgets/hika_icon_button.dart
@@ -12,6 +12,8 @@ import 'hika_spinner.dart';
 ///
 /// - [HikaIconButton.neutral]: white with a border (back, close).
 /// - [HikaIconButton.tint]: primary tint, filled primary when pressed (add to cart).
+/// - [HikaIconButton.bare]: a 24 icon with nothing behind it (app bar, sheet
+///   close, design `M1-Navigation`).
 ///
 /// [semanticLabel] is required: the icon alone says nothing to a screen reader.
 /// A null `onPressed` disables it. [isLoading] shows a spinner and ignores taps.
@@ -22,7 +24,7 @@ class HikaIconButton extends StatelessWidget {
     required this.onPressed,
     this.isLoading = false,
     super.key,
-  }) : _tint = false;
+  }) : _look = _Look.neutral;
 
   const HikaIconButton.tint({
     required this.icon,
@@ -30,13 +32,21 @@ class HikaIconButton extends StatelessWidget {
     required this.onPressed,
     this.isLoading = false,
     super.key,
-  }) : _tint = true;
+  }) : _look = _Look.tint;
+
+  const HikaIconButton.bare({
+    required this.icon,
+    required this.semanticLabel,
+    required this.onPressed,
+    super.key,
+  }) : isLoading = false,
+       _look = _Look.bare;
 
   final HikaIcons icon;
   final String semanticLabel;
   final VoidCallback? onPressed;
   final bool isLoading;
-  final bool _tint;
+  final _Look _look;
 
   static const _circle = 40.0;
   static const _iconSize = 20.0;
@@ -51,9 +61,21 @@ class HikaIconButton extends StatelessWidget {
           ? AppLocalizations.of(context).buttonLoading(semanticLabel)
           : semanticLabel,
       builder: (context, pressed) {
+        final c = context.colors;
+        if (_look == _Look.bare) {
+          return SizedBox.square(
+            dimension: HikaSpacing.minTouchTarget,
+            child: Center(
+              child: HikaIcon(
+                icon,
+                color: enabled ? c.textPrimary : c.textDisabled,
+              ),
+            ),
+          );
+        }
         final style = _IconButtonStyle.of(
-          context.colors,
-          tint: _tint,
+          c,
+          tint: _look == _Look.tint,
           enabled: enabled,
           pressed: pressed,
         );
@@ -83,6 +105,8 @@ class HikaIconButton extends StatelessWidget {
   }
 }
 
+enum _Look { neutral, tint, bare }
+
 /// Colors for one look in one state (table in `04-buttons_inputs.md`).
 class _IconButtonStyle {
   const _IconButtonStyle({
diff --git a/test/core/widgets/hika_icon_button_test.dart b/test/core/widgets/hika_icon_button_test.dart
index 7b08ad8..02b47a2 100644
--- a/test/core/widgets/hika_icon_button_test.dart
+++ b/test/core/widgets/hika_icon_button_test.dart
@@ -312,5 +312,82 @@ void main() {
         findsOneWidget,
       );
     });
+
+    group('bare', () {
+      testWidgets('should be 48 × 48 with nothing behind the icon', (
+        tester,
+      ) async {
+        // Arrange + Act
+        await pump(
+          tester,
+          HikaIconButton.bare(
+            icon: HikaIcons.back,
+            semanticLabel: 'رجوع',
+            onPressed: noop,
+          ),
+        );
+
+        // Assert
+        expect(
+          tester.getSize(find.byType(HikaIconButton)),
+          const Size.square(48),
+        );
+        expect(circle(), findsNothing);
+      });
+
+      testWidgets('should use a 24 textPrimary icon when enabled', (
+        tester,
+      ) async {
+        // Arrange + Act
+        await pump(
+          tester,
+          HikaIconButton.bare(
+            icon: HikaIcons.back,
+            semanticLabel: 'رجوع',
+            onPressed: noop,
+          ),
+        );
+
+        // Assert
+        final icon = tester.widget<HikaIcon>(find.byType(HikaIcon));
+        expect((icon.size, icon.color), (24, colors.textPrimary));
+      });
+
+      testWidgets('should use a textDisabled icon when onPressed is null', (
+        tester,
+      ) async {
+        // Arrange + Act
+        await pump(
+          tester,
+          const HikaIconButton.bare(
+            icon: HikaIcons.close,
+            semanticLabel: 'إغلاق',
+            onPressed: null,
+          ),
+        );
+
+        // Assert
+        expect(iconColor(tester), colors.textDisabled);
+      });
+
+      testWidgets('should call onPressed when tapped', (tester) async {
+        // Arrange
+        var taps = 0;
+        await pump(
+          tester,
+          HikaIconButton.bare(
+            icon: HikaIcons.back,
+            semanticLabel: 'رجوع',
+            onPressed: () => taps++,
+          ),
+        );
+
+        // Act
+        await tester.tap(find.byType(HikaIconButton));
+
+        // Assert
+        expect(taps, 1);
+      });
+    });
   });
 }
````
