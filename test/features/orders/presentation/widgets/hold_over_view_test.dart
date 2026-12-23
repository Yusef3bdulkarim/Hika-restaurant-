import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/core/widgets/hika_link_button.dart';
import 'package:hika_app/core/widgets/hika_spinner.dart';
import 'package:hika_app/features/orders/presentation/bloc/waiting_transfer_bloc.dart';
import 'package:hika_app/features/orders/presentation/widgets/hold_over_view.dart';

const _title = 'انتهت مدة الحجز';
const _returned = 'ألغي الطلب لعدم وصول صورة الإيصال وأعيدت الأصناف إلى السلة';
const _cartBusy = 'ألغي الطلب لعدم وصول صورة الإيصال والسلة فيها أصناف أخرى';
const _failed = 'ألغي الطلب لعدم وصول صورة الإيصال';
const _backToCart = 'العودة إلى السلة';
const _add = 'إضافة الأصناف إلى السلة';
const _home = 'العودة إلى الرئيسية';
const _paid = 'إذا تم التحويل بالفعل اتصل بالمطعم';
const _call = 'الاتصال بالمطعم';
const _phone = '01012345678';

void main() {
  /// The callbacks called, in order.
  late List<String> taps;

  Future<void> pump(
    WidgetTester tester,
    HoldOverItems items, {
    String? phone = _phone,
    Size size = const Size(400, 900),
    double textScale = 1,
  }) {
    taps = [];
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    return tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: HoldOverView(
            items: items,
            restaurantPhone: phone,
            onBackToCart: () => taps.add('backToCart'),
            onAddToCart: () => taps.add('add'),
            onHome: () => taps.add('home'),
            onCall: () => taps.add('call'),
          ),
        ),
      ),
    );
  }

  /// All the buttons of the view, by their labels.
  List<String> buttons(WidgetTester tester) => [
    ...tester
        .widgetList<HikaButton>(find.byType(HikaButton))
        .map((b) => b.label),
    ...tester
        .widgetList<HikaLinkButton>(find.byType(HikaLinkButton))
        .map((b) => b.label),
  ];

  /// The labels screen readers read when they appear or change.
  List<String> liveLabels() => find.semantics
      .byPredicate(
        (node) => node.getSemanticsData().flagsCollection.isLiveRegion,
      )
      .evaluate()
      .map((node) => node.label)
      .toList();

  const lines = {
    HoldOverItems.pending: _failed,
    HoldOverItems.returned: _returned,
    HoldOverItems.cartBusy: _cartBusy,
    HoldOverItems.failed: _failed,
  };

  group('HoldOverView', () {
    for (final MapEntry(key: items, value: line) in lines.entries) {
      group(items.name, () {
        testWidgets('should show the title and its line', (tester) async {
          // Act
          await pump(tester, items);

          // Assert
          expect(find.text(_title), findsOneWidget);
          expect(find.text(line), findsOneWidget);
        });

        testWidgets('should show the paid line with the call button when '
            'the restaurant has a phone', (tester) async {
          // Act
          await pump(tester, items);

          // Assert
          expect(find.text(_paid), findsOneWidget);
          expect(find.widgetWithText(HikaLinkButton, _call), findsOneWidget);
        });

        testWidgets('should show the paid line with no call button when the '
            'restaurant has no phone', (tester) async {
          // Act
          await pump(tester, items, phone: null);

          // Assert
          expect(find.text(_paid), findsOneWidget);
          expect(find.text(_call), findsNothing);
        });

        testWidgets('should announce the line when it appears', (tester) async {
          // Arrange
          final semantics = tester.ensureSemantics();

          // Act
          await pump(tester, items);

          // Assert
          expect(liveLabels(), [line]);
          semantics.dispose();
        });

        testWidgets('should scroll to the call button with no overflow at '
            '130 % font on 360 x 640', (tester) async {
          // Arrange
          await pump(tester, items, size: const Size(360, 640), textScale: 1.3);

          // Act
          await tester.dragUntilVisible(
            find.text(_call),
            find.byType(SingleChildScrollView),
            const Offset(0, -100),
          );
          await tester.tap(find.text(_call));

          // Assert
          final scrolled = tester
              .state<ScrollableState>(find.byType(Scrollable))
              .position
              .pixels;
          expect(scrolled, greaterThan(0));
          expect(tester.takeException(), isNull);
          expect(taps, ['call']);
        });
      });
    }

    group('pending', () {
      testWidgets('should show a spinner on the add button and home', (
        tester,
      ) async {
        // Act
        await pump(tester, HoldOverItems.pending);

        // Assert
        expect(buttons(tester), [_add, _home, _call]);
        expect(
          tester.widget<HikaButton>(find.byType(HikaButton)).isLoading,
          isTrue,
        );
        expect(find.byType(HikaSpinner), findsOneWidget);
      });

      testWidgets('should call nothing when the add button is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester, HoldOverItems.pending);

        // Act
        await tester.tap(find.byType(HikaButton));

        // Assert
        expect(taps, isEmpty);
      });
    });

    group('returned', () {
      testWidgets('should show back to the cart and no home', (tester) async {
        // Act
        await pump(tester, HoldOverItems.returned);

        // Assert
        expect(buttons(tester), [_backToCart, _call]);
        expect(find.byType(HikaSpinner), findsNothing);
      });

      testWidgets('should call back to the cart once when it is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester, HoldOverItems.returned);

        // Act
        await tester.tap(find.text(_backToCart));

        // Assert
        expect(taps, ['backToCart']);
      });
    });

    for (final items in [HoldOverItems.cartBusy, HoldOverItems.failed]) {
      group(items.name, () {
        testWidgets('should show add to the cart and home', (tester) async {
          // Act
          await pump(tester, items);

          // Assert
          expect(buttons(tester), [_add, _home, _call]);
          expect(find.byType(HikaSpinner), findsNothing);
        });

        testWidgets('should call add once when it is tapped', (tester) async {
          // Arrange
          await pump(tester, items);

          // Act
          await tester.tap(find.text(_add));

          // Assert
          expect(taps, ['add']);
        });

        testWidgets('should call home once when it is tapped', (tester) async {
          // Arrange
          await pump(tester, items);

          // Act
          await tester.tap(find.text(_home));

          // Assert
          expect(taps, ['home']);
        });
      });
    }

    testWidgets('should read the title as a header', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester, HoldOverItems.returned);

      // Assert
      expect(
        tester.getSemantics(find.text(_title)),
        matchesSemantics(label: _title, isHeader: true),
      );
      semantics.dispose();
    });
  });
}
