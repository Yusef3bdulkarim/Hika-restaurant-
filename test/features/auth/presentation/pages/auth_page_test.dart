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
import 'package:hika_app/core/widgets/hika_spinner.dart';
import 'package:hika_app/core/widgets/inline_alert.dart';
import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
import 'package:hika_app/features/auth/domain/entities/app_user.dart';
import 'package:hika_app/features/auth/domain/entities/auth_reason.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:hika_app/features/auth/presentation/bloc/sign_in_bloc.dart';
import 'package:hika_app/features/auth/presentation/pages/auth_page.dart';
import 'package:mocktail/mocktail.dart';

class _MockAppConfigBloc extends Mock implements AppConfigBloc {
  _MockAppConfigBloc(this._state);

  final AppConfigState _state;

  @override
  AppConfigState get state => _state;

  @override
  Stream<AppConfigState> get stream => const Stream.empty();

  @override
  Future<void> close() async {}
}

class _MockUrlLauncherService extends Mock implements UrlLauncherService {}

class _MockSignInBloc extends MockBloc<SignInEvent, SignInState>
    implements SignInBloc {}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

const _signedIn = AuthSignedIn(AppUser(uid: 'u1', hasProfile: true));
const _needsPhone = AuthNeedsPhone(AppUser(uid: 'u1', hasProfile: false));
const _oldSignedIn = AuthSignedIn(AppUser(uid: 'u0', hasProfile: true));
const _oldNeedsPhone = AuthNeedsPhone(AppUser(uid: 'u0', hasProfile: false));

const _termsUrl = 'https://hika.app/terms';
const _privacyUrl = 'https://hika.app/privacy';

const _loaded = AppConfigLoaded(
  AppConfig(
    minSupportedVersion: '1.0.0',
    latestVersion: '1.0.0',
    isUnderMaintenance: false,
    termsUrl: _termsUrl,
    privacyUrl: _privacyUrl,
  ),
);

const _subtitles = {
  AuthReason.general: 'سجل دخولك عشان تستمتع بكل مميزات هيكا',
  AuthReason.checkout: 'سجل دخولك عشان تكمل طلبك',
  AuthReason.favorites: 'سجل دخولك عشان تحفظ أكلاتك المفضلة',
  AuthReason.orders: 'سجل دخولك عشان تتابع طلباتك',
  AuthReason.loyalty: 'سجل دخولك عشان تجمع نقاطك',
};
const _title = 'سجل دخولك';
const _close = 'إغلاق';
const _termsLink = 'الشروط والأحكام';
const _privacyLink = 'سياسة الخصوصية';
const _linkOpenFailed = 'تعذر فتح الصفحة';
const _googleButton = 'المتابعة باستخدام Google';
const _signingIn = 'جار تسجيل الدخول';
const _offline = 'مفيش انترنت جرب تاني';
const _error = 'حصلت مشكلة جرب تاني';
const _openKey = Key('open-auth');
const _phoneSavedKey = Key('phone-saved');
const _phoneSignedOutKey = Key('phone-signed-out');
const _phoneClosedKey = Key('phone-closed');

/// A [SignInBloc] that starts idle, then emits what [states] sends.
_MockSignInBloc _signInBloc([
  Stream<SignInState> states = const Stream.empty(),
]) {
  final bloc = _MockSignInBloc();
  whenListen(bloc, states, initialState: const SignInIdle());
  return bloc;
}

/// A source of [SignInBloc] states, closed after the test.
StreamController<SignInState> _states() {
  final controller = StreamController<SignInState>();
  addTearDown(controller.close);
  return controller;
}

/// An [AuthBloc] that starts as a guest, then emits what [states] sends.
_MockAuthBloc _authBloc([Stream<AuthState> states = const Stream.empty()]) {
  final bloc = _MockAuthBloc();
  whenListen(bloc, states, initialState: const AuthGuest());
  return bloc;
}

/// Stands in for the phone page: one button pops `true`, one `false`, one
/// pops with no value.
class _FakePhonePage extends StatelessWidget {
  const _FakePhonePage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          TextButton(
            key: _phoneSavedKey,
            onPressed: () => Navigator.of(context).pop(true),
            child: const SizedBox.square(dimension: 48),
          ),
          TextButton(
            key: _phoneSignedOutKey,
            onPressed: () => Navigator.of(context).pop(false),
            child: const SizedBox.square(dimension: 48),
          ),
          TextButton(
            key: _phoneClosedKey,
            onPressed: () => Navigator.of(context).pop(),
            child: const SizedBox.square(dimension: 48),
          ),
        ],
      ),
    );
  }
}

/// Pumps a [GoRouter] host page with a button that pushes [AuthPage] on
/// `/auth`, like the app; the popped value lands in the returned list.
/// `/phone` is [_FakePhonePage].
Future<List<bool?>> _pump(
  WidgetTester tester, {
  AuthReason reason = AuthReason.general,
  AppConfigState configState = _loaded,
  UrlLauncherService? launcher,
  SignInBloc? signInBloc,
  AuthBloc? authBloc,
  double textScale = 1,
}) async {
  final results = <bool?>[];
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, _) => Scaffold(
          body: Center(
            child: TextButton(
              key: _openKey,
              onPressed: () async =>
                  results.add(await context.push<bool>(AppRoutes.auth)),
              child: const SizedBox.square(dimension: 48),
            ),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.auth,
        builder: (_, _) => AuthPage(
          reason: reason,
          launcher: launcher ?? _MockUrlLauncherService(),
        ),
      ),
      GoRoute(path: AppRoutes.phone, builder: (_, _) => const _FakePhonePage()),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider<AppConfigBloc>.value(
          value: _MockAppConfigBloc(configState),
        ),
        BlocProvider<AuthBloc>.value(value: authBloc ?? _authBloc()),
        BlocProvider<SignInBloc>.value(value: signInBloc ?? _signInBloc()),
      ],
      child: MaterialApp.router(
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: HikaTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        routerConfig: router,
      ),
    ),
  );
  await tester.tap(find.byKey(_openKey));
  await tester.pumpAndSettle();
  return results;
}

void _setScreen(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void _stubOpenWebPage(
  _MockUrlLauncherService launcher,
  ApiResult<void> result,
) {
  when(() => launcher.openWebPage(any())).thenAnswer((_) async => result);
}

/// Emits [state]: the first pump delivers it, the second rebuilds. No
/// settle: the spinner never stops.
Future<void> _emit(
  WidgetTester tester,
  StreamController<SignInState> states,
  SignInState state,
) async {
  states.add(state);
  await tester.pump();
  await tester.pump();
}

void main() {
  setUpAll(() => registerFallbackValue(const SignInWithGooglePressed()));

  group('AuthPage', () {
    for (final MapEntry(key: reason, value: subtitle) in _subtitles.entries) {
      testWidgets('should show the ${reason.name} subtitle when the reason is '
          '${reason.name}', (tester) async {
        // Act
        await _pump(tester, reason: reason);

        // Assert
        expect(find.text(_title), findsOneWidget);
        expect(find.text(subtitle), findsOneWidget);
        for (final other in _subtitles.values.where((s) => s != subtitle)) {
          expect(find.text(other), findsNothing);
        }
      });
    }

    testWidgets('should pop false when close is tapped', (tester) async {
      // Arrange
      final results = await _pump(tester);

      // Act
      await tester.tap(find.bySemanticsLabel(_close));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(AuthPage), findsNothing);
      expect(results, [false]);
    });
  });

  group('AuthPage terms links', () {
    testWidgets('should open the terms url when terms is tapped', (
      tester,
    ) async {
      // Arrange
      final launcher = _MockUrlLauncherService();
      _stubOpenWebPage(launcher, const ApiSuccess(null));
      await _pump(tester, launcher: launcher);

      // Act
      await tester.tap(find.text(_termsLink));
      await tester.pump();

      // Assert
      verify(() => launcher.openWebPage(_termsUrl)).called(1);
      verifyNoMoreInteractions(launcher);
      expect(find.text(_linkOpenFailed), findsNothing);
    });

    testWidgets('should open the privacy url when privacy is tapped', (
      tester,
    ) async {
      // Arrange
      final launcher = _MockUrlLauncherService();
      _stubOpenWebPage(launcher, const ApiSuccess(null));
      await _pump(tester, launcher: launcher);

      // Act
      await tester.tap(find.text(_privacyLink));
      await tester.pump();

      // Assert
      verify(() => launcher.openWebPage(_privacyUrl)).called(1);
      verifyNoMoreInteractions(launcher);
    });

    testWidgets('should pass no url when the config is not loaded', (
      tester,
    ) async {
      // Arrange
      final launcher = _MockUrlLauncherService();
      _stubOpenWebPage(launcher, const ApiFailure(LaunchFailure()));
      await _pump(
        tester,
        launcher: launcher,
        configState: const AppConfigInitial(),
      );

      // Act
      await tester.tap(find.text(_termsLink));
      await tester.pump();

      // Assert
      verify(() => launcher.openWebPage(null)).called(1);
    });

    testWidgets('should show a snackbar when the page cannot open', (
      tester,
    ) async {
      // Arrange
      final launcher = _MockUrlLauncherService();
      _stubOpenWebPage(launcher, const ApiFailure(LaunchFailure()));
      await _pump(tester, launcher: launcher);

      // Act
      await tester.tap(find.text(_privacyLink));
      await tester.pump();

      // Assert
      expect(find.text(_linkOpenFailed), findsOneWidget);
    });
  });

  group('AuthPage layout', () {
    for (final size in const [Size(360, 800), Size(430, 932)]) {
      for (final scale in const [1.0, 1.3]) {
        testWidgets('should not overflow when the screen is '
            '${size.width.toInt()} x ${size.height.toInt()} at '
            '${(scale * 100).round()} % font', (tester) async {
          // Arrange
          _setScreen(tester, size);

          // Act
          await _pump(tester, reason: AuthReason.favorites, textScale: scale);

          // Assert
          expect(tester.takeException(), isNull);
          expect(find.byType(AuthPage), findsOneWidget);
        });
      }
    }

    testWidgets('should not overflow when the offline alert shows at 360 x '
        '800 and 130 % font', (tester) async {
      // Arrange
      _setScreen(tester, const Size(360, 800));
      final states = _states();
      await _pump(
        tester,
        signInBloc: _signInBloc(states.stream),
        textScale: 1.3,
      );

      // Act
      await _emit(tester, states, const SignInFailed(SignInError.offline));

      // Assert
      expect(tester.takeException(), isNull);
      expect(find.byType(InlineAlert), findsOneWidget);
    });
  });

  group('AuthPage sign-in', () {
    testWidgets('should send SignInWithGooglePressed when Google is tapped', (
      tester,
    ) async {
      // Arrange
      final bloc = _signInBloc();
      await _pump(tester, signInBloc: bloc);

      // Act
      await tester.tap(find.text(_googleButton));
      await tester.pump();

      // Assert
      verify(() => bloc.add(const SignInWithGooglePressed())).called(1);
    });

    testWidgets('should show the spinner and the busy label when loading', (
      tester,
    ) async {
      // Arrange
      final states = _states();
      await _pump(tester, signInBloc: _signInBloc(states.stream));

      // Act
      await _emit(tester, states, const SignInLoading());

      // Assert
      expect(find.byType(HikaSpinner), findsOneWidget);
      expect(find.bySemanticsLabel(_signingIn), findsOneWidget);
    });

    testWidgets('should ignore Google taps when loading', (tester) async {
      // Arrange
      final states = _states();
      final bloc = _signInBloc(states.stream);
      await _pump(tester, signInBloc: bloc);
      await _emit(tester, states, const SignInLoading());

      // Act
      await tester.tap(find.text(_googleButton));
      await tester.pump();

      // Assert
      verifyNever(() => bloc.add(any()));
    });

    testWidgets('should stay open when close is tapped while loading', (
      tester,
    ) async {
      // Arrange
      final states = _states();
      final results = await _pump(
        tester,
        signInBloc: _signInBloc(states.stream),
      );
      await _emit(tester, states, const SignInLoading());

      // Act
      await tester.tap(find.bySemanticsLabel(_close));
      await tester.pump(const Duration(seconds: 1));

      // Assert
      expect(find.byType(AuthPage), findsOneWidget);
      expect(results, isEmpty);
    });

    testWidgets('should stay open when system back is used while loading', (
      tester,
    ) async {
      // Arrange
      final states = _states();
      final results = await _pump(
        tester,
        signInBloc: _signInBloc(states.stream),
      );
      await _emit(tester, states, const SignInLoading());

      // Act
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(seconds: 1));

      // Assert
      expect(find.byType(AuthPage), findsOneWidget);
      expect(results, isEmpty);
    });

    testWidgets('should pop false when system back is used while idle', (
      tester,
    ) async {
      // Arrange
      final results = await _pump(tester);

      // Act
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(AuthPage), findsNothing);
      expect(results, [false]);
    });
  });

  group('AuthPage hand-off', () {
    /// Pumps the page with both blocs fed by test controllers.
    Future<
      ({
        List<bool?> results,
        StreamController<SignInState> signIn,
        StreamController<AuthState> auth,
      })
    >
    pumpHandOff(WidgetTester tester) async {
      final signIn = _states();
      final auth = StreamController<AuthState>();
      addTearDown(auth.close);
      final results = await _pump(
        tester,
        signInBloc: _signInBloc(signIn.stream),
        authBloc: _authBloc(auth.stream),
      );
      return (results: results, signIn: signIn, auth: auth);
    }

    testWidgets('should pop true when the user is signed in before the '
        'sign-in succeeds', (tester) async {
      // Arrange
      final (:results, :signIn, :auth) = await pumpHandOff(tester);
      auth.add(_signedIn);
      await tester.pump();

      // Act
      signIn.add(const SignInSucceeded('u1'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(AuthPage), findsNothing);
      expect(results, [true]);
    });

    testWidgets('should pop true when the user is signed in after the '
        'sign-in succeeds', (tester) async {
      // Arrange
      final (:results, :signIn, :auth) = await pumpHandOff(tester);
      await _emit(tester, signIn, const SignInSucceeded('u1'));

      // Act
      auth.add(_signedIn);
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(AuthPage), findsNothing);
      expect(results, [true]);
    });

    testWidgets('should stay open with the busy button when the sign-in '
        'succeeded but the session is not known yet', (tester) async {
      // Arrange
      final (:results, :signIn, auth: _) = await pumpHandOff(tester);

      // Act
      await _emit(tester, signIn, const SignInSucceeded('u1'));
      await tester.pump(const Duration(seconds: 1));

      // Assert
      expect(find.byType(AuthPage), findsOneWidget);
      expect(find.bySemanticsLabel(_signingIn), findsOneWidget);
      expect(results, isEmpty);
    });

    testWidgets('should stay open when close is tapped after the sign-in '
        'succeeded', (tester) async {
      // Arrange
      final (:results, :signIn, auth: _) = await pumpHandOff(tester);
      await _emit(tester, signIn, const SignInSucceeded('u1'));

      // Act
      await tester.tap(find.bySemanticsLabel(_close));
      await tester.pump(const Duration(seconds: 1));

      // Assert
      expect(find.byType(AuthPage), findsOneWidget);
      expect(results, isEmpty);
    });

    testWidgets('should push the phone page when the user needs a phone', (
      tester,
    ) async {
      // Arrange
      final (:results, :signIn, :auth) = await pumpHandOff(tester);
      await _emit(tester, signIn, const SignInSucceeded('u1'));

      // Act
      auth.add(_needsPhone);
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(_FakePhonePage), findsOneWidget);
      expect(results, isEmpty);
    });

    testWidgets('should push the phone page when the user needs a phone '
        'before the sign-in succeeds', (tester) async {
      // Arrange
      final (:results, :signIn, :auth) = await pumpHandOff(tester);
      auth.add(_needsPhone);
      await tester.pump();

      // Act
      signIn.add(const SignInSucceeded('u1'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(_FakePhonePage), findsOneWidget);
      expect(results, isEmpty);
    });

    testWidgets('should stay open with the busy button when an older user is '
        'still signed in', (tester) async {
      // Arrange
      final (:results, :signIn, :auth) = await pumpHandOff(tester);
      auth.add(_oldSignedIn);
      await tester.pump();

      // Act
      await _emit(tester, signIn, const SignInSucceeded('u1'));
      await tester.pump(const Duration(seconds: 1));

      // Assert
      expect(find.byType(AuthPage), findsOneWidget);
      expect(find.byType(_FakePhonePage), findsNothing);
      expect(find.bySemanticsLabel(_signingIn), findsOneWidget);
      expect(results, isEmpty);
    });

    testWidgets('should stay open with the busy button when an older user '
        'still needs a phone', (tester) async {
      // Arrange
      final (:results, :signIn, :auth) = await pumpHandOff(tester);
      auth.add(_oldNeedsPhone);
      await tester.pump();

      // Act
      await _emit(tester, signIn, const SignInSucceeded('u1'));
      await tester.pump(const Duration(seconds: 1));

      // Assert
      expect(find.byType(AuthPage), findsOneWidget);
      expect(find.byType(_FakePhonePage), findsNothing);
      expect(find.bySemanticsLabel(_signingIn), findsOneWidget);
      expect(results, isEmpty);
    });

    testWidgets('should push the phone page when the new user needs a phone '
        'after an older user was signed in', (tester) async {
      // Arrange
      final (:results, :signIn, :auth) = await pumpHandOff(tester);
      auth.add(_oldSignedIn);
      await tester.pump();
      await _emit(tester, signIn, const SignInSucceeded('u1'));

      // Act
      auth.add(_needsPhone);
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(_FakePhonePage), findsOneWidget);
      expect(results, isEmpty);
    });

    testWidgets('should pop true when the phone page saves', (tester) async {
      // Arrange
      final (:results, :signIn, :auth) = await pumpHandOff(tester);
      await _emit(tester, signIn, const SignInSucceeded('u1'));
      auth.add(_needsPhone);
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.byKey(_phoneSavedKey));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(_FakePhonePage), findsNothing);
      expect(find.byType(AuthPage), findsNothing);
      expect(results, [true]);
    });

    testWidgets('should pop false when the phone page signs out', (
      tester,
    ) async {
      // Arrange
      final (:results, :signIn, :auth) = await pumpHandOff(tester);
      await _emit(tester, signIn, const SignInSucceeded('u1'));
      auth.add(_needsPhone);
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.byKey(_phoneSignedOutKey));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(_FakePhonePage), findsNothing);
      expect(find.byType(AuthPage), findsNothing);
      expect(results, [false]);
    });

    testWidgets('should pop false when the phone page closes with no value', (
      tester,
    ) async {
      // Arrange
      final (:results, :signIn, :auth) = await pumpHandOff(tester);
      await _emit(tester, signIn, const SignInSucceeded('u1'));
      auth.add(_needsPhone);
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.byKey(_phoneClosedKey));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(_FakePhonePage), findsNothing);
      expect(find.byType(AuthPage), findsNothing);
      expect(results, [false]);
    });

    testWidgets('should keep the phone page open when the phone step signs '
        'the user in', (tester) async {
      // Arrange
      final (:results, :signIn, :auth) = await pumpHandOff(tester);
      await _emit(tester, signIn, const SignInSucceeded('u1'));
      auth.add(_needsPhone);
      await tester.pumpAndSettle();

      // Act
      auth.add(_signedIn);
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(_FakePhonePage), findsOneWidget);
      expect(results, isEmpty);
    });
  });

  group('AuthPage hand-off timeout', () {
    const timeout = Duration(seconds: 20);
    const justBefore = Duration(seconds: 19);
    const timedOut = SignInHandOffTimedOut();

    /// Pumps the page with both blocs fed by test controllers. Like the real
    /// [SignInBloc], the sign-in bloc answers [SignInHandOffTimedOut] with the
    /// error state.
    Future<
      ({
        List<bool?> results,
        _MockSignInBloc bloc,
        StreamController<SignInState> signIn,
        StreamController<AuthState> auth,
      })
    >
    pumpTimeout(WidgetTester tester) async {
      final signIn = _states();
      final auth = StreamController<AuthState>();
      addTearDown(auth.close);
      final bloc = _signInBloc(signIn.stream);
      when(() => bloc.add(timedOut))
          .thenAnswer((_) => signIn.add(const SignInFailed(SignInError.error)));
      final results = await _pump(
        tester,
        signInBloc: bloc,
        authBloc: _authBloc(auth.stream),
      );
      return (results: results, bloc: bloc, signIn: signIn, auth: auth);
    }

    testWidgets('should not send SignInHandOffTimedOut when 19 s passed after '
        'the sign-in succeeded', (tester) async {
      // Arrange
      final (results: _, :bloc, :signIn, auth: _) = await pumpTimeout(tester);
      await _emit(tester, signIn, const SignInSucceeded('u1'));

      // Act
      await tester.pump(justBefore);

      // Assert
      verifyNever(() => bloc.add(timedOut));
      expect(find.bySemanticsLabel(_signingIn), findsOneWidget);
    });

    testWidgets('should send SignInHandOffTimedOut when the new user is not '
        'known 20 s after the sign-in succeeded', (tester) async {
      // Arrange
      final (results: _, :bloc, :signIn, auth: _) = await pumpTimeout(tester);
      await _emit(tester, signIn, const SignInSucceeded('u1'));

      // Act
      await tester.pump(timeout);

      // Assert
      verify(() => bloc.add(timedOut)).called(1);
    });

    testWidgets('should show the error alert and pop false on close when the '
        'hand-off timed out', (tester) async {
      // Arrange
      final (:results, :bloc, :signIn, auth: _) = await pumpTimeout(tester);
      await _emit(tester, signIn, const SignInSucceeded('u1'));
      await tester.pump(timeout);
      await tester.pump();
      expect(find.text(_error), findsOneWidget);

      // Act
      await tester.tap(find.bySemanticsLabel(_close));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(AuthPage), findsNothing);
      expect(results, [false]);
    });

    testWidgets('should not send SignInHandOffTimedOut when the page popped '
        'true before 20 s', (tester) async {
      // Arrange
      final (:results, :bloc, :signIn, :auth) = await pumpTimeout(tester);
      await _emit(tester, signIn, const SignInSucceeded('u1'));
      auth.add(_signedIn);
      await tester.pumpAndSettle();
      expect(results, [true]);

      // Act
      await tester.pump(timeout);

      // Assert
      verifyNever(() => bloc.add(timedOut));
    });

    testWidgets('should not send SignInHandOffTimedOut when the phone page '
        'opened before 20 s', (tester) async {
      // Arrange
      final (:results, :bloc, :signIn, :auth) = await pumpTimeout(tester);
      await _emit(tester, signIn, const SignInSucceeded('u1'));
      auth.add(_needsPhone);
      await tester.pumpAndSettle();

      // Act
      await tester.pump(timeout);

      // Assert
      verifyNever(() => bloc.add(timedOut));
      expect(find.byType(_FakePhonePage), findsOneWidget);
      expect(results, isEmpty);
    });

    testWidgets('should not send SignInHandOffTimedOut when the page is '
        'disposed before 20 s', (tester) async {
      // Arrange
      final (results: _, :bloc, :signIn, auth: _) = await pumpTimeout(tester);
      await _emit(tester, signIn, const SignInSucceeded('u1'));

      // Act
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(timeout);

      // Assert
      verifyNever(() => bloc.add(timedOut));
      expect(tester.takeException(), isNull);
    });

    testWidgets('should start a new 20 s wait when the sign-in succeeds again '
        'after a timeout', (tester) async {
      // Arrange
      final (results: _, :bloc, :signIn, auth: _) = await pumpTimeout(tester);
      await _emit(tester, signIn, const SignInSucceeded('u1'));
      await tester.pump(timeout);
      await tester.pump();
      verify(() => bloc.add(timedOut)).called(1);
      await _emit(tester, signIn, const SignInLoading());
      await _emit(tester, signIn, const SignInSucceeded('u1'));

      // Act
      await tester.pump(timeout);

      // Assert
      verify(() => bloc.add(timedOut)).called(1);
    });

    testWidgets('should push the phone page when the user needs a phone after '
        'the hand-off timed out', (tester) async {
      // Arrange
      final (:results, bloc: _, :signIn, :auth) = await pumpTimeout(tester);
      await _emit(tester, signIn, const SignInSucceeded('u1'));
      await tester.pump(timeout);
      await tester.pump();
      expect(find.text(_error), findsOneWidget);

      // Act
      auth.add(_needsPhone);
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(_FakePhonePage), findsOneWidget);
      expect(results, isEmpty);
    });

    testWidgets('should pop true when the user is signed in after the hand-off '
        'timed out', (tester) async {
      // Arrange
      final (:results, bloc: _, :signIn, :auth) = await pumpTimeout(tester);
      await _emit(tester, signIn, const SignInSucceeded('u1'));
      await tester.pump(timeout);
      await tester.pump();
      expect(find.text(_error), findsOneWidget);

      // Act
      auth.add(_signedIn);
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(AuthPage), findsNothing);
      expect(results, [true]);
    });

    testWidgets('should stay open with the busy button when the timed out '
        'user shows up after a new sign-in started', (tester) async {
      // Arrange
      final (:results, bloc: _, :signIn, :auth) = await pumpTimeout(tester);
      await _emit(tester, signIn, const SignInSucceeded('u1'));
      await tester.pump(timeout);
      await tester.pump();
      await _emit(tester, signIn, const SignInLoading());

      // Act
      auth.add(_needsPhone);
      await tester.pump(const Duration(seconds: 1));

      // Assert
      expect(find.byType(AuthPage), findsOneWidget);
      expect(find.byType(_FakePhonePage), findsNothing);
      expect(find.bySemanticsLabel(_signingIn), findsOneWidget);
      expect(results, isEmpty);
    });
  });

  group('AuthPage alert', () {
    testWidgets('should show no alert when idle', (tester) async {
      // Act
      await _pump(tester);

      // Assert
      expect(find.byType(InlineAlert), findsNothing);
    });

    testWidgets('should show the offline warning when offline', (tester) async {
      // Arrange
      final states = _states();
      await _pump(tester, signInBloc: _signInBloc(states.stream));

      // Act
      await _emit(tester, states, const SignInFailed(SignInError.offline));

      // Assert
      final alert = tester.widget<InlineAlert>(find.byType(InlineAlert));
      expect(alert.tone, InlineAlertTone.warning);
      expect(find.text(_offline), findsOneWidget);
      expect(find.text(_error), findsNothing);
    });

    testWidgets('should show the error alert when the sign-in fails', (
      tester,
    ) async {
      // Arrange
      final states = _states();
      await _pump(tester, signInBloc: _signInBloc(states.stream));

      // Act
      await _emit(tester, states, const SignInFailed(SignInError.error));

      // Assert
      final alert = tester.widget<InlineAlert>(find.byType(InlineAlert));
      expect(alert.tone, InlineAlertTone.error);
      expect(find.text(_error), findsOneWidget);
      expect(find.text(_offline), findsNothing);
    });

    testWidgets('should hide the alert when a new sign-in starts', (
      tester,
    ) async {
      // Arrange
      final states = _states();
      await _pump(tester, signInBloc: _signInBloc(states.stream));
      await _emit(tester, states, const SignInFailed(SignInError.error));

      // Act
      await _emit(tester, states, const SignInLoading());

      // Assert
      expect(find.byType(InlineAlert), findsNothing);
    });
  });
}
