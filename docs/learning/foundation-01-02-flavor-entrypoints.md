# foundation-01-02 — Flavor + entrypoints

<!-- Written by Claude. Short bullets only. Gemini explains ONLY what is written here + the diff. -->

## Problem
- One `main.dart` cannot start the app against two environments (dev / prod). We need one entrypoint per flavor that share the same startup code.

## Assumptions
- `bootstrap(Flavor flavor)` receives the flavor now but does not use it yet — Firebase init per flavor uses it in 03.
- Placeholder screen is an empty `Scaffold` (no text) — text must come from l10n, which arrives in task 04.

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `main_dev.dart` / `main_prod.dart` → shared `bootstrap()` | One `main.dart` + `--dart-define=FLAVOR=dev` | Flavor is chosen at compile time by the file (`-t`), impossible to mistype; matches Android `productFlavors` | Two tiny files instead of one |
| `enum Flavor { dev, prod }` | String / bool `isDev` | Exhaustive `switch` — compiler forces handling every flavor | — |
| `bootstrap` is `async` | Sync | Firebase init (03) and DI (02) are async and go here | — |
| Added `test/app_test.dart` now (planned for 04) | Leave `test/` empty | Deleting the counter test would leave zero tests; 04 extends this file | Small deviation from the task's file list |

## Thinking steps
1. Separate "which environment" (entrypoint) from "how the app starts" (bootstrap) from "what the app is" (`App`).
2. Keep `App` free of flavor logic — it only builds UI.
3. Remove the counter demo and its test.
4. Verify: analyze, test, `flutter build apk --debug -t lib/main_dev.dart`.

## Files
- `lib/core/config/flavor.dart` — the two environments.
- `lib/bootstrap.dart` — shared startup: binding init → `runApp`. Future home of Firebase + DI init.
- `lib/main_dev.dart` / `lib/main_prod.dart` — one-line entrypoints per flavor.
- `lib/app.dart` — root widget (`MaterialApp`, placeholder).
- `test/app_test.dart` — boot smoke test.
- Deleted: `lib/main.dart`, `test/widget_test.dart`.

## Principles & patterns
- **Composition root / bootstrap** — all wiring in one place before `runApp` — overkill for a single-environment toy app.
- **Single responsibility** — entrypoint picks env, bootstrap wires, `App` renders.

## Tests
- `should render placeholder scaffold when app starts` — proves `App` builds without errors. Replaced/extended in 04 with l10n + RTL checks.
- `bootstrap()` not tested — it calls `runApp` and binding init; covered by the manual run.

## Quiz
1. Why is `-t lib/main_dev.dart` safer than `--dart-define=FLAVOR=dev`?
2. Why does `WidgetsFlutterBinding.ensureInitialized()` have to run before Firebase init?
3. Why should `App` not know which flavor it is running?
4. What would you lose if `Flavor` was a `String`?

## Diff
<!-- Code + tests only (no docs, no generated l10n). Backfilled from commit(s): 515766e. -->

````diff
diff --git a/lib/app.dart b/lib/app.dart
new file mode 100644
index 0000000..e3ff1a1
--- /dev/null
+++ b/lib/app.dart
@@ -0,0 +1,10 @@
+import 'package:flutter/material.dart';
+
+class App extends StatelessWidget {
+  const App({super.key});
+
+  @override
+  Widget build(BuildContext context) {
+    return const MaterialApp(home: Scaffold());
+  }
+}
diff --git a/lib/bootstrap.dart b/lib/bootstrap.dart
new file mode 100644
index 0000000..d27b68a
--- /dev/null
+++ b/lib/bootstrap.dart
@@ -0,0 +1,9 @@
+import 'package:flutter/widgets.dart';
+
+import 'app.dart';
+import 'core/config/flavor.dart';
+
+Future<void> bootstrap(Flavor flavor) async {
+  WidgetsFlutterBinding.ensureInitialized();
+  runApp(const App());
+}
diff --git a/lib/core/config/flavor.dart b/lib/core/config/flavor.dart
new file mode 100644
index 0000000..398c9b9
--- /dev/null
+++ b/lib/core/config/flavor.dart
@@ -0,0 +1 @@
+enum Flavor { dev, prod }
diff --git a/lib/main.dart b/lib/main.dart
deleted file mode 100644
index 244a702..0000000
--- a/lib/main.dart
+++ /dev/null
@@ -1,122 +0,0 @@
-import 'package:flutter/material.dart';
-
-void main() {
-  runApp(const MyApp());
-}
-
-class MyApp extends StatelessWidget {
-  const MyApp({super.key});
-
-  // This widget is the root of your application.
-  @override
-  Widget build(BuildContext context) {
-    return MaterialApp(
-      title: 'Flutter Demo',
-      theme: ThemeData(
-        // This is the theme of your application.
-        //
-        // TRY THIS: Try running your application with "flutter run". You'll see
-        // the application has a purple toolbar. Then, without quitting the app,
-        // try changing the seedColor in the colorScheme below to Colors.green
-        // and then invoke "hot reload" (save your changes or press the "hot
-        // reload" button in a Flutter-supported IDE, or press "r" if you used
-        // the command line to start the app).
-        //
-        // Notice that the counter didn't reset back to zero; the application
-        // state is not lost during the reload. To reset the state, use hot
-        // restart instead.
-        //
-        // This works for code too, not just values: Most code changes can be
-        // tested with just a hot reload.
-        colorScheme: .fromSeed(seedColor: Colors.deepPurple),
-      ),
-      home: const MyHomePage(title: 'Flutter Demo Home Page'),
-    );
-  }
-}
-
-class MyHomePage extends StatefulWidget {
-  const MyHomePage({super.key, required this.title});
-
-  // This widget is the home page of your application. It is stateful, meaning
-  // that it has a State object (defined below) that contains fields that affect
-  // how it looks.
-
-  // This class is the configuration for the state. It holds the values (in this
-  // case the title) provided by the parent (in this case the App widget) and
-  // used by the build method of the State. Fields in a Widget subclass are
-  // always marked "final".
-
-  final String title;
-
-  @override
-  State<MyHomePage> createState() => _MyHomePageState();
-}
-
-class _MyHomePageState extends State<MyHomePage> {
-  int _counter = 0;
-
-  void _incrementCounter() {
-    setState(() {
-      // This call to setState tells the Flutter framework that something has
-      // changed in this State, which causes it to rerun the build method below
-      // so that the display can reflect the updated values. If we changed
-      // _counter without calling setState(), then the build method would not be
-      // called again, and so nothing would appear to happen.
-      _counter++;
-    });
-  }
-
-  @override
-  Widget build(BuildContext context) {
-    // This method is rerun every time setState is called, for instance as done
-    // by the _incrementCounter method above.
-    //
-    // The Flutter framework has been optimized to make rerunning build methods
-    // fast, so that you can just rebuild anything that needs updating rather
-    // than having to individually change instances of widgets.
-    return Scaffold(
-      appBar: AppBar(
-        // TRY THIS: Try changing the color here to a specific color (to
-        // Colors.amber, perhaps?) and trigger a hot reload to see the AppBar
-        // change color while the other colors stay the same.
-        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
-        // Here we take the value from the MyHomePage object that was created by
-        // the App.build method, and use it to set our appbar title.
-        title: Text(widget.title),
-      ),
-      body: Center(
-        // Center is a layout widget. It takes a single child and positions it
-        // in the middle of the parent.
-        child: Column(
-          // Column is also a layout widget. It takes a list of children and
-          // arranges them vertically. By default, it sizes itself to fit its
-          // children horizontally, and tries to be as tall as its parent.
-          //
-          // Column has various properties to control how it sizes itself and
-          // how it positions its children. Here we use mainAxisAlignment to
-          // center the children vertically; the main axis here is the vertical
-          // axis because Columns are vertical (the cross axis would be
-          // horizontal).
-          //
-          // TRY THIS: Invoke "debug painting" (choose the "Toggle Debug Paint"
-          // action in the IDE, or press "p" in the console), to see the
-          // wireframe for each widget.
-          mainAxisAlignment: .center,
-          children: [
-            const Text('You have pushed the button this many times:'),
-            Text(
-              '$_counter',
-              style: Theme.of(context).textTheme.headlineMedium,
-            ),
-          ],
-        ),
-      ),
-      floatingActionButton: FloatingActionButton(
-        onPressed: _incrementCounter,
-        tooltip: 'Increment',
-        child: const Icon(Icons.add),
-      ),
-    );
-  }
-}
diff --git a/lib/main_dev.dart b/lib/main_dev.dart
new file mode 100644
index 0000000..029e55a
--- /dev/null
+++ b/lib/main_dev.dart
@@ -0,0 +1,4 @@
+import 'bootstrap.dart';
+import 'core/config/flavor.dart';
+
+Future<void> main() => bootstrap(Flavor.dev);
diff --git a/lib/main_prod.dart b/lib/main_prod.dart
new file mode 100644
index 0000000..f420ad3
--- /dev/null
+++ b/lib/main_prod.dart
@@ -0,0 +1,4 @@
+import 'bootstrap.dart';
+import 'core/config/flavor.dart';
+
+Future<void> main() => bootstrap(Flavor.prod);
diff --git a/test/app_test.dart b/test/app_test.dart
new file mode 100644
index 0000000..01e12a4
--- /dev/null
+++ b/test/app_test.dart
@@ -0,0 +1,15 @@
+import 'package:flutter/material.dart';
+import 'package:flutter_test/flutter_test.dart';
+import 'package:hika_app/app.dart';
+
+void main() {
+  group('App', () {
+    testWidgets('should render placeholder scaffold when app starts', (
+      tester,
+    ) async {
+      await tester.pumpWidget(const App());
+
+      expect(find.byType(Scaffold), findsOneWidget);
+    });
+  });
+}
diff --git a/test/widget_test.dart b/test/widget_test.dart
deleted file mode 100644
index 207fecf..0000000
--- a/test/widget_test.dart
+++ /dev/null
@@ -1,30 +0,0 @@
-// This is a basic Flutter widget test.
-//
-// To perform an interaction with a widget in your test, use the WidgetTester
-// utility in the flutter_test package. For example, you can send tap and scroll
-// gestures. You can also use WidgetTester to find child widgets in the widget
-// tree, read text, and verify that the values of widget properties are correct.
-
-import 'package:flutter/material.dart';
-import 'package:flutter_test/flutter_test.dart';
-
-import 'package:hika_app/main.dart';
-
-void main() {
-  testWidgets('Counter increments smoke test', (WidgetTester tester) async {
-    // Build our app and trigger a frame.
-    await tester.pumpWidget(const MyApp());
-
-    // Verify that our counter starts at 0.
-    expect(find.text('0'), findsOneWidget);
-    expect(find.text('1'), findsNothing);
-
-    // Tap the '+' icon and trigger a frame.
-    await tester.tap(find.byIcon(Icons.add));
-    await tester.pump();
-
-    // Verify that our counter has incremented.
-    expect(find.text('0'), findsNothing);
-    expect(find.text('1'), findsOneWidget);
-  });
-}
````
