import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_badge.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_pressable.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_flavors_section.dart';

const _group = FlavorGroup(
  count: 4,
  options: [
    FlavorOption(id: 'marg', name: 'مارجريتا'),
    FlavorOption(id: 'veg', name: 'خضار'),
    FlavorOption(id: 'pep', name: 'بيبروني'),
  ],
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));
  const colors = HikaColors.light;

  /// Pumps the section and returns the flavor ids it reported, added then
  /// removed.
  Future<({List<String> added, List<String> removed})> pump(
    WidgetTester tester, {
    FlavorGroup group = _group,
    Map<String, int> counts = const {},
    int? missing,
    double textScale = 1,
    bool reducedMotion = false,
  }) async {
    final added = <String>[];
    final removed = <String>[];
    final picked = counts.values.fold(0, (sum, n) => sum + n);
    await tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: reducedMotion,
          ),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: ItemFlavorsSection(
              group: group,
              counts: counts,
              missing: missing ?? group.count - picked,
              onAdded: added.add,
              onRemoved: removed.add,
            ),
          ),
        ),
      ),
    );
    return (added: added, removed: removed);
  }

  Finder button(String label) => find.byWidgetPredicate(
    (w) => w is HikaPressable && w.semanticLabel == label,
  );

  Finder plus(String name) => button(l10n.itemFlavorIncrease(name));

  Finder minus(String name) => button(l10n.itemFlavorDecrease(name));

  /// The pick dots: the only primary circles.
  Finder dots() => find.byWidgetPredicate(
    (w) =>
        w is Container &&
        w.decoration is BoxDecoration &&
        (w.decoration! as BoxDecoration).shape == BoxShape.circle &&
        (w.decoration! as BoxDecoration).color == colors.primary,
  );

  Color? textColor(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!.color;

  /// The nearest box drawn around [text].
  BoxDecoration boxAround(WidgetTester tester, String text) =>
      tester
              .widget<DecoratedBox>(
                find
                    .ancestor(
                      of: find.text(text),
                      matching: find.byType(DecoratedBox),
                    )
                    .first,
              )
              .decoration
          as BoxDecoration;

  /// The scale of the progress box.
  double boxScale(WidgetTester tester) => tester
      .widget<ScaleTransition>(
        find.ancestor(
          of: find.text(l10n.itemFlavorsProgress(0, 4)),
          matching: find.byType(ScaleTransition),
        ),
      )
      .scale
      .value;

  group('ItemFlavorsSection', () {
    group('header', () {
      testWidgets('should show the title, the pick count and the tag', (
        tester,
      ) async {
        // Act
        await pump(tester);

        // Assert
        expect(find.text(l10n.itemFlavorsTitle), findsOneWidget);
        expect(find.text(l10n.itemFlavorsPick(4)), findsOneWidget);
        expect(find.text(l10n.itemRequired), findsOneWidget);
      });

      testWidgets('should read the title as a header', (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester);

        // Assert
        expect(
          tester.getSemantics(find.text(l10n.itemFlavorsTitle)),
          isSemantics(isHeader: true),
        );
        semantics.dispose();
      });

      testWidgets(
        'should turn the title and tag red when flavors are missing',
        (tester) async {
          // Act
          await pump(tester, counts: const {'marg': 1});

          // Assert
          expect(textColor(tester, l10n.itemFlavorsTitle), colors.errorFg);
          expect(
            tester.widget<HikaBadge>(find.byType(HikaBadge)).tone,
            HikaBadgeTone.error,
          );
        },
      );

      testWidgets('should keep the title and tag plain when complete', (
        tester,
      ) async {
        // Act
        await pump(tester, counts: const {'marg': 4});

        // Assert
        expect(textColor(tester, l10n.itemFlavorsTitle), colors.textPrimary);
        expect(
          tester.widget<HikaBadge>(find.byType(HikaBadge)).tone,
          HikaBadgeTone.neutral,
        );
      });
    });

    group('progress', () {
      for (final missing in [1, 2, 3]) {
        testWidgets('should show what is left when $missing are missing', (
          tester,
        ) async {
          // Act
          await pump(tester, counts: {'marg': 4 - missing});

          // Assert
          expect(
            find.text(l10n.itemFlavorsProgress(4 - missing, 4)),
            findsOneWidget,
          );
          expect(find.text(l10n.itemFlavorsMissing(missing)), findsOneWidget);
          expect(find.text(l10n.itemFlavorsRepeat), findsNothing);
        });
      }

      testWidgets('should show the repeat line when complete', (tester) async {
        // Act
        await pump(tester, counts: const {'marg': 2, 'veg': 2});

        // Assert
        expect(find.text(l10n.itemFlavorsProgress(4, 4)), findsOneWidget);
        expect(find.text(l10n.itemFlavorsRepeat), findsOneWidget);
      });

      testWidgets('should draw the box red when flavors are missing', (
        tester,
      ) async {
        // Act
        await pump(tester);

        // Assert
        expect(
          boxAround(tester, l10n.itemFlavorsProgress(0, 4)).color,
          colors.errorBg,
        );
      });

      testWidgets('should draw the box tinted when complete', (tester) async {
        // Act
        await pump(tester, counts: const {'marg': 4});

        // Assert
        expect(
          boxAround(tester, l10n.itemFlavorsProgress(4, 4)).color,
          colors.primaryTint,
        );
      });
    });

    group('rows', () {
      testWidgets('should show only the plus when a flavor is not picked', (
        tester,
      ) async {
        // Act
        await pump(tester);

        // Assert
        expect(plus('خضار'), findsOneWidget);
        expect(minus('خضار'), findsNothing);
        expect(dots(), findsNothing);
      });

      testWidgets(
        'should show the count and the minus once a flavor is picked',
        (tester) async {
          // Act
          await pump(tester, counts: const {'veg': 2});

          // Assert
          expect(find.text(formatNumber(2)), findsOneWidget);
          expect(minus('خضار'), findsOneWidget);
          expect(minus('مارجريتا'), findsNothing);
        },
      );

      testWidgets('should draw one dot per pick', (tester) async {
        // Act
        await pump(tester, counts: const {'veg': 2, 'pep': 1});

        // Assert
        expect(dots(), findsNWidgets(3));
      });

      testWidgets('should read the count with the flavor name', (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, counts: const {'veg': 2});

        // Assert
        expect(
          find.bySemanticsLabel(l10n.itemFlavorCount('خضار', 2)),
          findsOneWidget,
        );
        semantics.dispose();
      });

      testWidgets('should tint the row of a picked flavor', (tester) async {
        // Act
        await pump(tester, counts: const {'veg': 1});

        // Assert
        expect(boxAround(tester, 'خضار').color, colors.primaryTint);
        expect(boxAround(tester, 'مارجريتا').color, isNull);
      });
    });

    group('tap', () {
      testWidgets('should report the id when a plus is tapped', (tester) async {
        // Arrange
        final reported = await pump(tester);

        // Act
        await tester.tap(plus('بيبروني'));
        await tester.pump();

        // Assert
        expect(reported.added, ['pep']);
        expect(reported.removed, isEmpty);
      });

      testWidgets('should report the id when a minus is tapped', (
        tester,
      ) async {
        // Arrange
        final reported = await pump(tester, counts: const {'veg': 1});

        // Act
        await tester.tap(minus('خضار'));
        await tester.pump();

        // Assert
        expect(reported.removed, ['veg']);
        expect(reported.added, isEmpty);
      });
    });

    group('max', () {
      const full = {'marg': 3, 'veg': 1};

      testWidgets('should still report a plus tapped at the max', (
        tester,
      ) async {
        // Arrange
        final reported = await pump(tester, counts: full);

        // Act
        await tester.tap(plus('بيبروني'));
        await tester.pump();

        // Assert
        expect(reported.added, ['pep']);
      });

      testWidgets('should give the plus the max hint at the max', (
        tester,
      ) async {
        // Act
        await pump(tester, counts: full);

        // Assert
        expect(
          tester.widget<HikaPressable>(plus('بيبروني')).semanticHint,
          l10n.itemFlavorsMax(4),
        );
      });

      testWidgets('should give the plus no hint below the max', (tester) async {
        // Act
        await pump(tester, counts: const {'marg': 3});

        // Assert
        expect(
          tester.widget<HikaPressable>(plus('بيبروني')).semanticHint,
          isNull,
        );
      });

      testWidgets('should fade the plus icons at the max', (tester) async {
        // Act
        await pump(tester, counts: full);

        // Assert
        final icons = tester.widgetList<HikaIcon>(
          find.byWidgetPredicate(
            (w) => w is HikaIcon && w.icon == HikaIcons.plus,
          ),
        );
        expect(icons.map((i) => i.color), everyElement(colors.borderStrong));
      });

      testWidgets('should fade the names of unpicked flavors at the max', (
        tester,
      ) async {
        // Act
        await pump(tester, counts: full);

        // Assert
        expect(textColor(tester, 'بيبروني'), colors.textSecondary);
        expect(textColor(tester, 'خضار'), colors.textPrimary);
      });
    });

    group('flash', () {
      testWidgets('should scale the progress box up then back', (tester) async {
        // Arrange
        await pump(tester);
        final section = tester.state<ItemFlavorsSectionState>(
          find.byType(ItemFlavorsSection),
        );

        // Act
        section.flash();
        await tester.pump();
        await tester.pump(ItemFlavorsSection.flashDuration ~/ 4);
        final mid = boxScale(tester);
        await tester.pumpAndSettle();

        // Assert
        expect(mid, greaterThan(1));
        expect(boxScale(tester), 1);
      });

      testWidgets('should not move the box with reduced motion', (
        tester,
      ) async {
        // Arrange
        await pump(tester, reducedMotion: true);
        final section = tester.state<ItemFlavorsSectionState>(
          find.byType(ItemFlavorsSection),
        );

        // Act
        section.flash();
        await tester.pump();
        await tester.pump(ItemFlavorsSection.flashDuration ~/ 4);

        // Assert
        expect(boxScale(tester), 1);
        expect(tester.hasRunningAnimations, isFalse);
      });
    });

    for (final counts in [
      const {'long': 1},
      const {'long': 4},
    ]) {
      testWidgets(
        'should not overflow at font 1.3 on a narrow screen when picked is ${counts.values.first}',
        (tester) async {
          // Arrange
          tester.view.physicalSize = const Size(312, 900);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          // Act: 360 wide less the sheet padding, with a long picked name.
          await pump(
            tester,
            group: FlavorGroup(
              count: 4,
              options: [
                const FlavorOption(id: 'long', name: 'سوبر سوبريم بالجبنة'),
                ..._group.options,
              ],
            ),
            counts: counts,
            textScale: 1.3,
          );

          // Assert
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
