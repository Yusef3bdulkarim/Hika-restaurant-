import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/launcher/dial_phone.dart';
import 'package:hika_app/core/launcher/url_launcher_service.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:mocktail/mocktail.dart';

class _MockUrlLauncherService extends Mock implements UrlLauncherService {}

const _phone = '+201000000000';
const _call = 'اتصال';
const _failed = 'تعذر فتح الاتصال';

void main() {
  late _MockUrlLauncherService launcher;

  setUp(() => launcher = _MockUrlLauncherService());

  Future<void> pumpPage(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => dialPhone(context, launcher, _phone),
            child: const Text(_call),
          ),
        ),
      ),
    ),
  );

  group('dialPhone', () {
    testWidgets('should open the dialer and say nothing when it opens', (
      tester,
    ) async {
      // Arrange
      when(() => launcher.dial(any()))
          .thenAnswer((_) async => const ApiSuccess(null));
      await pumpPage(tester);

      // Act
      await tester.tap(find.text(_call));
      await tester.pumpAndSettle();

      // Assert
      verify(() => launcher.dial(_phone)).called(1);
      expect(find.text(_failed), findsNothing);
    });

    testWidgets('should say «تعذر فتح الاتصال» when the dialer cannot be '
        'opened', (tester) async {
      // Arrange
      when(() => launcher.dial(any()))
          .thenAnswer((_) async => const ApiFailure(LaunchFailure()));
      await pumpPage(tester);

      // Act
      await tester.tap(find.text(_call));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(_failed), findsOneWidget);
    });

    testWidgets('should not throw when the page is gone before the failure', (
      tester,
    ) async {
      // Arrange
      final answer = Completer<ApiResult<void>>();
      when(() => launcher.dial(any())).thenAnswer((_) => answer.future);
      await pumpPage(tester);
      await tester.tap(find.text(_call));
      await tester.pumpWidget(const SizedBox());

      // Act
      answer.complete(const ApiFailure(LaunchFailure()));
      await tester.pump();

      // Assert
      expect(tester.takeException(), isNull);
    });
  });
}
