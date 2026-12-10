import 'dart:async';
import 'dart:ui' show SemanticsValidationResult;

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/core/widgets/hika_spinner.dart';
import 'package:hika_app/core/widgets/inline_alert.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:hika_app/features/auth/presentation/bloc/phone_bloc.dart';
import 'package:hika_app/features/auth/presentation/pages/phone_page.dart';
import 'package:hika_app/features/auth/presentation/widgets/auth_dark_frame.dart';
import 'package:mocktail/mocktail.dart';

class _MockPhoneBloc extends MockBloc<PhoneEvent, PhoneState>
    implements PhoneBloc {}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

const _title = 'رقم موبايلك';
const _back = 'رجوع';
const _invalid = 'الرقم لازم يبدأ بـ 01 ويكون 11 رقم';
const _taken = 'الرقم ده مسجل بحساب تاني';
const _offline = 'مفيش انترنت جرب تاني';
const _error = 'حصلت مشكلة جرب تاني';
const _done = 'حسابك جاهز تبدأ نقاطك مع أول طلب';
const _phone = '01012345678';
const _openKey = Key('open-phone');
const _homeKey = Key('home');

/// A [PhoneBloc] that starts idle, then emits what [states] sends.
_MockPhoneBloc _phoneBloc([Stream<PhoneState> states = const Stream.empty()]) {
  final bloc = _MockPhoneBloc();
  whenListen(bloc, states, initialState: const PhoneIdle());
  return bloc;
}

_MockAuthBloc _authBloc() {
  final bloc = _MockAuthBloc();
  whenListen(
    bloc,
    const Stream<AuthState>.empty(),
    initialState: const AuthUnknown(),
  );
  return bloc;
}

/// A source of [PhoneBloc] states, closed after the test.
StreamController<PhoneState> _states() {
  final controller = StreamController<PhoneState>();
  addTearDown(controller.close);
  return controller;
}

Widget _providers({
  required PhoneBloc phoneBloc,
  required AuthBloc authBloc,
  required Widget child,
}) {
  return MultiBlocProvider(
    providers: [
      BlocProvider<AuthBloc>.value(value: authBloc),
      BlocProvider<PhoneBloc>.value(value: phoneBloc),
    ],
    child: child,
  );
}

/// Pumps a host page with a button that pushes [PhonePage]; the popped
/// value lands in the returned list.
Future<List<bool?>> _pump(
  WidgetTester tester, {
  PhoneBloc? phoneBloc,
  AuthBloc? authBloc,
  double textScale = 1,
}) async {
  final results = <bool?>[];
  await tester.pumpWidget(
    _providers(
      phoneBloc: phoneBloc ?? _phoneBloc(),
      authBloc: authBloc ?? _authBloc(),
      child: MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: HikaTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                key: _openKey,
                onPressed: () async => results.add(
                  await Navigator.of(context).push<bool>(
                    MaterialPageRoute(builder: (_) => const PhonePage()),
                  ),
                ),
                child: const SizedBox.square(dimension: 48),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.byKey(_openKey));
  await tester.pumpAndSettle();
  return results;
}

/// Pumps [PhonePage] as the only route of a [GoRouter] (opened from the
/// splash): no route below.
Future<void> _pumpAlone(WidgetTester tester, PhoneBloc phoneBloc) async {
  final router = GoRouter(
    initialLocation: '/phone',
    routes: [
      GoRoute(
        path: AppRoutes.home,
        builder: (_, _) => const SizedBox(key: _homeKey),
      ),
      GoRoute(path: '/phone', builder: (_, _) => const PhonePage()),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    _providers(
      phoneBloc: phoneBloc,
      authBloc: _authBloc(),
      child: MaterialApp.router(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: HikaTheme.light(),
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Emits [state]: the first pump delivers it, the second rebuilds. No
/// settle: a spinner never stops.
Future<void> _emit(
  WidgetTester tester,
  StreamController<PhoneState> states,
  PhoneState state,
) async {
  states.add(state);
  await tester.pump();
  await tester.pump();
}

void _setScreen(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

HikaButton _saveButton(WidgetTester tester) =>
    tester.widget<HikaButton>(find.byType(HikaButton));

AuthDarkIconButton _backButton(WidgetTester tester) =>
    tester.widget<AuthDarkIconButton>(find.byType(AuthDarkIconButton));

TextField _field(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField));

SemanticsValidationResult _fieldValidation(WidgetTester tester) => tester
    .getSemantics(find.byType(TextField))
    .getSemanticsData()
    .validationResult;

void main() {
  setUpAll(() {
    registerFallbackValue(const PhoneEdited());
    registerFallbackValue(const AuthStarted());
  });

  group('PhonePage', () {
    testWidgets('should show the title when opened', (tester) async {
      // Act
      await _pump(tester);

      // Assert
      expect(find.text(_title), findsOneWidget);
    });

    testWidgets('should show no alert when idle', (tester) async {
      // Act
      await _pump(tester);

      // Assert
      expect(find.byType(InlineAlert), findsNothing);
    });
  });

  group('PhonePage save button', () {
    testWidgets('should be off when the field is empty', (tester) async {
      // Act
      await _pump(tester);

      // Assert
      expect(_saveButton(tester).onPressed, isNull);
    });

    testWidgets('should be on when the field has text', (tester) async {
      // Arrange
      await _pump(tester);

      // Act
      await tester.enterText(find.byType(TextField), '0');
      await tester.pump();

      // Assert
      expect(_saveButton(tester).onPressed, isNotNull);
    });

    testWidgets('should send PhoneSubmitted with the text when tapped', (
      tester,
    ) async {
      // Arrange
      final bloc = _phoneBloc();
      await _pump(tester, phoneBloc: bloc);
      await tester.enterText(find.byType(TextField), _phone);
      await tester.pump();

      // Act
      await tester.tap(find.byType(HikaButton));
      await tester.pump();

      // Assert
      verify(() => bloc.add(const PhoneSubmitted(_phone))).called(1);
    });

    testWidgets('should show a spinner when saving', (tester) async {
      // Arrange
      final states = _states();
      await _pump(tester, phoneBloc: _phoneBloc(states.stream));

      // Act
      await _emit(tester, states, const PhoneSaving());

      // Assert
      expect(_saveButton(tester).isLoading, isTrue);
    });

    testWidgets('should be off when signing out with text in the field', (
      tester,
    ) async {
      // Arrange
      final states = _states();
      await _pump(tester, phoneBloc: _phoneBloc(states.stream));
      await tester.enterText(find.byType(TextField), _phone);
      await tester.pump();

      // Act
      await _emit(tester, states, const PhoneSigningOut());

      // Assert
      expect(_saveButton(tester).onPressed, isNull);
    });
  });

  group('PhonePage field', () {
    testWidgets('should send PhoneEdited when the text changes', (
      tester,
    ) async {
      // Arrange
      final bloc = _phoneBloc();
      await _pump(tester, phoneBloc: bloc);

      // Act
      await tester.enterText(find.byType(TextField), '01');
      await tester.pump();

      // Assert
      verify(() => bloc.add(const PhoneEdited())).called(1);
    });

    testWidgets('should send PhoneSubmitted when keyboard done is pressed', (
      tester,
    ) async {
      // Arrange
      final bloc = _phoneBloc();
      await _pump(tester, phoneBloc: bloc);
      await tester.enterText(find.byType(TextField), _phone);

      // Act
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();

      // Assert
      verify(() => bloc.add(const PhoneSubmitted(_phone))).called(1);
    });

    testWidgets('should not submit when keyboard done is pressed while empty', (
      tester,
    ) async {
      // Arrange
      final bloc = _phoneBloc();
      await _pump(tester, phoneBloc: bloc);
      await tester.showKeyboard(find.byType(TextField));

      // Act
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();

      // Assert
      verifyNever(() => bloc.add(any(that: isA<PhoneSubmitted>())));
    });

    testWidgets('should drop letters when text is entered', (tester) async {
      // Arrange
      await _pump(tester);

      // Act
      await tester.enterText(find.byType(TextField), '01a2');
      await tester.pump();

      // Assert
      expect(_field(tester).controller!.text, '012');
    });

    testWidgets('should be read-only when saving', (tester) async {
      // Arrange
      final states = _states();
      await _pump(tester, phoneBloc: _phoneBloc(states.stream));

      // Act
      await _emit(tester, states, const PhoneSaving());

      // Assert
      expect(_field(tester).readOnly, isTrue);
    });

    testWidgets('should be read-only when signing out', (tester) async {
      // Arrange
      final states = _states();
      await _pump(tester, phoneBloc: _phoneBloc(states.stream));

      // Act
      await _emit(tester, states, const PhoneSigningOut());

      // Assert
      expect(_field(tester).readOnly, isTrue);
    });

    testWidgets(
      'should not submit when keyboard done is pressed while saving',
      (tester) async {
        // Arrange
        final states = _states();
        final bloc = _phoneBloc(states.stream);
        await _pump(tester, phoneBloc: bloc);
        await tester.enterText(find.byType(TextField), _phone);
        await _emit(tester, states, const PhoneSaving());

        // Act
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();

        // Assert
        verifyNever(() => bloc.add(any(that: isA<PhoneSubmitted>())));
      },
    );
  });

  group('PhonePage alert', () {
    const cases = [
      (PhoneError.invalid, _invalid, InlineAlertTone.error, true),
      (PhoneError.taken, _taken, InlineAlertTone.error, true),
      (PhoneError.offline, _offline, InlineAlertTone.warning, false),
      (PhoneError.error, _error, InlineAlertTone.error, false),
    ];
    const messages = [_invalid, _taken, _offline, _error];

    for (final (error, message, tone, fieldInvalid) in cases) {
      testWidgets('should show the ${error.name} message when it fails with '
          '${error.name}', (tester) async {
        // Arrange
        final states = _states();
        await _pump(tester, phoneBloc: _phoneBloc(states.stream));

        // Act
        await _emit(tester, states, PhoneFailed(error));

        // Assert
        expect(find.text(message), findsOneWidget);
        for (final other in messages.where((m) => m != message)) {
          expect(find.text(other), findsNothing);
        }
        expect(tester.widget<InlineAlert>(find.byType(InlineAlert)).tone, tone);
      });

      testWidgets('should mark the field ${fieldInvalid ? '' : 'not '}invalid '
          'when it fails with ${error.name}', (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();
        final states = _states();
        await _pump(tester, phoneBloc: _phoneBloc(states.stream));

        // Act
        await _emit(tester, states, PhoneFailed(error));

        // Assert
        expect(
          _fieldValidation(tester),
          fieldInvalid
              ? SemanticsValidationResult.invalid
              : SemanticsValidationResult.none,
        );
        semantics.dispose();
      });
    }

    testWidgets('should hide the alert when the state goes back to idle', (
      tester,
    ) async {
      // Arrange
      final states = _states();
      await _pump(tester, phoneBloc: _phoneBloc(states.stream));
      await _emit(tester, states, const PhoneFailed(PhoneError.taken));

      // Act
      await _emit(tester, states, const PhoneIdle());

      // Assert
      expect(find.byType(InlineAlert), findsNothing);
    });
  });

  group('PhonePage back', () {
    testWidgets('should send PhoneBackPressed when back is tapped', (
      tester,
    ) async {
      // Arrange
      final bloc = _phoneBloc();
      await _pump(tester, phoneBloc: bloc);

      // Act
      await tester.tap(find.bySemanticsLabel(_back));
      await tester.pump();

      // Assert
      verify(() => bloc.add(const PhoneBackPressed())).called(1);
    });

    testWidgets('should send PhoneBackPressed and stay when system back is '
        'used', (tester) async {
      // Arrange
      final bloc = _phoneBloc();
      final results = await _pump(tester, phoneBloc: bloc);

      // Act
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Assert
      verify(() => bloc.add(const PhoneBackPressed())).called(1);
      expect(find.byType(PhonePage), findsOneWidget);
      expect(results, isEmpty);
    });

    testWidgets('should ignore back taps when saving', (tester) async {
      // Arrange
      final states = _states();
      final bloc = _phoneBloc(states.stream);
      await _pump(tester, phoneBloc: bloc);
      await _emit(tester, states, const PhoneSaving());

      // Act
      await tester.tap(find.bySemanticsLabel(_back));
      await tester.pump();

      // Assert
      expect(_backButton(tester).onTap, isNull);
      verifyNever(() => bloc.add(const PhoneBackPressed()));
    });

    testWidgets('should stay without an event when system back is used while '
        'saving', (tester) async {
      // Arrange
      final states = _states();
      final bloc = _phoneBloc(states.stream);
      final results = await _pump(tester, phoneBloc: bloc);
      await _emit(tester, states, const PhoneSaving());

      // Act
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(seconds: 1));

      // Assert
      verifyNever(() => bloc.add(const PhoneBackPressed()));
      expect(find.byType(PhonePage), findsOneWidget);
      expect(results, isEmpty);
    });

    testWidgets('should show a spinner on back when signing out', (
      tester,
    ) async {
      // Arrange
      final states = _states();
      await _pump(tester, phoneBloc: _phoneBloc(states.stream));

      // Act
      await _emit(tester, states, const PhoneSigningOut());

      // Assert
      expect(_backButton(tester).busy, isTrue);
      expect(
        find.descendant(
          of: find.byType(AuthDarkIconButton),
          matching: find.byType(HikaSpinner),
        ),
        findsOneWidget,
      );
    });

    testWidgets('should ignore back taps when signing out', (tester) async {
      // Arrange
      final states = _states();
      final bloc = _phoneBloc(states.stream);
      await _pump(tester, phoneBloc: bloc);
      await _emit(tester, states, const PhoneSigningOut());

      // Act
      await tester.tap(find.bySemanticsLabel(_back));
      await tester.pump();

      // Assert
      verifyNever(() => bloc.add(const PhoneBackPressed()));
    });

    testWidgets('should stay without an event when system back is used while '
        'signing out', (tester) async {
      // Arrange
      final states = _states();
      final bloc = _phoneBloc(states.stream);
      final results = await _pump(tester, phoneBloc: bloc);
      await _emit(tester, states, const PhoneSigningOut());

      // Act
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(seconds: 1));

      // Assert
      verifyNever(() => bloc.add(const PhoneBackPressed()));
      expect(find.byType(PhonePage), findsOneWidget);
      expect(results, isEmpty);
    });
  });

  group('PhonePage leave', () {
    testWidgets('should send AuthProfileCompleted when saved', (tester) async {
      // Arrange
      final states = _states();
      final authBloc = _authBloc();
      await _pump(
        tester,
        phoneBloc: _phoneBloc(states.stream),
        authBloc: authBloc,
      );

      // Act
      states.add(const PhoneSaved());
      await tester.pumpAndSettle();

      // Assert
      verify(() => authBloc.add(const AuthProfileCompleted())).called(1);
    });

    testWidgets('should pop true when saved', (tester) async {
      // Arrange
      final states = _states();
      final results = await _pump(tester, phoneBloc: _phoneBloc(states.stream));

      // Act
      states.add(const PhoneSaved());
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(PhonePage), findsNothing);
      expect(results, [true]);
    });

    testWidgets('should show the done snackbar when saved', (tester) async {
      // Arrange
      final states = _states();
      await _pump(tester, phoneBloc: _phoneBloc(states.stream));

      // Act
      states.add(const PhoneSaved());
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(_done), findsOneWidget);
    });

    testWidgets('should pop false without a snackbar when signed out', (
      tester,
    ) async {
      // Arrange
      final states = _states();
      final authBloc = _authBloc();
      final results = await _pump(
        tester,
        phoneBloc: _phoneBloc(states.stream),
        authBloc: authBloc,
      );

      // Act
      states.add(const PhoneSignedOut());
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(PhonePage), findsNothing);
      expect(results, [false]);
      expect(find.text(_done), findsNothing);
      verifyNever(() => authBloc.add(any()));
    });

    testWidgets('should go home when saved with no route below', (
      tester,
    ) async {
      // Arrange
      final states = _states();
      await _pumpAlone(tester, _phoneBloc(states.stream));

      // Act
      states.add(const PhoneSaved());
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(PhonePage), findsNothing);
      expect(find.byKey(_homeKey), findsOneWidget);
    });

    testWidgets('should go home when signed out with no route below', (
      tester,
    ) async {
      // Arrange
      final states = _states();
      await _pumpAlone(tester, _phoneBloc(states.stream));

      // Act
      states.add(const PhoneSignedOut());
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(PhonePage), findsNothing);
      expect(find.byKey(_homeKey), findsOneWidget);
    });
  });

  group('PhonePage layout', () {
    for (final size in const [Size(360, 640), Size(360, 800)]) {
      testWidgets('should not overflow when the screen is '
          '${size.width.toInt()} x ${size.height.toInt()} at 130 % font with '
          'the longest alert', (tester) async {
        // Arrange
        _setScreen(tester, size);
        final states = _states();
        await _pump(
          tester,
          phoneBloc: _phoneBloc(states.stream),
          textScale: 1.3,
        );

        // Act
        await _emit(tester, states, const PhoneFailed(PhoneError.invalid));

        // Assert
        expect(tester.takeException(), isNull);
        expect(find.text(_invalid), findsOneWidget);
      });
    }
  });
}
