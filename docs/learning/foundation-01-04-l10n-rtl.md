# foundation-01-04 — l10n (Arabic) + forced RTL

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- Project rule: no hard-coded text — every string is an l10n key. App is Arabic only and must always lay out right-to-left, whatever the phone's language.

## Assumptions
- Only one key for now (`appTitle`); the planned `placeholderMessage` was dropped — the placeholder shows `appTitle`, a second key would be unused.
- `app_en.arb` stays empty (overview: kept for later). Missing keys fall back to the Arabic template.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `flutter gen-l10n` (built-in, `generate: true`) | `easy_localization`, `intl_utils` | Official, no extra package, no build_runner, type-safe getters | Must re-run gen-l10n (auto on `flutter run`/`pub get`) after ARB edits |
| `locale: Locale('ar')` forced | Follow device locale | Arabic-only app; device in English must still get RTL | Ignores device language — intended |
| ARB in `lib/core/l10n`, output in `lib/core/l10n/generated` | Default `lib/l10n` | Architecture §2 puts l10n under `core/`; generated code in its own folder, excluded from lints | — |
| `nullable-getter: false` | Default nullable | `AppLocalizations.of(context)` returns non-null → no `!` everywhere | Throws if delegates are missing (fails loudly — wanted) |
| `onGenerateTitle` instead of `title` | `title: 'هيكا'` | `title` is built before localizations exist → would need a hard-coded string | — |

## Thinking steps
1. Add `flutter_localizations` (SDK) + `intl` via `flutter pub add`, `generate: true`.
2. Configure `l10n.yaml` (Arabic is the template).
3. Generate, then wire delegates + forced locale into `MaterialApp`.
4. Tests: text comes from ARB, and direction is RTL even though the test environment defaults to `en_US`.

## Files
- `l10n.yaml` — gen-l10n config.
- `lib/core/l10n/app_ar.arb` / `app_en.arb` — strings (Arabic template, English empty).
- `lib/core/l10n/generated/*` — generated `AppLocalizations` (do not edit).
- `lib/app.dart` — locale, delegates, title, placeholder page.
- `pubspec.yaml` / `pubspec.lock` — packages + `generate: true`.
- `test/app_test.dart` — l10n + RTL checks.

## Principles & patterns
- **Single source of truth for text** — ARB files — overkill for a one-screen internal tool.
- **Fail loudly** — non-null getter crashes early if l10n is not wired.

## Tests
- `should render Arabic app title when app starts` — proves the text comes through l10n.
- `should lay out right-to-left when app starts` — tests default to `en_US`; this fails if `locale: Locale('ar')` is removed. Most important test here.
- Not tested: generated code (Flutter's responsibility).

## Quiz
1. Why does RTL work without wrapping anything in `Directionality`?
2. Why `onGenerateTitle` and not `title`?
3. If you add a key only to `app_ar.arb`, what does the English locale show?
4. What does `nullable-getter: false` change at call sites?
5. Why would the text test still pass without the forced locale, but the RTL test fail?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Backfilled from commit(s): 79c39ed. -->

````diff
diff --git a/l10n.yaml b/l10n.yaml
new file mode 100644
index 0000000..2dcad29
--- /dev/null
+++ b/l10n.yaml
@@ -0,0 +1,5 @@
+arb-dir: lib/core/l10n
+template-arb-file: app_ar.arb
+output-dir: lib/core/l10n/generated
+output-localization-file: app_localizations.dart
+nullable-getter: false
diff --git a/lib/app.dart b/lib/app.dart
index e3ff1a1..164baa6 100644
--- a/lib/app.dart
+++ b/lib/app.dart
@@ -1,10 +1,29 @@
 import 'package:flutter/material.dart';
 
+import 'core/l10n/generated/app_localizations.dart';
+
 class App extends StatelessWidget {
   const App({super.key});
 
   @override
   Widget build(BuildContext context) {
-    return const MaterialApp(home: Scaffold());
+    return MaterialApp(
+      locale: const Locale('ar'),
+      localizationsDelegates: AppLocalizations.localizationsDelegates,
+      supportedLocales: AppLocalizations.supportedLocales,
+      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
+      home: const _PlaceholderPage(),
+    );
+  }
+}
+
+class _PlaceholderPage extends StatelessWidget {
+  const _PlaceholderPage();
+
+  @override
+  Widget build(BuildContext context) {
+    return Scaffold(
+      body: Center(child: Text(AppLocalizations.of(context).appTitle)),
+    );
   }
 }
diff --git a/lib/core/l10n/app_ar.arb b/lib/core/l10n/app_ar.arb
new file mode 100644
index 0000000..3c1b661
--- /dev/null
+++ b/lib/core/l10n/app_ar.arb
@@ -0,0 +1,7 @@
+{
+  "@@locale": "ar",
+  "appTitle": "هيكا",
+  "@appTitle": {
+    "description": "App name shown in the OS task switcher and the placeholder screen"
+  }
+}
diff --git a/lib/core/l10n/app_en.arb b/lib/core/l10n/app_en.arb
new file mode 100644
index 0000000..7dc6d05
--- /dev/null
+++ b/lib/core/l10n/app_en.arb
@@ -0,0 +1,3 @@
+{
+  "@@locale": "en"
+}
diff --git a/pubspec.yaml b/pubspec.yaml
index 4a11d7b..53752d6 100644
--- a/pubspec.yaml
+++ b/pubspec.yaml
@@ -34,6 +34,9 @@ dependencies:
   # The following adds the Cupertino Icons font to your application.
   # Use with the CupertinoIcons class for iOS style icons.
   cupertino_icons: ^1.0.8
+  flutter_localizations:
+    sdk: flutter
+  intl: ^0.20.3
 
 dev_dependencies:
   flutter_test:
@@ -55,6 +58,7 @@ flutter:
   # The following line ensures that the Material Icons font is
   # included with your application, so that you can use the icons in
   # the material Icons class.
+  generate: true
   uses-material-design: true
 
   # To add assets to your application, add an assets section, like this:
diff --git a/test/app_test.dart b/test/app_test.dart
index 01e12a4..f01fac6 100644
--- a/test/app_test.dart
+++ b/test/app_test.dart
@@ -4,12 +4,21 @@ import 'package:hika_app/app.dart';
 
 void main() {
   group('App', () {
-    testWidgets('should render placeholder scaffold when app starts', (
+    testWidgets('should render Arabic app title when app starts', (
       tester,
     ) async {
       await tester.pumpWidget(const App());
+      await tester.pumpAndSettle();
 
-      expect(find.byType(Scaffold), findsOneWidget);
+      expect(find.text('هيكا'), findsOneWidget);
+    });
+
+    testWidgets('should lay out right-to-left when app starts', (tester) async {
+      await tester.pumpWidget(const App());
+      await tester.pumpAndSettle();
+
+      final context = tester.element(find.byType(Scaffold));
+      expect(Directionality.of(context), TextDirection.rtl);
     });
   });
 }
````

Generated / asset files (not shown):

```text
 pubspec.lock | 13 +++++++++++++
 1 file changed, 13 insertions(+)
```
