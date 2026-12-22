import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/core/widgets/hika_icon_button.dart';
import 'package:hika_app/features/checkout/presentation/widgets/phone_sheet.dart';

const _openText = 'فتح';
const _title = 'رقم التواصل لهذا الطلب';
const _kept = 'رقم الحساب لن يتغير';
const _label = 'رقم الموبايل';
const _invalid = 'اكتب رقم موبايل صحيح';
const _save = 'حفظ';
const _useAccount = 'استخدام رقم الحساب';
const _phone = '01123456789';
const _accountPhone = '01009876543';
const _otherPhone = '01555555555';
const _otherPhoneArabic = '٠١٥٥٥٥٥٥٥٥٥';
const _short = '0112345';
const _landline = '02123456789';
const _tooLong = '011234567891';

void main() {
  /// What each call of the sheet returned.
  late List<String?> results;

  setUp(() => results = []);

  /// Opens the sheet from a page pushed over another one, in a navigator of
  /// its own like a tab. A second pop would close that page.
  Future<void> open(
    WidgetTester tester, {
    String? phone = _phone,
    String? accountPhone = _accountPhone,
    Size size = const Size(400, 900),
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(),
      ),
    );
    unawaited(
      navigatorKey.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => Scaffold(
            body: Navigator(
              onGenerateRoute: (_) => MaterialPageRoute<void>(
                builder: (context) => Center(
                  child: TextButton(
                    onPressed: () async => results.add(
                      await showPhoneSheet(
                        context,
                        phone: phone,
                        accountPhone: accountPhone,
                      ),
                    ),
                    child: const Text(_openText),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(_openText));
    await tester.pumpAndSettle();
  }

  final field = find.byType(TextField);
  final saveButton = find.widgetWithText(HikaButton, _save);
  final closeButton = find.byType(HikaIconButton);

  String textOf(WidgetTester tester) =>
      tester.widget<TextField>(field).controller!.text;

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(field, text);
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(saveButton);
    await tester.pumpAndSettle();
  }

  group('showPhoneSheet', () {
    testWidgets('should show the title the note and the field label', (
      tester,
    ) async {
      await open(tester);

      expect(find.text(_title), findsOneWidget);
      expect(find.text(_kept), findsOneWidget);
      expect(find.text(_label), findsOneWidget);
      expect(saveButton, findsOneWidget);
      expect(find.text(_useAccount), findsOneWidget);
    });

    testWidgets('should fill the field with the phone of the order', (
      tester,
    ) async {
      await open(tester);

      expect(textOf(tester), _phone);
    });

    testWidgets('should fill the field with the account phone when none', (
      tester,
    ) async {
      await open(tester, phone: null);

      expect(textOf(tester), _accountPhone);
    });

    testWidgets('should leave the field empty when no phone is known', (
      tester,
    ) async {
      await open(tester, phone: null, accountPhone: null);

      expect(textOf(tester), isEmpty);
    });

    testWidgets('should give the field the focus when opened', (tester) async {
      await open(tester);

      expect(tester.widget<TextField>(field).focusNode!.hasFocus, isTrue);
    });

    testWidgets('should return the typed number when it is valid', (
      tester,
    ) async {
      await open(tester);

      await type(tester, _otherPhone);
      await save(tester);

      expect(results, [_otherPhone]);
      expect(find.text(_title), findsNothing);
    });

    testWidgets('should return the number as ASCII when Arabic digits typed', (
      tester,
    ) async {
      await open(tester);

      await type(tester, _otherPhoneArabic);
      await save(tester);

      expect(results, [_otherPhone]);
    });

    testWidgets('should keep 11 digits when more are typed', (tester) async {
      await open(tester);

      await type(tester, _tooLong);

      expect(textOf(tester), _phone);
    });

    testWidgets('should show the error and stay when the number is short', (
      tester,
    ) async {
      await open(tester);

      await type(tester, _short);
      await save(tester);

      expect(find.text(_invalid), findsOneWidget);
      expect(find.text(_title), findsOneWidget);
      expect(results, isEmpty);
    });

    testWidgets('should show the error and stay when the number is not 01', (
      tester,
    ) async {
      await open(tester);

      await type(tester, _landline);
      await save(tester);

      expect(find.text(_invalid), findsOneWidget);
      expect(results, isEmpty);
    });

    testWidgets('should show the error and stay when the field is empty', (
      tester,
    ) async {
      await open(tester);

      await type(tester, '');
      await save(tester);

      expect(find.text(_invalid), findsOneWidget);
      expect(results, isEmpty);
    });

    testWidgets('should hide the error when typing starts again', (
      tester,
    ) async {
      await open(tester);
      await type(tester, _short);
      await save(tester);

      await type(tester, '${_short}6');

      expect(find.text(_invalid), findsNothing);
    });

    testWidgets('should return the account phone when its button is tapped', (
      tester,
    ) async {
      await open(tester);
      await type(tester, _short);

      await tester.tap(find.text(_useAccount));
      await tester.pumpAndSettle();

      expect(results, [_accountPhone]);
      expect(find.text(_title), findsNothing);
    });

    testWidgets('should hide the account button when no account phone', (
      tester,
    ) async {
      await open(tester, accountPhone: null);

      expect(find.text(_useAccount), findsNothing);
      expect(saveButton, findsOneWidget);
    });

    testWidgets('should return null when closed by the close button', (
      tester,
    ) async {
      await open(tester);

      await tester.tap(closeButton);
      await tester.pumpAndSettle();

      expect(results, [null]);
    });

    testWidgets(
      'should keep the field and the save button over the keyboard on a '
      'small screen',
      (tester) async {
        const keyboard = 300.0;
        await open(tester, size: const Size(360, 640));

        tester.view.viewInsets = const FakeViewPadding(bottom: keyboard);
        await tester.pumpAndSettle();

        const visibleBottom = 640 - keyboard;
        expect(tester.getRect(field).bottom, lessThanOrEqualTo(visibleBottom));
        expect(tester.getRect(field).top, greaterThanOrEqualTo(0));
        expect(
          tester.getRect(saveButton).bottom,
          lessThanOrEqualTo(visibleBottom),
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('should not overflow at 130 percent font size', (tester) async {
      await open(tester, textScale: 1.3);
      await type(tester, _short);
      await save(tester);

      expect(find.text(_invalid), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
