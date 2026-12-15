import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_badge.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_icon_button.dart';
import 'package:hika_app/core/widgets/hika_network_image.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/domain/entities/search_results.dart';
import 'package:hika_app/features/menu/domain/utils/search_text.dart';
import 'package:hika_app/features/menu/presentation/widgets/highlighted_text.dart';
import 'package:hika_app/features/menu/presentation/widgets/meal_search_row.dart';

const _name = 'وجبة الفرد';
const _components = 'صاروخ فراخ وباكيت بطاطس وصوص رانش';
const _plusLabel = 'اختيار مكونات وجبة الفرد';

/// «الف» in «وجبة الفرد».
const List<MatchRange> _nameMatch = [(start: 5, end: 8)];

MenuItem _item(String id, String name, {bool soldOut = false}) => MenuItem(
  id: id,
  categoryId: 'cat',
  name: name,
  price: 50,
  isBestSeller: false,
  isNew: false,
  soldOut: soldOut,
);

MealSlot _slot(MenuItem item) {
  final option = MealOption(item: item, priceDiff: 0);
  return MealSlot(
    name: 'slot',
    fixed: true,
    options: [option],
    defaultOption: option,
  );
}

final _slots = [
  _slot(_item('r', 'صاروخ فراخ')),
  _slot(_item('f', 'باكيت بطاطس')),
  _slot(_item('s', 'صوص رانش')),
];

Meal _meal({
  String name = _name,
  int? oldPrice = 180,
  bool soldOut = false,
  List<MealSlot>? slots,
}) => Meal(
  id: 'single',
  name: name,
  price: 160,
  oldPrice: oldPrice,
  soldOut: soldOut,
  slots: slots ?? _slots,
);

/// A hit on [meal]: [components] maps a component's index to its matches,
/// the other components have none.
MealHit _hit(
  Meal meal, {
  List<MatchRange> name = const [],
  Map<int, List<MatchRange>> components = const {},
}) => MealHit(
  meal: meal,
  nameRanges: name,
  componentRanges: [
    for (var i = 0; i < meal.slots.length; i++) components[i] ?? const [],
  ],
);

void main() {
  const colors = HikaColors.light;
  final l10n = lookupAppLocalizations(const Locale('ar'));
  final saving = 'توفير ${l10n.money(20)}';

  Future<void> pump(WidgetTester tester, MealHit hit, {VoidCallback? onTap}) =>
      tester.pumpWidget(
        MaterialApp(
          theme: HikaTheme.light(),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          // In a list, as on the Search page: the row is as tall as its
          // content.
          home: ListView(
            children: [MealSearchRow(hit: hit, onTap: onTap ?? () {})],
          ),
        ),
      );

  Text textOf(WidgetTester tester, Finder finder) =>
      tester.widget<Text>(finder);

  Finder highlighted(int index) => find.descendant(
    of: find.byType(HighlightedText).at(index),
    matching: find.byType(Text),
  );

  /// The name is the first highlighted text, the components the second.
  Finder name() => highlighted(0);
  Finder components() => highlighted(1);

  List<(String?, Color?)> pieces(WidgetTester tester, Finder finder) => [
    for (final span
        in (textOf(tester, finder).textSpan! as TextSpan).children!
            .cast<TextSpan>())
      (span.text, span.style?.color),
  ];

  Finder thumb() => find.byType(HikaNetworkImage);
  Finder plus() => find.byType(HikaIconButton);

  group('MealSearchRow', () {
    group('text', () {
      testWidgets('should show the name on 2 lines at most in textPrimary', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _hit(_meal()));

        // Assert
        final text = textOf(tester, name());
        expect(text.data, _name);
        expect((text.maxLines, text.overflow), (2, TextOverflow.ellipsis));
        expect(text.style!.color, colors.textPrimary);
      });

      testWidgets('should join the default components with و on one line', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _hit(_meal()));

        // Assert
        final text = textOf(tester, components());
        expect(text.data, _components);
        expect((text.maxLines, text.overflow), (1, TextOverflow.ellipsis));
        expect(text.style!.color, colors.textSecondary);
      });

      testWidgets('should show the one component alone when one slot', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _hit(_meal(slots: [_slots.first])));

        // Assert
        expect(textOf(tester, components()).data, 'صاروخ فراخ');
      });

      testWidgets('should show no components line when it has no slots', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _hit(_meal(slots: const [])));

        // Assert
        expect(find.byType(HighlightedText), findsOneWidget);
        expect(find.text(l10n.money(160)), findsOneWidget);
      });

      testWidgets('should not overflow when the name is long and the row is '
          'narrow', (tester) async {
        // Arrange
        await tester.binding.setSurfaceSize(const Size(320, 600));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        // Act
        await pump(
          tester,
          _hit(_meal(name: 'وجبة العيلة الكبيرة مع بطاطس وصوص ومشروبات')),
        );

        // Assert
        expect(tester.takeException(), isNull);
        expect(find.byType(HikaBadge), findsOneWidget);
      });
    });

    group('matches', () {
      testWidgets('should show the name and the components as plain text when '
          'the hit has no matches', (tester) async {
        // Arrange + Act
        await pump(tester, _hit(_meal()));

        // Assert
        expect(textOf(tester, name()).textSpan, isNull);
        expect(textOf(tester, components()).textSpan, isNull);
      });

      testWidgets('should show the matched part of the name in primary', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _hit(_meal(), name: _nameMatch));

        // Assert
        expect(pieces(tester, name()), [
          ('وجبة ', null),
          ('الف', colors.primary),
          ('رد', null),
        ]);
        expect(textOf(tester, components()).textSpan, isNull);
      });

      testWidgets('should show the match in primary where it is when it is in '
          'the first component', (tester) async {
        // Arrange: «فرا» in «صاروخ فراخ».
        final hit = _hit(
          _meal(),
          components: {
            0: [(start: 6, end: 9)],
          },
        );

        // Act
        await pump(tester, hit);

        // Assert
        expect(pieces(tester, components()), [
          ('صاروخ ', null),
          ('فرا', colors.primary),
          ('خ وباكيت بطاطس وصوص رانش', null),
        ]);
        expect(textOf(tester, name()).textSpan, isNull);
      });

      testWidgets('should move the match to its place in the line when it is '
          'in the second component', (tester) async {
        // Arrange: «بطا» in «باكيت بطاطس».
        final hit = _hit(
          _meal(),
          components: {
            1: [(start: 6, end: 9)],
          },
        );

        // Act
        await pump(tester, hit);

        // Assert
        expect(pieces(tester, components()), [
          ('صاروخ فراخ وباكيت ', null),
          ('بطا', colors.primary),
          ('طس وصوص رانش', null),
        ]);
      });

      testWidgets('should move the match to its place in the line when it is '
          'in the third component', (tester) async {
        // Arrange: «ران» in «صوص رانش».
        final hit = _hit(
          _meal(),
          components: {
            2: [(start: 4, end: 7)],
          },
        );

        // Act
        await pump(tester, hit);

        // Assert
        expect(pieces(tester, components()), [
          ('صاروخ فراخ وباكيت بطاطس وصوص ', null),
          ('ران', colors.primary),
          ('ش', null),
        ]);
      });

      testWidgets('should show every match in line order when more than one '
          'component matches', (tester) async {
        // Arrange: «صا» in «صاروخ فراخ», «صو» in «صوص رانش».
        final hit = _hit(
          _meal(),
          components: {
            0: [(start: 0, end: 2)],
            2: [(start: 0, end: 2)],
          },
        );

        // Act
        await pump(tester, hit);

        // Assert
        expect(pieces(tester, components()), [
          ('صا', colors.primary),
          ('روخ فراخ وباكيت بطاطس و', null),
          ('صو', colors.primary),
          ('ص رانش', null),
        ]);
      });
    });

    group('price', () {
      testWidgets(
        'should show the price in positiveDeep and the old price struck when it has an old price',
        (tester) async {
          // Arrange + Act
          await pump(tester, _hit(_meal()));

          // Assert
          final price = textOf(tester, find.text(l10n.money(160)));
          expect(price.style!.color, colors.positiveDeep);
          final old = textOf(tester, find.text(l10n.money(180)));
          expect(old.style!.decoration, TextDecoration.lineThrough);
          expect(old.style!.color, colors.textSecondary);
        },
      );

      testWidgets(
        'should show the price in textPrimary and no old price when it has no old price',
        (tester) async {
          // Arrange + Act
          await pump(tester, _hit(_meal(oldPrice: null)));

          // Assert
          final price = textOf(tester, find.text(l10n.money(160)));
          expect(price.style!.color, colors.textPrimary);
          expect(find.text(l10n.money(180)), findsNothing);
        },
      );

      testWidgets('should put the price on the thumb bottom line', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _hit(_meal()));

        // Assert
        expect(
          tester.getBottomLeft(find.text(l10n.money(160))).dy,
          tester.getBottomLeft(thumb()).dy,
        );
      });
    });

    group('saving', () {
      testWidgets(
        'should show a positive saving badge when it has an old price',
        (tester) async {
          // Arrange + Act
          await pump(tester, _hit(_meal()));

          // Assert
          final badge = tester.widget<HikaBadge>(find.byType(HikaBadge));
          expect((badge.label, badge.tone), (saving, HikaBadgeTone.positive));
        },
      );

      testWidgets('should put the badge 8 after the name on its first line', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _hit(_meal()));

        // Assert: RTL, so the badge is on the left of the name.
        expect(
          tester.getTopRight(find.byType(HikaBadge)),
          tester.getTopLeft(name()) - const Offset(8, 0),
        );
      });

      testWidgets('should keep the badge beside the name when the name is '
          'short', (tester) async {
        // Arrange + Act
        await pump(tester, _hit(_meal()));

        // Assert: RTL, the row end is its left side, 16 of padding in.
        expect(
          tester.getTopLeft(find.byType(HikaBadge)).dx,
          greaterThan(tester.getTopLeft(find.byType(MealSearchRow)).dx + 16),
        );
      });

      testWidgets('should show no badge when it has no old price', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _hit(_meal(oldPrice: null)));

        // Assert
        expect(find.byType(HikaBadge), findsNothing);
      });
    });

    group('thumb', () {
      testWidgets('should be a 96 square that the photo fills', (tester) async {
        // Arrange + Act
        await pump(tester, _hit(_meal()));

        // Assert
        expect(tester.getSize(thumb()), const Size.square(96));
        expect(tester.widget<HikaNetworkImage>(thumb()).inset, 0);
      });

      testWidgets('should show the no photo placeholder when url is null', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _hit(_meal()));

        // Assert
        final icon = tester.widget<HikaIcon>(
          find.descendant(of: thumb(), matching: find.byType(HikaIcon)),
        );
        expect(icon.icon, HikaIcons.oven);
        expect(
          find.descendant(of: thumb(), matching: find.text(_name)),
          findsOneWidget,
        );
      });

      testWidgets('should not fade the thumb when available', (tester) async {
        // Arrange + Act
        await pump(tester, _hit(_meal()));

        // Assert
        expect(
          find.ancestor(of: thumb(), matching: find.byType(Opacity)),
          findsNothing,
        );
      });
    });

    group('plus', () {
      testWidgets('should show a plus named after the meal', (tester) async {
        // Arrange + Act
        await pump(tester, _hit(_meal()));

        // Assert
        final button = tester.widget<HikaIconButton>(plus());
        expect(
          (button.icon, button.semanticLabel),
          (HikaIcons.plus, _plusLabel),
        );
      });

      testWidgets('should put the plus on the thumb bottom end corner 12 past '
          'it', (tester) async {
        // Arrange + Act
        await pump(tester, _hit(_meal()));

        // Assert: RTL, so the end side is the left.
        expect(
          tester.getBottomLeft(plus()),
          tester.getBottomLeft(thumb()) + const Offset(-12, 12),
        );
      });

      testWidgets('should call onTap once when the plus is tapped', (
        tester,
      ) async {
        // Arrange
        var taps = 0;
        await pump(tester, _hit(_meal()), onTap: () => taps++);

        // Act
        await tester.tap(plus());

        // Assert
        expect(taps, 1);
      });

      testWidgets('should call onTap once when the part of the plus past the '
          'thumb is tapped', (tester) async {
        // Arrange
        var taps = 0;
        await pump(tester, _hit(_meal()), onTap: () => taps++);

        // Act
        await tester.tapAt(tester.getBottomLeft(thumb()) + const Offset(-6, 6));

        // Assert
        expect(taps, 1);
      });
    });

    group('tap', () {
      testWidgets('should call onTap once when the row is tapped', (
        tester,
      ) async {
        // Arrange
        var taps = 0;
        await pump(tester, _hit(_meal()), onTap: () => taps++);

        // Act
        await tester.tap(name());

        // Assert
        expect(taps, 1);
      });
    });

    group('out', () {
      Future<void> pumpOut(WidgetTester tester, {VoidCallback? onTap}) => pump(
        tester,
        _hit(_meal(soldOut: true), name: _nameMatch),
        onTap: onTap,
      );

      testWidgets(
        'should show نفدت اليوم in place of the price when sold out',
        (tester) async {
          // Arrange + Act
          await pumpOut(tester);

          // Assert
          final soldOut = textOf(tester, find.text('نفدت اليوم'));
          expect(soldOut.style!.color, colors.textSecondary);
          expect(find.text(l10n.money(160)), findsNothing);
          expect(find.text(l10n.money(180)), findsNothing);
        },
      );

      testWidgets('should show no saving badge and no plus when sold out', (
        tester,
      ) async {
        // Arrange + Act
        await pumpOut(tester);

        // Assert
        expect(find.byType(HikaBadge), findsNothing);
        expect(plus(), findsNothing);
      });

      testWidgets('should fade the thumb to half when sold out', (
        tester,
      ) async {
        // Arrange + Act
        await pumpOut(tester);

        // Assert
        final opacity = tester.widget<Opacity>(
          find.ancestor(of: thumb(), matching: find.byType(Opacity)),
        );
        expect(opacity.opacity, 0.5);
      });

      testWidgets('should grey the name and keep its match in primary when '
          'sold out', (tester) async {
        // Arrange + Act
        await pumpOut(tester);

        // Assert
        expect(textOf(tester, name()).style!.color, colors.textSecondary);
        expect(pieces(tester, name()), [
          ('وجبة ', null),
          ('الف', colors.primary),
          ('رد', null),
        ]);
      });

      testWidgets('should still show the components when sold out', (
        tester,
      ) async {
        // Arrange + Act
        await pumpOut(tester);

        // Assert
        expect(textOf(tester, components()).data, _components);
      });

      testWidgets('should still call onTap when the sold out row is tapped', (
        tester,
      ) async {
        // Arrange
        var taps = 0;
        await pumpOut(tester, onTap: () => taps++);

        // Act
        await tester.tap(name());

        // Assert
        expect(taps, 1);
      });

      testWidgets(
        'should show نفدت اليوم and no plus when a fixed component is sold out',
        (tester) async {
          // Arrange
          final slots = [
            _slot(_item('r', 'صاروخ فراخ', soldOut: true)),
            ..._slots.skip(1),
          ];

          // Act
          await pump(tester, _hit(_meal(slots: slots)));

          // Assert
          expect(find.text('نفدت اليوم'), findsOneWidget);
          expect(find.text(l10n.money(160)), findsNothing);
          expect(find.byType(HikaBadge), findsNothing);
          expect(plus(), findsNothing);
          expect(
            find.ancestor(of: thumb(), matching: find.byType(Opacity)),
            findsOneWidget,
          );
        },
      );
    });

    group('semantics', () {
      testWidgets('should read name saving components price and old price as '
          'one button', (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();
        final label = [
          _name,
          saving,
          _components,
          l10n.money(160),
          'بدلا من ${l10n.money(180)}',
        ].join('\n');

        // Act
        await pump(tester, _hit(_meal()));

        // Assert
        expect(
          tester.getSemantics(find.bySemanticsLabel(label)),
          isSemantics(label: label, isButton: true, hasTapAction: true),
        );
        semantics.dispose();
      });

      testWidgets('should read the whole name and components when they have '
          'matches', (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();
        final label = [_name, _components, l10n.money(160)].join('\n');
        final hit = _hit(
          _meal(oldPrice: null),
          name: _nameMatch,
          components: {
            1: [(start: 6, end: 9)],
          },
        );

        // Act
        await pump(tester, hit);

        // Assert
        expect(find.bySemanticsLabel(label), findsOneWidget);
        semantics.dispose();
      });

      testWidgets(
        'should read نفدت اليوم with no saving and no old price when sold out',
        (tester) async {
          // Arrange
          final semantics = tester.ensureSemantics();
          final label = [_name, _components, 'نفدت اليوم'].join('\n');

          // Act
          await pump(tester, _hit(_meal(soldOut: true)));

          // Assert
          expect(
            tester.getSemantics(find.bySemanticsLabel(label)),
            isSemantics(label: label, isButton: true, hasTapAction: true),
          );
          semantics.dispose();
        },
      );

      testWidgets('should call onTap when a screen reader taps the row', (
        tester,
      ) async {
        // Arrange
        final semantics = tester.ensureSemantics();
        final label = [_name, l10n.money(160)].join('\n');
        var taps = 0;
        await pump(
          tester,
          _hit(_meal(oldPrice: null, slots: const [])),
          onTap: () => taps++,
        );

        // Act
        tester.semantics.tap(find.semantics.byLabel(label));

        // Assert
        expect(taps, 1);
        semantics.dispose();
      });

      testWidgets('should not read the name on its own outside the row label', (
        tester,
      ) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act: with no photo the thumb carries the name too.
        await pump(tester, _hit(_meal()));

        // Assert
        expect(find.bySemanticsLabel(_name), findsNothing);
        semantics.dispose();
      });

      testWidgets('should keep the plus as its own button node', (
        tester,
      ) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, _hit(_meal()));

        // Assert
        expect(
          tester.getSemantics(find.bySemanticsLabel(_plusLabel)),
          isSemantics(label: _plusLabel, isButton: true, hasTapAction: true),
        );
        semantics.dispose();
      });
    });
  });
}
