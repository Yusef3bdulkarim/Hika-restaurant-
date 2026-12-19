import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/core/widgets/qty_stepper.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_bottom_bar.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));

  /// Pumps [ItemBottomBar] at the bottom of a screen and records what it
  /// reports in the given lists.
  Future<void> pump(
    WidgetTester tester, {
    int qty = 1,
    int total = 120,
    int missing = 0,
    List<int>? qtys,
    List<String>? taps,
    bool canAdd = true,
    bool isEdit = false,
    double textScale = 1,
  }) => tester.pumpWidget(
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
        body: Align(
          alignment: Alignment.bottomCenter,
          child: ItemBottomBar(
            qty: qty,
            total: total,
            missing: missing,
            onQtyChanged: (value) => qtys?.add(value),
            onAdd: canAdd ? () => taps?.add('add') : null,
            onMissingTap: () => taps?.add('missing'),
            isEdit: isEdit,
          ),
        ),
      ),
    ),
  );

  Finder plus() => find.bySemanticsLabel(l10n.qtyIncrease);
  Finder minus() => find.bySemanticsLabel(l10n.qtyDecrease);
  String addText(int total) =>
      l10n.buttonWithPrice(l10n.itemAddToCart, l10n.money(total));

  group('ItemBottomBar', () {
    group('ready', () {
      testWidgets('should show the add label with the total', (tester) async {
        // Act
        await pump(tester, total: 240);

        // Assert
        expect(find.bySemanticsLabel(addText(240)), findsOneWidget);
        expect(find.text(l10n.itemAddMissing(1)), findsNothing);
      });

      testWidgets('should call onAdd when the add button is tapped', (
        tester,
      ) async {
        // Arrange
        final taps = <String>[];
        await pump(tester, taps: taps);

        // Act
        await tester.tap(find.byType(HikaButton));
        await tester.pump();

        // Assert
        expect(taps, ['add']);
      });

      testWidgets('should do nothing on tap when onAdd is null', (
        tester,
      ) async {
        // Arrange
        final taps = <String>[];
        await pump(tester, taps: taps, canAdd: false);

        // Act
        await tester.tap(find.byType(HikaButton));
        await tester.pump();

        // Assert
        expect(taps, isEmpty);
      });
    });

    group('missing', () {
      testWidgets('should show what is missing instead of the add label', (
        tester,
      ) async {
        // Act
        await pump(tester, missing: 2);

        // Assert
        expect(find.text(l10n.itemAddMissing(2)), findsOneWidget);
        expect(find.byType(HikaButton), findsNothing);
      });

      testWidgets('should call onMissingTap and not onAdd when tapped', (
        tester,
      ) async {
        // Arrange
        final taps = <String>[];
        await pump(tester, missing: 1, taps: taps);

        // Act
        await tester.tap(find.text(l10n.itemAddMissing(1)));
        await tester.pump();

        // Assert
        expect(taps, ['missing']);
      });
    });

    group('edit', () {
      testWidgets('should show the save label with the total when editing', (
        tester,
      ) async {
        // Act
        await pump(tester, total: 240, isEdit: true);

        // Assert
        expect(
          find.bySemanticsLabel(
            l10n.buttonWithPrice(l10n.itemSaveEdit, l10n.money(240)),
          ),
          findsOneWidget,
        );
      });

      testWidgets('should call onAdd when the save button is tapped', (
        tester,
      ) async {
        // Arrange
        final taps = <String>[];
        await pump(tester, taps: taps, isEdit: true);

        // Act
        await tester.tap(find.byType(HikaButton));
        await tester.pump();

        // Assert
        expect(taps, ['add']);
      });

      testWidgets('should name the missing flavor when editing without it', (
        tester,
      ) async {
        // Act
        await pump(tester, missing: 1, isEdit: true);

        // Assert
        expect(find.text(l10n.itemAddMissing(1)), findsOneWidget);
        expect(find.byType(HikaButton), findsNothing);
      });

      for (final missing in [0, 1]) {
        testWidgets(
          'should not overflow at font 1.3 and 360 wide when editing and missing is $missing',
          (tester) async {
            // Arrange
            tester.view.physicalSize = const Size(360, 640);
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.reset);

            // Act
            await pump(
              tester,
              qty: maxLineQty,
              total: 25000,
              missing: missing,
              isEdit: true,
              textScale: 1.3,
            );

            // Assert
            expect(tester.takeException(), isNull);
          },
        );
      }
    });

    group('stepper', () {
      testWidgets('should show the quantity of the state', (tester) async {
        // Act
        await pump(tester, qty: 3);

        // Assert
        expect(find.bySemanticsLabel(l10n.qtyValue('3')), findsOneWidget);
      });

      testWidgets('should report qty + 1 when plus is tapped', (tester) async {
        // Arrange
        final qtys = <int>[];
        await pump(tester, qty: 2, qtys: qtys);

        // Act
        await tester.tap(plus());
        await tester.pump();

        // Assert
        expect(qtys, [3]);
      });

      testWidgets('should report qty - 1 when minus is tapped', (tester) async {
        // Arrange
        final qtys = <int>[];
        await pump(tester, qty: 2, qtys: qtys);

        // Act
        await tester.tap(minus());
        await tester.pump();

        // Assert
        expect(qtys, [1]);
      });

      testWidgets('should not report when plus is tapped at the max', (
        tester,
      ) async {
        // Arrange
        final qtys = <int>[];
        await pump(tester, qty: maxLineQty, qtys: qtys);

        // Act
        await tester.tap(plus());
        await tester.pump();

        // Assert
        expect(qtys, isEmpty);
      });

      testWidgets('should not report when minus is tapped at 1', (
        tester,
      ) async {
        // Arrange
        final qtys = <int>[];
        await pump(tester, qtys: qtys);

        // Act
        await tester.tap(minus());
        await tester.pump();

        // Assert
        expect(qtys, isEmpty);
      });
    });

    group('layout', () {
      testWidgets('should put the stepper and the button in one row', (
        tester,
      ) async {
        // Act
        await pump(tester);

        // Assert
        final stepper = tester.getRect(find.byType(QtyStepper));
        final button = tester.getRect(find.byType(HikaButton));
        expect(stepper.center.dy, closeTo(button.center.dy, 1));
      });

      testWidgets('should put the stepper above the button at font 1.3', (
        tester,
      ) async {
        // Act
        await pump(tester, textScale: 1.3);

        // Assert
        final stepper = tester.getRect(find.byType(QtyStepper));
        final button = tester.getRect(find.byType(HikaButton));
        expect(stepper.bottom, lessThanOrEqualTo(button.top));
      });

      for (final missing in [0, 3]) {
        testWidgets(
          'should not overflow at font 1.3 on a narrow screen when missing is $missing',
          (tester) async {
            // Arrange
            tester.view.physicalSize = const Size(320, 640);
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.reset);

            // Act
            await pump(
              tester,
              qty: maxLineQty,
              total: 25000,
              missing: missing,
              textScale: 1.3,
            );

            // Assert
            expect(tester.takeException(), isNull);
          },
        );
      }
    });
  });
}
