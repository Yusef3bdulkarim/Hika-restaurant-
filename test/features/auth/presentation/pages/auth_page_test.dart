import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/launcher/url_launcher_service.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
import 'package:hika_app/features/auth/domain/entities/auth_reason.dart';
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
const _openKey = Key('open-auth');

/// Pumps a host page with a button that pushes [AuthPage]; the popped
/// value lands in the returned list.
Future<List<bool?>> _pump(
  WidgetTester tester, {
  AuthReason reason = AuthReason.general,
  AppConfigState configState = _loaded,
  UrlLauncherService? launcher,
  double textScale = 1,
}) async {
  final results = <bool?>[];
  final page = AuthPage(
    reason: reason,
    launcher: launcher ?? _MockUrlLauncherService(),
  );
  await tester.pumpWidget(
    BlocProvider<AppConfigBloc>.value(
      value: _MockAppConfigBloc(configState),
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
                  await Navigator.of(context)
                      .push<bool>(MaterialPageRoute(builder: (_) => page)),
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

void main() {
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
  });
}
