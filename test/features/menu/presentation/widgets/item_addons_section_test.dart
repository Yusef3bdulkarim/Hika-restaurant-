import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_check_row.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_addons_section.dart';

const _addons = [
  Addon(id: 'cheese', name: 'جبنة زيادة', price: 30),
  Addon(id: 'olives', name: 'زيتون', price: 10),
  Addon(id: 'pepper', name: 'فلفل', price: 10),
  Addon(id: 'mushroom', name: 'مشروم', price: 25),
  Addon(id: 'sausage', name: 'سجق', price: 35),
  Addon(id: 'corn', name: 'ذرة', price: 15),
];

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));

  /// Pumps the section and returns the add-on ids it reported.
  Future<List<String>> pump(
    WidgetTester tester, {
    List<Addon> addons = _addons,
    Set<String> selected = const {},
    double textScale = 1,
  }) async {
    final toggled = <String>[];
    await tester.pumpWidget(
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
            child: ItemAddonsSection(
              addons: addons,
              selected: selected,
              onToggled: toggled.add,
            ),
          ),
        ),
      ),
    );
    return toggled;
  }

  /// The row of an add-on, by its name.
  Finder row(String name) =>
      find.ancestor(of: find.text(name), matching: find.byType(HikaCheckRow));

  Finder rows() => find.byType(HikaCheckRow);

  /// Only the more row draws a chevron.
  Finder chevron() => find.byWidgetPredicate(
    (w) => w is HikaIcon && w.icon == HikaIcons.chevronDown,
  );

  group('ItemAddonsSection', () {
    testWidgets('should show the title with the optional tag', (tester) async {
      // Act
      await pump(tester);

      // Assert
      expect(find.text(l10n.itemAddonsTitle), findsOneWidget);
      expect(find.text(l10n.itemOptional), findsOneWidget);
    });

    testWidgets('should read the title as a header', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester);

      // Assert
      expect(
        tester.getSemantics(find.text(l10n.itemAddonsTitle)),
        isSemantics(isHeader: true),
      );
      semantics.dispose();
    });

    testWidgets('should show each add-on with its price after a plus', (
      tester,
    ) async {
      // Act
      await pump(tester, addons: _addons.take(2).toList());

      // Assert
      expect(
        tester.widget<HikaCheckRow>(row('جبنة زيادة')).trailing,
        l10n.itemAddonPrice(l10n.money(30)),
      );
      expect(
        tester.widget<HikaCheckRow>(row('زيتون')).trailing,
        l10n.itemAddonPrice(l10n.money(10)),
      );
    });

    group('collapsed', () {
      testWidgets('should show every row and no more row when there are 4', (
        tester,
      ) async {
        // Act
        await pump(tester, addons: _addons.take(4).toList());

        // Assert
        expect(rows(), findsNWidgets(4));
        expect(chevron(), findsNothing);
      });

      testWidgets('should show the first 4 rows when there are 6', (
        tester,
      ) async {
        // Act
        await pump(tester);

        // Assert
        expect(rows(), findsNWidgets(ItemAddonsSection.collapsedCount));
        for (final addon in _addons.take(4)) {
          expect(find.text(addon.name), findsOneWidget);
        }
        expect(find.text('سجق'), findsNothing);
        expect(find.text('ذرة'), findsNothing);
      });

      testWidgets('should count the hidden add-ons on the more row', (
        tester,
      ) async {
        // Act
        await pump(tester);

        // Assert
        expect(find.text(l10n.itemAddonsMore(2)), findsOneWidget);
      });

      testWidgets('should read the more row as a collapsed button', (
        tester,
      ) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester);

        // Assert
        expect(
          tester.getSemantics(find.bySemanticsLabel(l10n.itemAddonsMore(2))),
          isSemantics(
            isButton: true,
            hasEnabledState: true,
            isEnabled: true,
            hasExpandedState: true,
            isExpanded: false,
            hasTapAction: true,
          ),
        );
        semantics.dispose();
      });
    });

    group('expanded', () {
      testWidgets('should show all 6 rows when the more row is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester);

        // Act
        await tester.tap(find.text(l10n.itemAddonsMore(2)));
        await tester.pump();

        // Assert
        expect(rows(), findsNWidgets(6));
        expect(find.text('سجق'), findsOneWidget);
        expect(find.text('ذرة'), findsOneWidget);
      });

      testWidgets('should hide the more row once it is tapped', (tester) async {
        // Arrange
        await pump(tester);

        // Act
        await tester.tap(find.text(l10n.itemAddonsMore(2)));
        await tester.pump();

        // Assert
        expect(find.text(l10n.itemAddonsMore(2)), findsNothing);
      });

      testWidgets('should report nothing when the more row is tapped', (
        tester,
      ) async {
        // Arrange
        final toggled = await pump(tester);

        // Act
        await tester.tap(find.text(l10n.itemAddonsMore(2)));
        await tester.pump();

        // Assert
        expect(toggled, isEmpty);
      });
    });

    group('start', () {
      testWidgets('should show all 6 rows when the 5th add-on is selected', (
        tester,
      ) async {
        // Act
        await pump(tester, selected: const {'sausage'});

        // Assert
        expect(rows(), findsNWidgets(6));
        expect(chevron(), findsNothing);
      });

      testWidgets('should stay collapsed when only the first 4 are selected', (
        tester,
      ) async {
        // Act
        await pump(
          tester,
          selected: const {'cheese', 'olives', 'pepper', 'mushroom'},
        );

        // Assert
        expect(rows(), findsNWidgets(ItemAddonsSection.collapsedCount));
        expect(find.text(l10n.itemAddonsMore(2)), findsOneWidget);
      });

      testWidgets('should stay open when the 5th add-on is unchecked later', (
        tester,
      ) async {
        // Arrange
        await pump(tester, selected: const {'sausage'});

        // Act
        await pump(tester);

        // Assert
        expect(rows(), findsNWidgets(6));
      });

      testWidgets('should stay collapsed when an add-on is checked later', (
        tester,
      ) async {
        // Arrange
        await pump(tester);

        // Act
        await pump(tester, selected: const {'sausage'});

        // Assert
        expect(rows(), findsNWidgets(ItemAddonsSection.collapsedCount));
      });
    });

    group('checked', () {
      testWidgets('should check the rows of the selected add-ons', (
        tester,
      ) async {
        // Act
        await pump(tester, selected: const {'olives', 'mushroom'});

        // Assert
        for (final name in ['زيتون', 'مشروم']) {
          expect(tester.widget<HikaCheckRow>(row(name)).value, isTrue);
        }
      });

      testWidgets('should leave the other rows unchecked', (tester) async {
        // Act
        await pump(tester, selected: const {'olives', 'mushroom'});

        // Assert
        for (final name in ['جبنة زيادة', 'فلفل']) {
          expect(tester.widget<HikaCheckRow>(row(name)).value, isFalse);
        }
      });

      testWidgets(
        'should check a selected add-on when it is past the first 4',
        (tester) async {
          // Act
          await pump(tester, selected: const {'corn'});

          // Assert
          expect(tester.widget<HikaCheckRow>(row('ذرة')).value, isTrue);
        },
      );
    });

    group('toggle', () {
      testWidgets('should report the id when an unchecked row is tapped', (
        tester,
      ) async {
        // Arrange
        final toggled = await pump(tester);

        // Act
        await tester.tap(find.text('فلفل'));
        await tester.pump();

        // Assert
        expect(toggled, ['pepper']);
      });

      testWidgets('should report the id when a checked row is tapped', (
        tester,
      ) async {
        // Arrange
        final toggled = await pump(tester, selected: const {'cheese'});

        // Act
        await tester.tap(find.text('جبنة زيادة'));
        await tester.pump();

        // Assert
        expect(toggled, ['cheese']);
      });

      testWidgets('should report the id when a row shown by expand is tapped', (
        tester,
      ) async {
        // Arrange
        final toggled = await pump(tester);
        await tester.tap(find.text(l10n.itemAddonsMore(2)));
        await tester.pump();

        // Act
        await tester.tap(find.text('سجق'));
        await tester.pump();

        // Assert
        expect(toggled, ['sausage']);
      });
    });

    for (final expand in [false, true]) {
      testWidgets(
        'should not overflow at font 1.3 on a narrow screen when expanded is $expand',
        (tester) async {
          // Arrange
          tester.view.physicalSize = const Size(312, 900);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          // Act: 360 wide less the sheet padding, with a long checked name.
          await pump(
            tester,
            addons: const [
              Addon(
                id: 'long',
                name: 'جبنة موتزاريلا وشيدر زيادة',
                price: 1250,
              ),
              ..._addons,
            ],
            selected: const {'long'},
            textScale: 1.3,
          );
          if (expand) {
            await tester.tap(find.text(l10n.itemAddonsMore(3)));
            await tester.pump();
          }

          // Assert
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
