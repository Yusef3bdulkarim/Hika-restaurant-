# auth-03-10b — Terms + privacy links (page half)

## Problem
- The signup terms line had two plain words; they must open the terms / privacy pages from `config/app`
- Uses 10a's `AppConfig.termsUrl` / `privacyUrl` + `UrlLauncherService.openWebPage`

## Assumptions
- Links are inline words inside the sentence (design), not `HikaLinkButton` → touch target = word height (~20), below 48
- A word with no URL keeps the line style: a colored word that does nothing would mislead
- Links show only when config is loaded; past splash it always is
- `SignupPage({required launcher})` like `ForceUpdatePage`; router wiring stays for task 11
- ARB was not in the plan's "Touch" list; one new key `signupLinkOpenFailed` is needed for the failure snackbar

## Decisions
| Decision | Alternatives considered | Why this one | Trade-off |
|---|---|---|---|
| `Text.rich` with `TextSpan` + `TapGestureRecognizer` | `HikaLinkButton` / `Wrap` of widgets | one sentence wraps naturally, matches design | small touch target |
| Split the translated sentence on slot chars `\u0001` / `\u0002` | build sentence from 3 ARB pieces | translator keeps word order in one string | slot chars must never appear in the text |
| `_TermsLine` = `StatefulWidget` owning 2 recognizers | create recognizers in `build()` | recognizers must be disposed; `build` must not create them | a bit more code |
| `BlocSelector<AppConfigBloc, …, ({terms, privacy})>` record | `BlocBuilder` on whole state | rebuilds only when the URLs change; record has value equality | none |
| Inject `UrlLauncherService` in the page | `sl<>()` inside the widget | testable with a mock, same as `ForceUpdatePage` | router must pass it |
| Failure → error snackbar | silent | no silent failures rule | none |

## Thinking steps
1. Where do URLs come from → `AppConfigBloc` already global → select only the two URLs
2. How to make part of a sentence tappable → `TextSpan.recognizer`
3. Who owns the recognizer lifecycle → a `State` with `dispose`
4. Keep the translated sentence whole → placeholders filled with slot chars, then `splitMapJoin`
5. Null URL → plain span · tap → `openWebPage` · `ApiFailure` + `mounted` → snackbar
6. Tests: span recognizer null / not null for states · real tap via `tapOnText` · failure snackbar · 5 mutations

## Files
- `lib/features/auth/presentation/pages/signup_page.dart` — `launcher` param, `_TermsLine` with 2 links
- `lib/core/l10n/app_ar.arb` — `signupLinkOpenFailed` «تعذر فتح الصفحة» + `signupTerms` description
- `test/features/auth/presentation/pages/signup_page_test.dart` — `_pump` gets config + launcher, group `SignupPage terms links`

## Principles & patterns
- **Dependency injection via constructor** — `launcher` on the page — overkill for a pure display widget with no side effects
- **Resource ownership** — `State` creates and disposes recognizers — overkill if nothing needs disposing (use `StatelessWidget`)
- **Selector with records** — narrow rebuilds — overkill when the widget needs the whole state
- **Mutation testing** — break code on purpose, confirm a test fails — overkill for trivial getters

## Tests
- `should show no link when the config is not loaded` — `AppConfigInitial` → both spans have no recognizer
- `should show no link when both URLs are null` — loaded config without URLs → plain words
- `should link only terms when only termsUrl is set` — each word decides on its own URL
- `should open termsUrl when the terms word is tapped` — real hit test (`tapOnText`) → right URL, only once, no snackbar
- `should open privacyUrl when the privacy words are tapped` — catches swapped URLs
- `should show the error snackbar when the page cannot open` — `ApiFailure(LaunchFailure())` → «تعذر فتح الصفحة»
- Mutations 5/5 killed: terms uses privacy URL · privacy uses terms URL · no snackbar · never link · selector ignores config
- Not tested: style colour of the link (visual, design check on device) · dispose of recognizers (framework behaviour, no observable output)

## Quiz
1. Why must `TapGestureRecognizer` not be created inside `build()`?
2. What breaks for a translator if the sentence is built from three separate ARB strings?
3. Why does `_open` check `mounted` after the `await`?
4. Why is the selector's return value a record and not a new class?
5. Why use `tapOnText` instead of calling `recognizer.onTap` directly in the tap tests?

## Diff

````diff
diff --git a/lib/core/l10n/app_ar.arb b/lib/core/l10n/app_ar.arb
index 8f58b51..d4c1abe 100644
--- a/lib/core/l10n/app_ar.arb
+++ b/lib/core/l10n/app_ar.arb
@@ -388,7 +388,7 @@
   },
   "signupTerms": "إنشاء الحساب يعني الموافقة على {terms} و{privacy}",
   "@signupTerms": {
-    "description": "Line under the signup button. terms and privacy are the two link words (links come in auth 03-10).",
+    "description": "Line under the signup button. terms and privacy are the two link words; each is a link only when its URL is in the config.",
     "placeholders": {
       "terms": {
         "type": "String",
@@ -408,6 +408,10 @@
   "@signupPrivacyLink": {
     "description": "Privacy link word inside signupTerms."
   },
+  "signupLinkOpenFailed": "تعذر فتح الصفحة",
+  "@signupLinkOpenFailed": {
+    "description": "Snackbar when the terms or privacy page cannot be opened."
+  },
   "signupNameTooShort": "الاسم قصير جدا",
   "@signupNameTooShort": {
     "description": "Signup name error: fewer than 2 characters after trimming."
diff --git a/lib/features/auth/presentation/pages/signup_page.dart b/lib/features/auth/presentation/pages/signup_page.dart
index 156ddd6..50d604e 100644
--- a/lib/features/auth/presentation/pages/signup_page.dart
+++ b/lib/features/auth/presentation/pages/signup_page.dart
@@ -1,8 +1,11 @@
+import 'package:flutter/gestures.dart';
 import 'package:flutter/material.dart';
 import 'package:flutter_bloc/flutter_bloc.dart';
 import 'package:go_router/go_router.dart';
 
 import '../../../../core/l10n/generated/app_localizations.dart';
+import '../../../../core/launcher/url_launcher_service.dart';
+import '../../../../core/result/api_result.dart';
 import '../../../../core/router/app_routes.dart';
 import '../../../../core/theme/hika_spacing.dart';
 import '../../../../core/theme/theme_context.dart';
@@ -14,6 +17,7 @@ import '../../../../core/widgets/hika_password_field.dart';
 import '../../../../core/widgets/hika_snackbar.dart';
 import '../../../../core/widgets/hika_text_field.dart';
 import '../../../../core/widgets/inline_alert.dart';
+import '../../../app_config/presentation/bloc/app_config_bloc.dart';
 import '../../domain/signup/signup_rules.dart';
 import '../bloc/signup_bloc.dart';
 import '../widgets/password_strength_meter.dart';
@@ -25,7 +29,10 @@ import '../widgets/password_strength_meter.dart';
 /// While loading the form ignores input; offline and error show an alert above
 /// the button and keep the typed data. Success goes home with a snackbar.
 class SignupPage extends StatefulWidget {
-  const SignupPage({super.key});
+  const SignupPage({super.key, required this.launcher});
+
+  /// Opens the terms and privacy pages.
+  final UrlLauncherService launcher;
 
   @override
   State<SignupPage> createState() => _SignupPageState();
@@ -187,7 +194,7 @@ class _SignupPageState extends State<SignupPage> {
                                     onPressed: _allFilled ? _submit : null,
                                   ),
                                 ),
-                                const _TermsLine(),
+                                _TermsLine(launcher: widget.launcher),
                               ],
                             ),
                           ),
@@ -328,19 +335,103 @@ class _PasswordSection extends StatelessWidget {
   }
 }
 
-/// Plain text here; the two words become links in auth 03-10.
-class _TermsLine extends StatelessWidget {
-  const _TermsLine();
+/// «الشروط» and «سياسة الخصوصية» inside the sentence. Each word is a link only
+/// when the config has its URL; without one it stays plain text. A page that
+/// cannot open shows a snackbar.
+class _TermsLine extends StatefulWidget {
+  const _TermsLine({required this.launcher});
+
+  final UrlLauncherService launcher;
+
+  @override
+  State<_TermsLine> createState() => _TermsLineState();
+}
+
+class _TermsLineState extends State<_TermsLine> {
+  final _termsTap = TapGestureRecognizer();
+  final _privacyTap = TapGestureRecognizer();
+
+  // Stand-ins for the two words: splitting the translated sentence on them
+  // keeps the translator's word order.
+  static const _termsSlot = '\u0001';
+  static const _privacySlot = '\u0002';
+  static final _slots = RegExp('[$_termsSlot$_privacySlot]');
+
+  @override
+  void dispose() {
+    _termsTap.dispose();
+    _privacyTap.dispose();
+    super.dispose();
+  }
+
+  Future<void> _open(String url) async {
+    final result = await widget.launcher.openWebPage(url);
+    if (result is ApiFailure && mounted) {
+      showHikaSnackbar(
+        context,
+        AppLocalizations.of(context).signupLinkOpenFailed,
+        tone: HikaSnackbarTone.error,
+      );
+    }
+  }
+
+  InlineSpan _word(String text, String? url, TapGestureRecognizer tap) {
+    if (url == null) return TextSpan(text: text);
+    return TextSpan(
+      text: text,
+      style: context.textStyles.captionSemibold.copyWith(
+        color: context.colors.primaryDeep,
+      ),
+      recognizer: tap..onTap = () => _open(url),
+    );
+  }
 
   @override
   Widget build(BuildContext context) {
     final l10n = AppLocalizations.of(context);
-    return Text(
-      l10n.signupTerms(l10n.signupTermsLink, l10n.signupPrivacyLink),
-      textAlign: TextAlign.center,
-      style: context.textStyles.caption.copyWith(
-        color: context.colors.textSecondary,
-      ),
+    return BlocSelector<
+      AppConfigBloc,
+      AppConfigState,
+      ({String? terms, String? privacy})
+    >(
+      selector: (state) => switch (state) {
+        AppConfigLoaded(:final config) => (
+          terms: config.termsUrl,
+          privacy: config.privacyUrl,
+        ),
+        _ => (terms: null, privacy: null),
+      },
+      builder: (context, urls) {
+        final spans = <InlineSpan>[];
+        l10n
+            .signupTerms(_termsSlot, _privacySlot)
+            .splitMapJoin(
+              _slots,
+              onMatch: (match) {
+                spans.add(
+                  match[0] == _termsSlot
+                      ? _word(l10n.signupTermsLink, urls.terms, _termsTap)
+                      : _word(
+                          l10n.signupPrivacyLink,
+                          urls.privacy,
+                          _privacyTap,
+                        ),
+                );
+                return '';
+              },
+              onNonMatch: (text) {
+                if (text.isNotEmpty) spans.add(TextSpan(text: text));
+                return '';
+              },
+            );
+        return Text.rich(
+          TextSpan(children: spans),
+          textAlign: TextAlign.center,
+          style: context.textStyles.caption.copyWith(
+            color: context.colors.textSecondary,
+          ),
+        );
+      },
     );
   }
 }
diff --git a/test/features/auth/presentation/pages/signup_page_test.dart b/test/features/auth/presentation/pages/signup_page_test.dart
index a970939..ea2e84a 100644
--- a/test/features/auth/presentation/pages/signup_page_test.dart
+++ b/test/features/auth/presentation/pages/signup_page_test.dart
@@ -5,10 +5,15 @@ import 'package:flutter/material.dart';
 import 'package:flutter_bloc/flutter_bloc.dart';
 import 'package:flutter_test/flutter_test.dart';
 import 'package:go_router/go_router.dart';
+import 'package:hika_app/core/error/failure.dart';
 import 'package:hika_app/core/l10n/generated/app_localizations.dart';
+import 'package:hika_app/core/launcher/url_launcher_service.dart';
+import 'package:hika_app/core/result/api_result.dart';
 import 'package:hika_app/core/router/app_routes.dart';
 import 'package:hika_app/core/theme/hika_theme.dart';
 import 'package:hika_app/core/widgets/hika_button.dart';
+import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
+import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
 import 'package:hika_app/features/auth/domain/signup/signup_rules.dart';
 import 'package:hika_app/features/auth/presentation/bloc/signup_bloc.dart';
 import 'package:hika_app/features/auth/presentation/pages/signup_page.dart';
@@ -17,6 +22,11 @@ import 'package:mocktail/mocktail.dart';
 class _MockSignupBloc extends MockBloc<SignupEvent, SignupState>
     implements SignupBloc {}
 
+class _MockAppConfigBloc extends MockBloc<AppConfigEvent, AppConfigState>
+    implements AppConfigBloc {}
+
+class _MockUrlLauncherService extends Mock implements UrlLauncherService {}
+
 const _hint = '8 أحرف على الأقل وإضافة رقم تجعلها أقوى';
 
 const _offline =
@@ -25,18 +35,72 @@ const _error =
     'تعذر إنشاء الحساب بسبب مشكلة من جهتنا غالبا تحل بإعادة المحاولة بعد دقيقة';
 const _success = 'حسابك جاهز تبدأ نقاطك مع أول طلب';
 const _loginLink = 'تسجيل الدخول';
+const _termsWord = 'الشروط';
+const _privacyWord = 'سياسة الخصوصية';
+const _linkFailed = 'تعذر فتح الصفحة';
+const _termsUrl = 'https://hika.example/terms';
+const _privacyUrl = 'https://hika.example/privacy';
+
+AppConfigLoaded _configWith({String? terms, String? privacy}) =>
+    AppConfigLoaded(
+      AppConfig(
+        minSupportedVersion: '1.0.0',
+        latestVersion: '1.0.0',
+        isUnderMaintenance: false,
+        termsUrl: terms,
+        privacyUrl: privacy,
+      ),
+    );
+
+/// The rich text line that holds the terms sentence.
+Finder get _termsLine => find.byWidgetPredicate(
+  (w) => w is RichText && w.text.toPlainText().contains(_privacyWord),
+);
+
+/// The span showing [word] inside the terms line.
+TextSpan _span(WidgetTester tester, String word) {
+  TextSpan? found;
+  tester.widget<RichText>(_termsLine).text.visitChildren((span) {
+    if (span is TextSpan && span.text == word) found = span;
+    return found == null;
+  });
+  return found!;
+}
+
+/// Scrolls the terms line into view, then taps [word] inside it.
+Future<void> _tapWord(WidgetTester tester, String word) async {
+  await tester.ensureVisible(_termsLine);
+  await tester.pumpAndSettle();
+  await tester.tapOnText(find.textRange.ofSubstring(word));
+  await tester.pumpAndSettle();
+}
 
 /// Signup page at `/register`, with stub home and login pages to land on.
-Future<void> _pump(WidgetTester tester, SignupBloc bloc) {
+/// Config defaults to not loaded (no terms / privacy links).
+Future<void> _pump(
+  WidgetTester tester,
+  SignupBloc bloc, {
+  AppConfigState configState = const AppConfigInitial(),
+  UrlLauncherService? launcher,
+}) {
+  final configBloc = _MockAppConfigBloc();
+  whenListen(
+    configBloc,
+    const Stream<AppConfigState>.empty(),
+    initialState: configState,
+  );
   final router = GoRouter(
     initialLocation: AppRoutes.register,
     routes: [
       GoRoute(
         path: AppRoutes.register,
         name: AppRoutes.registerName,
-        builder: (context, state) => BlocProvider<SignupBloc>.value(
-          value: bloc,
-          child: const SignupPage(),
+        builder: (context, state) => MultiBlocProvider(
+          providers: [
+            BlocProvider<AppConfigBloc>.value(value: configBloc),
+            BlocProvider<SignupBloc>.value(value: bloc),
+          ],
+          child: SignupPage(launcher: launcher ?? _MockUrlLauncherService()),
         ),
       ),
       GoRoute(
@@ -507,4 +571,109 @@ void main() {
       expect(find.text(_success), findsOneWidget);
     });
   });
+
+  group('SignupPage terms links', () {
+    late _MockUrlLauncherService launcher;
+
+    setUp(() {
+      launcher = _MockUrlLauncherService();
+      when(() => launcher.openWebPage(any()))
+          .thenAnswer((_) async => const ApiSuccess(null));
+    });
+
+    testWidgets('should show no link when the config is not loaded', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await _pump(tester, bloc, launcher: launcher);
+
+      // Assert
+      expect(_span(tester, _termsWord).recognizer, isNull);
+      expect(_span(tester, _privacyWord).recognizer, isNull);
+    });
+
+    testWidgets('should show no link when both URLs are null', (tester) async {
+      // Arrange + Act
+      await _pump(tester, bloc, configState: _configWith(), launcher: launcher);
+
+      // Assert
+      expect(_span(tester, _termsWord).recognizer, isNull);
+      expect(_span(tester, _privacyWord).recognizer, isNull);
+    });
+
+    testWidgets('should link only terms when only termsUrl is set', (
+      tester,
+    ) async {
+      // Arrange + Act
+      await _pump(
+        tester,
+        bloc,
+        configState: _configWith(terms: _termsUrl),
+        launcher: launcher,
+      );
+
+      // Assert
+      expect(_span(tester, _termsWord).recognizer, isNotNull);
+      expect(_span(tester, _privacyWord).recognizer, isNull);
+    });
+
+    testWidgets('should open termsUrl when the terms word is tapped', (
+      tester,
+    ) async {
+      // Arrange
+      await _pump(
+        tester,
+        bloc,
+        configState: _configWith(terms: _termsUrl, privacy: _privacyUrl),
+        launcher: launcher,
+      );
+
+      // Act
+      await _tapWord(tester, _termsWord);
+
+      // Assert
+      verify(() => launcher.openWebPage(_termsUrl)).called(1);
+      verifyNoMoreInteractions(launcher);
+      expect(find.text(_linkFailed), findsNothing);
+    });
+
+    testWidgets('should open privacyUrl when the privacy words are tapped', (
+      tester,
+    ) async {
+      // Arrange
+      await _pump(
+        tester,
+        bloc,
+        configState: _configWith(terms: _termsUrl, privacy: _privacyUrl),
+        launcher: launcher,
+      );
+
+      // Act
+      await _tapWord(tester, _privacyWord);
+
+      // Assert
+      verify(() => launcher.openWebPage(_privacyUrl)).called(1);
+      verifyNoMoreInteractions(launcher);
+    });
+
+    testWidgets('should show the error snackbar when the page cannot open', (
+      tester,
+    ) async {
+      // Arrange
+      when(() => launcher.openWebPage(any()))
+          .thenAnswer((_) async => const ApiFailure(LaunchFailure()));
+      await _pump(
+        tester,
+        bloc,
+        configState: _configWith(terms: _termsUrl),
+        launcher: launcher,
+      );
+
+      // Act
+      await _tapWord(tester, _termsWord);
+
+      // Assert
+      expect(find.text(_linkFailed), findsOneWidget);
+    });
+  });
 }
````
