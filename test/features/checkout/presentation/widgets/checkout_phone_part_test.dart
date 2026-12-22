import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/skeleton.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/checkout/presentation/bloc/checkout_bloc.dart';
import 'package:hika_app/features/checkout/presentation/widgets/checkout_phone_part.dart';

const _title = 'رقم التواصل';
const _phone = '01123456789';
const _accountPhone = '01009876543';
const _phoneGrouped = '\u20660112 345 6789\u2069';
const _accountGrouped = '\u20660100 987 6543\u2069';
const _change = 'تغيير';
const _changeLabel = 'تغيير رقم التواصل';
const _courier = 'يتصل المندوب بهذا الرقم عند الحاجة';
const _branch = 'يتصل المطعم بهذا الرقم عند الحاجة';
const _add = 'أضف رقم التواصل';
const _addAction = 'إضافة';

/// How many times each callback was called.
final class _Taps {
  int change = 0;
  int add = 0;
}

void main() {
  /// Pumps the part on a [width] wide screen, in a scroll as in the page.
  Future<_Taps> pump(
    WidgetTester tester, {
    CheckoutMethod method = CheckoutMethod.delivery,
    AccountPhone accountPhone = const AccountPhoneKnown(_accountPhone),
    String? phone = _phone,
    double width = 360,
    double textScale = 1,
  }) async {
    final taps = _Taps();
    await tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: Material(
            child: SingleChildScrollView(
              child: Center(
                child: SizedBox(
                  width: width,
                  child: CheckoutPhonePart(
                    method: method,
                    accountPhone: accountPhone,
                    phone: phone,
                    onChange: () => taps.change++,
                    onAdd: () => taps.add++,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return taps;
  }

  /// Every text of the part, from the title down.
  List<String?> textsOf(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(find.byType(Text))) text.data,
  ];

  group('CheckoutPhonePart', () {
    testWidgets('should show the number in groups when a phone is given', (
      tester,
    ) async {
      await pump(tester);

      expect(textsOf(tester), [_title, _phoneGrouped, _change, _courier]);
    });

    testWidgets('should show the courier line when the method is delivery', (
      tester,
    ) async {
      await pump(tester);

      expect(find.text(_courier), findsOneWidget);
      expect(find.text(_branch), findsNothing);
    });

    testWidgets('should show the branch line when the method is pickup', (
      tester,
    ) async {
      await pump(tester, method: CheckoutMethod.pickup);

      expect(find.text(_branch), findsOneWidget);
      expect(find.text(_courier), findsNothing);
    });

    testWidgets('should show the account phone when no phone was chosen yet', (
      tester,
    ) async {
      await pump(tester, phone: null);

      expect(find.text(_accountGrouped), findsOneWidget);
      expect(find.text(_change), findsOneWidget);
    });

    testWidgets('should show a gray bar when the account phone is pending', (
      tester,
    ) async {
      await pump(
        tester,
        phone: null,
        accountPhone: const AccountPhonePending(),
      );

      expect(find.byType(SkeletonBox), findsOneWidget);
      expect(find.text(_change), findsNothing);
      expect(find.text(_add), findsNothing);
      expect(find.text(_courier), findsOneWidget);
    });

    testWidgets(
      'should show the add text and action when the account phone is unknown',
      (tester) async {
        await pump(
          tester,
          phone: null,
          accountPhone: const AccountPhoneUnknown(),
        );

        expect(textsOf(tester), [_title, _add, _addAction, _courier]);
        expect(find.byType(SkeletonBox), findsNothing);
      },
    );

    testWidgets(
      'should show the add text and action when the account has no phone',
      (tester) async {
        await pump(tester, phone: null, accountPhone: const AccountPhoneNone());

        expect(find.text(_add), findsOneWidget);
        expect(find.text(_addAction), findsOneWidget);
      },
    );

    testWidgets(
      'should show the chosen phone when the account phone is unknown',
      (tester) async {
        await pump(tester, accountPhone: const AccountPhoneUnknown());

        expect(find.text(_phoneGrouped), findsOneWidget);
        expect(find.text(_add), findsNothing);
      },
    );

    testWidgets('should call onChange when the change link is tapped', (
      tester,
    ) async {
      final taps = await pump(tester);

      await tester.tap(find.text(_change));
      await tester.pump();

      expect(taps.change, 1);
      expect(taps.add, 0);
    });

    testWidgets('should read the change link as the full label', (
      tester,
    ) async {
      await pump(tester);

      expect(
        tester.getSemantics(find.text(_change)),
        matchesSemantics(
          label: _changeLabel,
          isButton: true,
          hasTapAction: true,
          hasEnabledState: true,
          isEnabled: true,
        ),
      );
    });

    testWidgets('should call onAdd when the add action is tapped', (
      tester,
    ) async {
      final taps = await pump(
        tester,
        phone: null,
        accountPhone: const AccountPhoneUnknown(),
      );

      await tester.tap(find.text(_addAction));
      await tester.pump();

      expect(taps.add, 1);
      expect(taps.change, 0);
    });

    testWidgets('should not overflow at 130 percent font size', (tester) async {
      await pump(tester, textScale: 1.3);
      await pump(
        tester,
        textScale: 1.3,
        phone: null,
        accountPhone: const AccountPhoneUnknown(),
      );

      expect(tester.takeException(), isNull);
    });
  });
}
