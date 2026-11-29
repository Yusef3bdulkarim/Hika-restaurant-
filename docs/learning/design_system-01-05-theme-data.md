# design_system-01-05 — ThemeData + wire into App

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- Our tokens exist but the app still runs on Material's default theme (purple, Roboto). Connect them so our widgets **and** Material's own widgets use the design.

## Assumptions
- `secondary` = `primary`: the design has one brand color; Material widgets that use `secondary` should look the same.
- Material text slots with no design twin get the closest style (e.g. all `display*` → `display`), so no slot is left on Roboto.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| Full `ColorScheme(...)` | `ColorScheme.fromSeed(primary)` | `fromSeed` **generates** colors that aren't in the design (rule: no color outside the tokens) | More lines to map |
| No `fontFamily:` in `ThemeData` | `fontFamily: readex` | `ThemeData` applies `fontFamily` to **every** text slot → would turn Baloo headings into Readex | Must fill all 15 slots ourselves |
| Fill all 15 `TextTheme` slots | Only the ones we use | Unset slots fall back to Roboto → wrong Arabic font in Material widgets | Some slots share a style |
| `letterSpacing: 0` in the theme mapping | Leave Material's default | Material's type geometry adds `0.25` etc. → breaks Arabic letter joining look; design has no letter spacing | — |
| `context.colors` with `!` | Nullable + fallback | Missing theme = wiring bug → fail loudly (project rule: no silent defaults) | Crash if a test forgets the theme |
| `const` removed on `ColorScheme` | Keep `const` | A `const` expression can't read fields of another object (`colors.primary`) | Built once per `light()` call — negligible |

## Thinking steps
1. Map tokens → Material `ColorScheme` slots by **role** (container = tint, outline = border…).
2. Map text styles → `TextTheme` slots by what Material uses them for (`bodyMedium` = default `Text`, `bodyLarge` = `TextField`, `titleLarge` = `AppBar`).
3. Find hidden defaults: `fontFamily` overrides everything; geometry adds letter spacing.
4. Prove the hidden default with a test, then break the code on purpose and watch the test fail (mutation check: `0.25` came back).

## Files
- `lib/core/theme/hika_theme.dart` — `HikaTheme.light()` → `ThemeData`.
- `lib/core/theme/theme_context.dart` — `context.colors` / `context.textStyles`.
- `lib/app.dart` — `theme: HikaTheme.light()`.
- `test/core/theme/hika_theme_test.dart` — 4 tests.

## Principles & patterns
- **Adapter** — `HikaTheme` translates our tokens into Material's vocabulary — overkill if no Material widget is used.
- **Extension methods on `BuildContext`** — short, discoverable access — overkill for a value read in one place.
- **Mutation check** — break the code, the test must fail — overkill for trivial getters.

## Tests
- `should expose HikaColors and HikaTextStyles when theme is built` — extensions are registered.
- `should map primary and background into ColorScheme and scaffold when theme is built` — Material widgets and screens get our colors.
- `should read colors from context when widget is under HikaTheme` — the `context` API works end to end.
- `should render unstyled text in Readex textPrimary when widget is under HikaTheme` — default `Text` font, color, and zero letter spacing; verified it fails (`0.25`) without the fix.
- Not tested: each of the 18 `ColorScheme` / 15 `TextTheme` mappings — a copy of the file; checked in the gallery (01-06).

## Quiz
1. Why not `ColorScheme.fromSeed(seedColor: primary)`?
2. What happens to the Baloo headings if we pass `fontFamily: HikaFonts.readex` to `ThemeData`?
3. Where did the `0.25` letter spacing come from, and why is it bad for Arabic?
4. Why does `context.colors` use `!` instead of returning a default theme?
5. Why did `const ColorScheme(primary: colors.primary)` not compile even though `colors` is `const`?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Backfilled from commit(s): cc7d6f6 8ff09b0. -->

### cc7d6f6 — feat(design-system): build ThemeData from tokens and wire into App

````diff
diff --git a/lib/app.dart b/lib/app.dart
index 725c1f0..c6d20e5 100644
--- a/lib/app.dart
+++ b/lib/app.dart
@@ -3,6 +3,7 @@ import 'package:go_router/go_router.dart';
 
 import 'core/l10n/generated/app_localizations.dart';
 import 'core/router/app_router.dart';
+import 'core/theme/hika_theme.dart';
 
 class App extends StatefulWidget {
   const App({super.key});
@@ -27,6 +28,7 @@ class _AppState extends State<App> {
       localizationsDelegates: AppLocalizations.localizationsDelegates,
       supportedLocales: AppLocalizations.supportedLocales,
       onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
+      theme: HikaTheme.light(),
       routerConfig: _router,
     );
   }
diff --git a/lib/core/theme/hika_theme.dart b/lib/core/theme/hika_theme.dart
new file mode 100644
index 0000000..696f6bc
--- /dev/null
+++ b/lib/core/theme/hika_theme.dart
@@ -0,0 +1,63 @@
+import 'package:flutter/material.dart';
+
+import 'hika_colors.dart';
+import 'hika_text_styles.dart';
+
+/// Builds the app `ThemeData` from the design tokens (light only in v1).
+abstract final class HikaTheme {
+  static ThemeData light() {
+    const colors = HikaColors.light;
+    const styles = HikaTextStyles.standard;
+
+    return ThemeData(
+      colorScheme: ColorScheme(
+        brightness: Brightness.light,
+        primary: colors.primary,
+        onPrimary: colors.onPrimary,
+        primaryContainer: colors.primaryTint,
+        onPrimaryContainer: colors.primaryDeep,
+        secondary: colors.primary,
+        onSecondary: colors.onPrimary,
+        error: colors.errorFg,
+        onError: colors.onPrimary,
+        errorContainer: colors.errorBg,
+        onErrorContainer: colors.errorFg,
+        surface: colors.surface,
+        onSurface: colors.textPrimary,
+        onSurfaceVariant: colors.textSecondary,
+        surfaceContainerHighest: colors.surfaceMuted,
+        outline: colors.borderStrong,
+        outlineVariant: colors.border,
+        scrim: colors.scrim,
+      ),
+      scaffoldBackgroundColor: colors.background,
+      textTheme: _textTheme(styles, colors.textPrimary),
+      extensions: const [colors, styles],
+    );
+  }
+
+  /// Fills every Material slot so no widget falls back to Roboto, and
+  /// zeroes letter spacing that Material's type geometry would add.
+  static TextTheme _textTheme(HikaTextStyles s, Color color) {
+    TextStyle on(TextStyle style) =>
+        style.copyWith(color: color, letterSpacing: 0);
+
+    return TextTheme(
+      displayLarge: on(s.display),
+      displayMedium: on(s.display),
+      displaySmall: on(s.display),
+      headlineLarge: on(s.h1),
+      headlineMedium: on(s.h1),
+      headlineSmall: on(s.h1),
+      titleLarge: on(s.h2),
+      titleMedium: on(s.title),
+      titleSmall: on(s.label),
+      bodyLarge: on(s.body),
+      bodyMedium: on(s.body),
+      bodySmall: on(s.caption),
+      labelLarge: on(s.bodyStrong),
+      labelMedium: on(s.label),
+      labelSmall: on(s.micro),
+    );
+  }
+}
diff --git a/lib/core/theme/theme_context.dart b/lib/core/theme/theme_context.dart
new file mode 100644
index 0000000..b734f3b
--- /dev/null
+++ b/lib/core/theme/theme_context.dart
@@ -0,0 +1,12 @@
+import 'package:flutter/material.dart';
+
+import 'hika_colors.dart';
+import 'hika_text_styles.dart';
+
+/// `context.colors.primary`, `context.textStyles.body`.
+/// Throws if the widget is not under `HikaTheme` — a wiring bug, not a runtime case.
+extension HikaThemeContext on BuildContext {
+  HikaColors get colors => Theme.of(this).extension<HikaColors>()!;
+
+  HikaTextStyles get textStyles => Theme.of(this).extension<HikaTextStyles>()!;
+}
diff --git a/test/core/theme/hika_theme_test.dart b/test/core/theme/hika_theme_test.dart
new file mode 100644
index 0000000..d90f46d
--- /dev/null
+++ b/test/core/theme/hika_theme_test.dart
@@ -0,0 +1,81 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/core/theme/hika_colors.dart';
+import 'package:hika_app/core/theme/hika_fonts.dart';
+import 'package:hika_app/core/theme/hika_text_styles.dart';
+import 'package:hika_app/core/theme/hika_theme.dart';
+import 'package:hika_app/core/theme/theme_context.dart';
+
+void main() {
+  group('HikaTheme', () {
+    group('light', () {
+      test(
+        'should expose HikaColors and HikaTextStyles when theme is built',
+        () {
+          // Act
+          final theme = HikaTheme.light();
+
+          // Assert
+          expect(theme.extension<HikaColors>(), HikaColors.light);
+          expect(theme.extension<HikaTextStyles>(), HikaTextStyles.standard);
+        },
+      );
+
+      test('should map primary and background into ColorScheme and scaffold when theme is built', () {
+        // Act
+        final theme = HikaTheme.light();
+
+        // Assert
+        expect(theme.colorScheme.primary, HikaColors.light.primary);
+        expect(theme.scaffoldBackgroundColor, HikaColors.light.background);
+      });
+
+      testWidgets(
+        'should read colors from context when widget is under HikaTheme',
+        (tester) async {
+          // Arrange
+          late HikaColors colors;
+          late HikaTextStyles styles;
+
+          // Act
+          await tester.pumpWidget(
+            MaterialApp(
+              theme: HikaTheme.light(),
+              home: Builder(
+                builder: (context) {
+                  colors = context.colors;
+                  styles = context.textStyles;
+                  return const SizedBox();
+                },
+              ),
+            ),
+          );
+
+          // Assert
+          expect(colors, HikaColors.light);
+          expect(styles, HikaTextStyles.standard);
+        },
+      );
+
+      testWidgets(
+        'should render unstyled text in Readex textPrimary when widget is under HikaTheme',
+        (tester) async {
+          // Act
+          await tester.pumpWidget(
+            MaterialApp(
+              theme: HikaTheme.light(),
+              home: const Scaffold(body: Text('هيكا')),
+            ),
+          );
+
+          // Assert
+          final style = DefaultTextStyle.of(tester.element(find.text('هيكا')))
+              .style;
+          expect(style.fontFamily, HikaFonts.readex);
+          expect(style.color, HikaColors.light.textPrimary);
+          expect(style.letterSpacing, 0);
+        },
+      );
+    });
+  });
+}
````

### 8ff09b0 — fix(design-system): address tokens review nits (only this task's files)

````diff
diff --git a/lib/app.dart b/lib/app.dart
index 3e5322f..8cf4a4c 100644
--- a/lib/app.dart
+++ b/lib/app.dart
@@ -17,6 +17,7 @@ class App extends StatefulWidget {
 
 class _AppState extends State<App> {
   late final GoRouter _router = createRouter(flavor: widget.flavor);
+  final ThemeData _theme = HikaTheme.light();
 
   @override
   void dispose() {
@@ -31,7 +32,7 @@ class _AppState extends State<App> {
       localizationsDelegates: AppLocalizations.localizationsDelegates,
       supportedLocales: AppLocalizations.supportedLocales,
       onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
-      theme: HikaTheme.light(),
+      theme: _theme,
       routerConfig: _router,
     );
   }
diff --git a/lib/core/theme/hika_theme.dart b/lib/core/theme/hika_theme.dart
index 696f6bc..1dd10a1 100644
--- a/lib/core/theme/hika_theme.dart
+++ b/lib/core/theme/hika_theme.dart
@@ -32,6 +32,8 @@ abstract final class HikaTheme {
       ),
       scaffoldBackgroundColor: colors.background,
       textTheme: _textTheme(styles, colors.textPrimary),
+      // Text on primary-colored surfaces; would fall back to Roboto otherwise.
+      primaryTextTheme: _textTheme(styles, colors.onPrimary),
       extensions: const [colors, styles],
     );
   }
diff --git a/test/core/theme/hika_theme_test.dart b/test/core/theme/hika_theme_test.dart
index d90f46d..3714788 100644
--- a/test/core/theme/hika_theme_test.dart
+++ b/test/core/theme/hika_theme_test.dart
@@ -76,6 +76,42 @@ void main() {
           expect(style.letterSpacing, 0);
         },
       );
+
+      testWidgets(
+        'should render Material button label in Readex with no letter spacing when widget is under HikaTheme',
+        (tester) async {
+          // Act
+          await tester.pumpWidget(
+            MaterialApp(
+              theme: HikaTheme.light(),
+              home: Scaffold(
+                body: ElevatedButton(
+                  onPressed: () {},
+                  child: const Text('أضف'),
+                ),
+              ),
+            ),
+          );
+
+          // Assert
+          final style = DefaultTextStyle.of(tester.element(find.text('أضف')))
+              .style;
+          expect(style.fontFamily, HikaFonts.readex);
+          expect(style.letterSpacing, 0);
+        },
+      );
+
+      test(
+        'should use Readex onPrimary in primaryTextTheme when theme is built',
+        () {
+          // Act
+          final style = HikaTheme.light().primaryTextTheme.bodyMedium!;
+
+          // Assert
+          expect(style.fontFamily, HikaFonts.readex);
+          expect(style.color, HikaColors.light.onPrimary);
+        },
+      );
     });
   });
 }
````
