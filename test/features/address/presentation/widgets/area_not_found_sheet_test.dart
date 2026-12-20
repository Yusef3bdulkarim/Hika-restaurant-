import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/features/address/presentation/widgets/area_not_found_sheet.dart';

const _title = 'منطقتك غير موجودة في القائمة';
const _message =
    'يمكن الاتصال بالمطعم أو الاستلام من الفرع وستبقى السلة كما هي';
const _messageNoPhone = 'يمكن الاستلام من الفرع وستبقى السلة كما هي';
const _call = 'الاتصال بالمطعم';
const _pickup = 'استلام من الفرع';
const _back = 'الرجوع إلى المناطق';

void main() {
  late List<AreaNotFoundChoice> chosen;

  setUp(() => chosen = []);

  Future<void> pumpSheet(
    WidgetTester tester, {
    bool canCall = true,
    bool offersPickup = true,
    double textScale = 1,
  }) {
    tester.view
      ..physicalSize = const Size(360, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    return tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: AreaNotFoundSheet(
              canCall: canCall,
              offersPickup: offersPickup,
              onChosen: chosen.add,
            ),
          ),
        ),
      ),
    );
  }

  Finder icon(HikaIcons icon) => find.byWidgetPredicate(
    (widget) => widget is HikaIcon && widget.icon == icon,
  );

  HikaButtonVariant variant(WidgetTester tester, String label) =>
      tester.widget<HikaButton>(find.widgetWithText(HikaButton, label)).variant;

  group('AreaNotFoundSheet', () {
    testWidgets('should show the pin, the title and the message in order', (
      tester,
    ) async {
      // Act
      await pumpSheet(tester);

      // Assert
      final tops = [
        for (final finder in [
          icon(HikaIcons.pin),
          find.text(_title),
          find.text(_message),
          find.text(_call),
          find.text(_pickup),
          find.text(_back),
        ])
          tester.getTopLeft(finder).dy,
      ];
      expect(tops, orderedEquals([...tops]..sort()));
    });

    testWidgets('should draw each button as designed', (tester) async {
      // Act
      await pumpSheet(tester);

      // Assert
      expect(variant(tester, _call), HikaButtonVariant.primary);
      expect(variant(tester, _pickup), HikaButtonVariant.secondary);
      expect(variant(tester, _back), HikaButtonVariant.text);
      expect(icon(HikaIcons.phone), findsOneWidget);
      expect(icon(HikaIcons.branch), findsOneWidget);
    });

    for (final (label, choice) in [
      (_call, AreaNotFoundChoice.call),
      (_pickup, AreaNotFoundChoice.pickup),
      (_back, AreaNotFoundChoice.back),
    ]) {
      testWidgets('should give ${choice.name} once when «$label» is tapped', (
        tester,
      ) async {
        // Arrange
        await pumpSheet(tester);

        // Act
        await tester.tap(find.text(label));

        // Assert
        expect(chosen, [choice]);
      });
    }

    testWidgets('should show no call button and say only the pickup when it '
        'cannot call', (tester) async {
      // Act
      await pumpSheet(tester, canCall: false);

      // Assert
      expect(find.text(_call), findsNothing);
      expect(find.text(_message), findsNothing);
      expect(find.text(_messageNoPhone), findsOneWidget);
    });

    testWidgets('should show no pickup button when pickup is not offered', (
      tester,
    ) async {
      // Act
      await pumpSheet(tester, offersPickup: false);

      // Assert
      expect(find.text(_pickup), findsNothing);
      expect(find.text(_call), findsOneWidget);
      expect(find.text(_back), findsOneWidget);
    });

    testWidgets('should read the title as a header that names the sheet', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pumpSheet(tester);

      // Assert
      expect(
        tester.getSemantics(find.text(_title)),
        isSemantics(label: _title, isHeader: true, namesRoute: true),
      );
      semantics.dispose();
    });

    for (final canCall in [true, false]) {
      testWidgets('should not overflow at font 1.3 on a 360 wide screen when '
          'the phone is ${canCall ? 'known' : 'not known'}', (tester) async {
        // Act
        await pumpSheet(tester, canCall: canCall, textScale: 1.3);

        // Assert
        expect(tester.takeException(), isNull);
      });
    }
  });
}
