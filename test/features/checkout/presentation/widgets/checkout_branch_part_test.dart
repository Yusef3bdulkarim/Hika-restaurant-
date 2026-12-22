import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/section_title.dart';
import 'package:hika_app/features/app_config/domain/entities/branch.dart';
import 'package:hika_app/features/app_config/domain/entities/opening_hours.dart';
import 'package:hika_app/features/checkout/presentation/widgets/checkout_branch_part.dart';

const _branch = Branch(
  name: 'فرع هيكا الرئيسي',
  address: 'شارع المحطة أمام مسجد النور',
  mapsUrl: 'https://maps.app.goo.gl/x',
);
const _longBranch = Branch(
  name: 'فرع هيكا الرئيسي بجوار محطة القطار القديمة',
  address:
      'شارع المحطة أمام مسجد النور بجوار الصيدلية الكبيرة في آخر الشارع '
      'خلف الجمعية الزراعية',
  mapsUrl: 'https://maps.app.goo.gl/x',
);
const _hours = OpeningHours(opens: 11 * 60, closes: 3 * 60);
const _midnightHours = OpeningHours(opens: 11 * 60, closes: 0);
const _phone = '01123456789';

const _title = 'الفرع';
const _defaultName = 'فرع هيكا';
const _map = 'فتح في الخرائط';
const _call = 'الاتصال بالفرع';

/// How many times each callback was called.
final class _Taps {
  int openMap = 0;
  int call = 0;
}

void main() {
  final nbsp = String.fromCharCode(0xA0);
  final hoursLine = 'يوميا من 11:00$nbspص حتى 3:00$nbspص';
  final midnightLine = 'يوميا من 11:00$nbspص حتى 12:00$nbspص';

  /// Pumps the part on a [width] wide screen, in a scroll as in the page.
  Future<_Taps> pump(
    WidgetTester tester, {
    Branch? branch = _branch,
    OpeningHours? hours = _hours,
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
                  child: CheckoutBranchPart(
                    branch: branch,
                    hours: hours,
                    phone: phone,
                    onOpenMap: () => taps.openMap++,
                    onCall: () => taps.call++,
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

  Finder iconOf(HikaIcons icon) =>
      find.byWidgetPredicate((w) => w is HikaIcon && w.icon == icon);

  Finder buttonOf(String label) =>
      find.widgetWithText(HikaButton, label, skipOffstage: false);

  // 360 wide − 16 margins − 16 card padding on each side.
  const innerWidth = 360.0 - 2 * 16 - 2 * 16;

  group('CheckoutBranchPart', () {
    group('full', () {
      testWidgets('should show the title, the name, the address, the hours '
          'and both buttons when everything is given', (tester) async {
        // Act
        await pump(tester);

        // Assert
        expect(find.widgetWithText(SectionTitle, _title), findsOneWidget);
        expect(textsOf(tester), [
          _title,
          _branch.name,
          _branch.address,
          hoursLine,
          _map,
          _call,
        ]);
        expect(iconOf(HikaIcons.branch), findsOneWidget);
        expect(iconOf(HikaIcons.pin), findsOneWidget);
        expect(iconOf(HikaIcons.phone), findsOneWidget);
      });

      testWidgets('should give the two buttons half the card each '
          'when both are shown', (tester) async {
        // Act
        await pump(tester);

        // Assert
        const half = (innerWidth - 8) / 2;
        expect(tester.getSize(buttonOf(_map)).width, half);
        expect(tester.getSize(buttonOf(_call)).width, half);
      });

      testWidgets('should write the hours as 12:00 ص when they end at '
          'midnight', (tester) async {
        // Act
        await pump(tester, hours: _midnightHours);

        // Assert
        expect(find.text(midnightLine), findsOneWidget);
      });
    });

    group('missing pieces', () {
      testWidgets('should show «فرع هيكا» with no address and no map button '
          'when there is no branch', (tester) async {
        // Act
        await pump(tester, branch: null);

        // Assert
        expect(textsOf(tester), [_title, _defaultName, hoursLine, _call]);
        expect(iconOf(HikaIcons.pin), findsNothing);
      });

      testWidgets('should not show the call button when there is no phone', (
        tester,
      ) async {
        // Act
        await pump(tester, phone: null);

        // Assert
        expect(buttonOf(_call), findsNothing);
        expect(iconOf(HikaIcons.phone), findsNothing);
        expect(buttonOf(_map), findsOneWidget);
      });

      testWidgets('should not show the hours line when there are no hours', (
        tester,
      ) async {
        // Act
        await pump(tester, hours: null);

        // Assert
        expect(textsOf(tester), [
          _title,
          _branch.name,
          _branch.address,
          _map,
          _call,
        ]);
      });

      testWidgets('should show no button when there is no branch and no '
          'phone', (tester) async {
        // Act
        await pump(tester, branch: null, phone: null);

        // Assert
        expect(find.byType(HikaButton), findsNothing);
        expect(textsOf(tester), [_title, _defaultName, hoursLine]);
      });

      testWidgets('should let the map button fill the width when there is '
          'no phone', (tester) async {
        // Act
        await pump(tester, phone: null);

        // Assert
        expect(tester.getSize(buttonOf(_map)).width, innerWidth);
      });

      testWidgets('should let the call button fill the width when there is '
          'no branch', (tester) async {
        // Act
        await pump(tester, branch: null);

        // Assert
        expect(tester.getSize(buttonOf(_call)).width, innerWidth);
      });
    });

    group('taps', () {
      testWidgets('should call onOpenMap once when the map button is tapped', (
        tester,
      ) async {
        // Arrange
        final taps = await pump(tester);

        // Act
        await tester.tap(buttonOf(_map));
        await tester.pump();

        // Assert
        expect(taps.openMap, 1);
        expect(taps.call, 0);
      });

      testWidgets('should call onCall once when the call button is tapped', (
        tester,
      ) async {
        // Arrange
        final taps = await pump(tester);

        // Act
        await tester.tap(buttonOf(_call));
        await tester.pump();

        // Assert
        expect(taps.call, 1);
        expect(taps.openMap, 0);
      });
    });

    group('large font', () {
      for (final (kind, branch) in [
        ('the branch', _branch),
        ('a long branch', _longBranch),
        ('no branch', null),
      ]) {
        testWidgets(
          'should not overflow at font 1.3 on 360 when it shows $kind',
          (tester) async {
            // Act
            await pump(tester, branch: branch, textScale: 1.3);

            // Assert
            expect(tester.takeException(), isNull);
          },
        );
      }
    });
  });
}
