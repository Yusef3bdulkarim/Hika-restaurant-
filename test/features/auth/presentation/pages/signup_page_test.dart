import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/launcher/url_launcher_service.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/core/widgets/hika_text_field.dart';
import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
import 'package:hika_app/features/auth/domain/signup/signup_rules.dart';
import 'package:hika_app/features/auth/presentation/bloc/signup_bloc.dart';
import 'package:hika_app/features/auth/presentation/pages/signup_page.dart';
import 'package:mocktail/mocktail.dart';

class _MockSignupBloc extends MockBloc<SignupEvent, SignupState>
    implements SignupBloc {}

class _MockAppConfigBloc extends MockBloc<AppConfigEvent, AppConfigState>
    implements AppConfigBloc {}

class _MockUrlLauncherService extends Mock implements UrlLauncherService {}

const _hint = '8 أحرف على الأقل وإضافة رقم تجعلها أقوى';

const _offline =
    'لا يوجد اتصال بالإنترنت إنشاء الحساب يحتاج إلى اتصال وستبقى البيانات المكتوبة كما هي';
const _error =
    'تعذر إنشاء الحساب بسبب مشكلة من جهتنا غالبا تحل بإعادة المحاولة بعد دقيقة';
const _success = 'حسابك جاهز تبدأ نقاطك مع أول طلب';
const _emailExists = 'يوجد حساب بهذا البريد الإلكتروني';
const _loginLink = 'تسجيل الدخول';
const _termsWord = 'الشروط';
const _privacyWord = 'سياسة الخصوصية';
const _linkFailed = 'تعذر فتح الصفحة';
const _termsUrl = 'https://hika.example/terms';
const _privacyUrl = 'https://hika.example/privacy';

AppConfigLoaded _configWith({String? terms, String? privacy}) =>
    AppConfigLoaded(
      AppConfig(
        minSupportedVersion: '1.0.0',
        latestVersion: '1.0.0',
        isUnderMaintenance: false,
        termsUrl: terms,
        privacyUrl: privacy,
      ),
    );

/// The rich text line that holds the terms sentence.
Finder get _termsLine => find.byWidgetPredicate(
  (w) => w is RichText && w.text.toPlainText().contains(_privacyWord),
);

/// The span showing [word] inside the terms line.
TextSpan _span(WidgetTester tester, String word) {
  TextSpan? found;
  tester.widget<RichText>(_termsLine).text.visitChildren((span) {
    if (span is TextSpan && span.text == word) found = span;
    return found == null;
  });
  return found!;
}

/// Scrolls the terms line into view, then taps [word] inside it.
Future<void> _tapWord(WidgetTester tester, String word) async {
  await tester.ensureVisible(_termsLine);
  await tester.pumpAndSettle();
  await tester.tapOnText(find.textRange.ofSubstring(word));
  await tester.pumpAndSettle();
}

/// Signup page at `/register`, with a stub home page to land on.
/// Config defaults to not loaded (no terms / privacy links).
Future<void> _pump(
  WidgetTester tester,
  SignupBloc bloc, {
  AppConfigState configState = const AppConfigInitial(),
  UrlLauncherService? launcher,
}) {
  final configBloc = _MockAppConfigBloc();
  whenListen(
    configBloc,
    const Stream<AppConfigState>.empty(),
    initialState: configState,
  );
  final router = GoRouter(
    initialLocation: AppRoutes.register,
    routes: [
      GoRoute(
        path: AppRoutes.register,
        name: AppRoutes.registerName,
        builder: (context, state) => MultiBlocProvider(
          providers: [
            BlocProvider<AppConfigBloc>.value(value: configBloc),
            BlocProvider<SignupBloc>.value(value: bloc),
          ],
          child: SignupPage(launcher: launcher ?? _MockUrlLauncherService()),
        ),
      ),
      GoRoute(
        path: AppRoutes.home,
        name: AppRoutes.homeName,
        builder: (context, state) => const Scaffold(key: Key('home')),
      ),
    ],
  );
  addTearDown(router.dispose);
  return tester.pumpWidget(
    MaterialApp.router(
      theme: HikaTheme.light(),
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
    ),
  );
}

HikaButton _button(WidgetTester tester) =>
    tester.widget<HikaButton>(find.byType(HikaButton));

bool _anyFieldFocused(WidgetTester tester) => tester
    .widgetList<EditableText>(find.byType(EditableText))
    .any((e) => e.focusNode.hasFocus);

/// The five inputs follow [SignupField] order: first name, last name, email,
/// phone, password.
Finder _input(SignupField field) => find.byType(TextField).at(field.index);

/// The [HikaTextField] of a name part: first name is the first one.
Finder _nameField(SignupField part) =>
    find.byType(HikaTextField).at(part == SignupField.firstName ? 0 : 1);

const _firstTooShort = 'الاسم الأول قصير جدا';
const _lastTooShort = 'الاسم الأخير قصير جدا';

VoidCallback? _onSubmit(WidgetTester tester) => _button(tester).onPressed;

Future<void> _fillAll(WidgetTester tester) async {
  await tester.enterText(_input(SignupField.firstName), ' أحمد ');
  await tester.enterText(_input(SignupField.lastName), 'علي ');
  await tester.enterText(_input(SignupField.email), 'A@B.com ');
  await tester.enterText(_input(SignupField.phone), '٠١٠ 12345678');
  await tester.enterText(_input(SignupField.password), 'secret12');
  await tester.pump();
}

void main() {
  late _MockSignupBloc bloc;

  setUpAll(() {
    registerFallbackValue(const SignupFieldEdited(SignupField.firstName));
  });

  setUp(() {
    bloc = _MockSignupBloc();
    when(() => bloc.state).thenReturn(const SignupState());
  });

  group('SignupPage', () {
    for (final empty in SignupField.values) {
      testWidgets('should disable the button when ${empty.name} is empty', (
        tester,
      ) async {
        // Arrange
        await _pump(tester, bloc);
        await _fillAll(tester);

        // Act: four of five filled
        await tester.enterText(_input(empty), '');
        await tester.pump();

        // Assert
        expect(_onSubmit(tester), isNull);
      });
    }

    testWidgets('should enable the button when all five fields have text', (
      tester,
    ) async {
      // Arrange
      await _pump(tester, bloc);

      // Act
      await _fillAll(tester);

      // Assert
      expect(_onSubmit(tester), isNotNull);
    });

    testWidgets('should send the raw input when the button is tapped', (
      tester,
    ) async {
      // Arrange
      await _pump(tester, bloc);
      await _fillAll(tester);

      // Act
      await tester.tap(find.byType(HikaButton));
      await tester.pump();

      // Assert
      verify(
        () => bloc.add(
          const SignupSubmitted((
            firstName: ' أحمد ',
            lastName: 'علي ',
            email: 'A@B.com ',
            phone: '٠١٠ 12345678',
            password: 'secret12',
          )),
        ),
      ).called(1);
    });

    for (final field in [
      SignupField.firstName,
      SignupField.lastName,
      SignupField.email,
      SignupField.phone,
    ]) {
      testWidgets('should send field edited only for ${field.name} when '
          'typing in it', (tester) async {
        // Arrange
        await _pump(tester, bloc);

        // Act
        await tester.enterText(_input(field), 'x');

        // Assert
        expect(verify(() => bloc.add(captureAny())).captured, [
          SignupFieldEdited(field),
        ]);
      });
    }

    testWidgets(
      'should send field edited and password changed when typing the password',
      (tester) async {
        // Arrange
        await _pump(tester, bloc);

        // Act
        await tester.enterText(_input(SignupField.password), 'abc');

        // Assert
        verifyInOrder([
          () => bloc.add(const SignupFieldEdited(SignupField.password)),
          () => bloc.add(const SignupPasswordChanged('abc')),
        ]);
      },
    );

    const errorTexts = [
      (SignupField.firstName, SignupFieldError.tooShort, _firstTooShort),
      (SignupField.firstName, SignupFieldError.invalid, 'الاسم الأول غير صالح'),
      (SignupField.firstName, SignupFieldError.exists, 'الاسم الأول غير صالح'),
      (SignupField.lastName, SignupFieldError.tooShort, _lastTooShort),
      (SignupField.lastName, SignupFieldError.invalid, 'الاسم الأخير غير صالح'),
      (SignupField.lastName, SignupFieldError.exists, 'الاسم الأخير غير صالح'),
      (
        SignupField.email,
        SignupFieldError.invalid,
        'صيغة البريد الإلكتروني غير صحيحة',
      ),
      (
        SignupField.email,
        SignupFieldError.exists,
        'يوجد حساب بهذا البريد الإلكتروني',
      ),
      (
        SignupField.phone,
        SignupFieldError.invalid,
        'يجب أن يتكون رقم الهاتف من 11 رقما ويبدأ بـ 01',
      ),
      (SignupField.phone, SignupFieldError.exists, 'يوجد حساب بهذا الرقم'),
      (
        SignupField.password,
        SignupFieldError.tooShort,
        'يجب ألا تقل كلمة المرور عن 8 أحرف',
      ),
      (SignupField.password, SignupFieldError.invalid, 'كلمة المرور طويلة جدا'),
    ];
    for (final (field, error, text) in errorTexts) {
      testWidgets('should show "$text" when ${field.name} has ${error.name}', (
        tester,
      ) async {
        // Arrange
        when(() => bloc.state)
            .thenReturn(SignupState(fieldErrors: {field: error}));

        // Act
        await _pump(tester, bloc);

        // Assert
        expect(find.text(text), findsOneWidget);
      });
    }

    testWidgets('should put the first name on the right in RTL', (
      tester,
    ) async {
      // Arrange + Act
      await _pump(tester, bloc);

      // Assert
      final first = tester.getCenter(_input(SignupField.firstName));
      final last = tester.getCenter(_input(SignupField.lastName));
      expect(first.dx, greaterThan(last.dx));
      expect(first.dy, last.dy);
    });

    testWidgets('should show each name error under its own field', (
      tester,
    ) async {
      // Arrange
      when(() => bloc.state).thenReturn(
        const SignupState(
          fieldErrors: {
            SignupField.firstName: SignupFieldError.tooShort,
            SignupField.lastName: SignupFieldError.tooShort,
          },
        ),
      );

      // Act
      await _pump(tester, bloc);

      // Assert
      for (final (part, text) in [
        (SignupField.firstName, _firstTooShort),
        (SignupField.lastName, _lastTooShort),
      ]) {
        expect(
          find.descendant(of: _nameField(part), matching: find.text(text)),
          findsOneWidget,
        );
      }
    });

    testWidgets('should show an error when the state emits it later', (
      tester,
    ) async {
      // Arrange
      whenListen(
        bloc,
        Stream.value(
          const SignupState(
            fieldErrors: {SignupField.email: SignupFieldError.exists},
          ),
        ),
        initialState: const SignupState(),
      );
      await _pump(tester, bloc);

      // Act
      await tester.pump();

      // Assert
      expect(find.text('يوجد حساب بهذا البريد الإلكتروني'), findsOneWidget);
    });

    testWidgets('should show both messages when the email and phone exist', (
      tester,
    ) async {
      // Arrange
      when(() => bloc.state).thenReturn(
        const SignupState(
          fieldErrors: {
            SignupField.email: SignupFieldError.exists,
            SignupField.phone: SignupFieldError.exists,
          },
        ),
      );

      // Act
      await _pump(tester, bloc);

      // Assert
      expect(find.text(_emailExists), findsOneWidget);
      expect(find.text('يوجد حساب بهذا الرقم'), findsOneWidget);
    });

    testWidgets('should show the hint when the password has no error', (
      tester,
    ) async {
      // Arrange + Act
      await _pump(tester, bloc);

      // Assert
      expect(find.text(_hint), findsOneWidget);
    });

    testWidgets('should hide the hint when the password has an error', (
      tester,
    ) async {
      // Arrange
      when(() => bloc.state).thenReturn(
        const SignupState(
          fieldErrors: {SignupField.password: SignupFieldError.tooShort},
        ),
      );

      // Act
      await _pump(tester, bloc);

      // Assert
      expect(find.text(_hint), findsNothing);
    });

    testWidgets('should show the strength from the state in the meter', (
      tester,
    ) async {
      // Arrange
      when(() => bloc.state)
          .thenReturn(const SignupState(strength: PasswordStrength.medium));

      // Act
      await _pump(tester, bloc);

      // Assert
      expect(find.text('متوسط'), findsOneWidget);
    });

    testWidgets(
      'should not overflow when 360 wide with 130 % font and all errors',
      (tester) async {
        // Arrange
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        when(() => bloc.state).thenReturn(
          const SignupState(
            fieldErrors: {
              SignupField.firstName: SignupFieldError.tooShort,
              SignupField.lastName: SignupFieldError.invalid,
              SignupField.email: SignupFieldError.exists,
              SignupField.phone: SignupFieldError.invalid,
              SignupField.password: SignupFieldError.tooShort,
            },
            strength: PasswordStrength.weak,
          ),
        );

        // Act
        await _pump(tester, bloc);

        // Assert
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('SignupPage states', () {
    testWidgets('should show the spinner when loading', (tester) async {
      // Arrange
      when(() => bloc.state)
          .thenReturn(const SignupState(status: SignupStatus.loading));

      // Act
      await _pump(tester, bloc);

      // Assert
      expect(_button(tester).isLoading, isTrue);
    });

    testWidgets('should not focus a field when tapped while loading', (
      tester,
    ) async {
      // Arrange
      when(() => bloc.state)
          .thenReturn(const SignupState(status: SignupStatus.loading));
      await _pump(tester, bloc);

      // Act
      await tester.tap(_input(SignupField.firstName), warnIfMissed: false);
      await tester.pump();

      // Assert
      expect(_anyFieldFocused(tester), isFalse);
    });

    testWidgets('should close the keyboard when the button is tapped', (
      tester,
    ) async {
      // Arrange
      await _pump(tester, bloc);
      await _fillAll(tester);
      expect(_anyFieldFocused(tester), isTrue);

      // Act
      await tester.tap(find.byType(HikaButton));
      await tester.pump();

      // Assert
      expect(_anyFieldFocused(tester), isFalse);
    });

    testWidgets('should show no alert when idle', (tester) async {
      // Arrange + Act
      await _pump(tester, bloc);

      // Assert
      expect(find.text(_offline), findsNothing);
      expect(find.text(_error), findsNothing);
    });

    testWidgets('should show the offline alert when offline', (tester) async {
      // Arrange
      when(() => bloc.state)
          .thenReturn(const SignupState(status: SignupStatus.offline));

      // Act
      await _pump(tester, bloc);

      // Assert
      expect(find.text(_offline), findsOneWidget);
      expect(find.text(_error), findsNothing);
    });

    testWidgets('should show the error alert when the status is error', (
      tester,
    ) async {
      // Arrange
      when(() => bloc.state)
          .thenReturn(const SignupState(status: SignupStatus.error));

      // Act
      await _pump(tester, bloc);

      // Assert
      expect(find.text(_error), findsOneWidget);
      expect(find.text(_offline), findsNothing);
    });

    testWidgets('should send the same input again when retried after offline', (
      tester,
    ) async {
      // Arrange
      final states = StreamController<SignupState>();
      addTearDown(states.close);
      whenListen(bloc, states.stream, initialState: const SignupState());
      await _pump(tester, bloc);
      await _fillAll(tester);
      await tester.tap(find.byType(HikaButton));
      states.add(const SignupState(status: SignupStatus.offline));
      await tester.pump();

      // Act: the alert pushed the button down
      await tester.ensureVisible(find.byType(HikaButton));
      await tester.tap(find.byType(HikaButton));
      await tester.pump();

      // Assert
      verify(
        () => bloc.add(
          const SignupSubmitted((
            firstName: ' أحمد ',
            lastName: 'علي ',
            email: 'A@B.com ',
            phone: '٠١٠ 12345678',
            password: 'secret12',
          )),
        ),
      ).called(2);
    });

    testWidgets('should show the message without a login link when the '
        'email exists', (tester) async {
      // Arrange
      when(() => bloc.state).thenReturn(
        const SignupState(
          fieldErrors: {SignupField.email: SignupFieldError.exists},
        ),
      );

      // Act
      await _pump(tester, bloc);

      // Assert
      expect(find.text(_emailExists), findsOneWidget);
      expect(find.text(_loginLink), findsNothing);
    });

    testWidgets('should go home with the snackbar when signup succeeds', (
      tester,
    ) async {
      // Arrange
      whenListen(
        bloc,
        Stream.value(const SignupState(status: SignupStatus.success)),
        initialState: const SignupState(status: SignupStatus.loading),
      );
      await _pump(tester, bloc);

      // Act
      await tester.pumpAndSettle();

      // Assert
      expect(find.byKey(const Key('home')), findsOneWidget);
      expect(find.byType(SignupPage), findsNothing);
      expect(find.text(_success), findsOneWidget);
    });
  });

  group('SignupPage terms links', () {
    late _MockUrlLauncherService launcher;

    setUp(() {
      launcher = _MockUrlLauncherService();
      when(() => launcher.openWebPage(any()))
          .thenAnswer((_) async => const ApiSuccess(null));
    });

    testWidgets('should show no link when the config is not loaded', (
      tester,
    ) async {
      // Arrange + Act
      await _pump(tester, bloc, launcher: launcher);

      // Assert
      expect(_span(tester, _termsWord).recognizer, isNull);
      expect(_span(tester, _privacyWord).recognizer, isNull);
    });

    testWidgets('should show no link when both URLs are null', (tester) async {
      // Arrange + Act
      await _pump(tester, bloc, configState: _configWith(), launcher: launcher);

      // Assert
      expect(_span(tester, _termsWord).recognizer, isNull);
      expect(_span(tester, _privacyWord).recognizer, isNull);
    });

    testWidgets('should link only terms when only termsUrl is set', (
      tester,
    ) async {
      // Arrange + Act
      await _pump(
        tester,
        bloc,
        configState: _configWith(terms: _termsUrl),
        launcher: launcher,
      );

      // Assert
      expect(_span(tester, _termsWord).recognizer, isNotNull);
      expect(_span(tester, _privacyWord).recognizer, isNull);
    });

    testWidgets('should open termsUrl when the terms word is tapped', (
      tester,
    ) async {
      // Arrange
      await _pump(
        tester,
        bloc,
        configState: _configWith(terms: _termsUrl, privacy: _privacyUrl),
        launcher: launcher,
      );

      // Act
      await _tapWord(tester, _termsWord);

      // Assert
      verify(() => launcher.openWebPage(_termsUrl)).called(1);
      verifyNoMoreInteractions(launcher);
      expect(find.text(_linkFailed), findsNothing);
    });

    testWidgets('should open privacyUrl when the privacy words are tapped', (
      tester,
    ) async {
      // Arrange
      await _pump(
        tester,
        bloc,
        configState: _configWith(terms: _termsUrl, privacy: _privacyUrl),
        launcher: launcher,
      );

      // Act
      await _tapWord(tester, _privacyWord);

      // Assert
      verify(() => launcher.openWebPage(_privacyUrl)).called(1);
      verifyNoMoreInteractions(launcher);
    });

    testWidgets('should show the error snackbar when the page cannot open', (
      tester,
    ) async {
      // Arrange
      when(() => launcher.openWebPage(any()))
          .thenAnswer((_) async => const ApiFailure(LaunchFailure()));
      await _pump(
        tester,
        bloc,
        configState: _configWith(terms: _termsUrl),
        launcher: launcher,
      );

      // Act
      await _tapWord(tester, _termsWord);

      // Assert
      expect(find.text(_linkFailed), findsOneWidget);
    });
  });
}
