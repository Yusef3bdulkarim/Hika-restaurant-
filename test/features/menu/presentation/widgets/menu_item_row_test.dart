import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_badge.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_network_image.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/domain/utils/search_text.dart';
import 'package:hika_app/features/menu/presentation/widgets/highlighted_text.dart';
import 'package:hika_app/features/menu/presentation/widgets/menu_item_row.dart';

const _name = 'بيتزا مارجريتا';
const _description = 'صوص طماطم وجبنة موتزاريلا';

MenuItem _item({
  String? description = _description,
  int? price = 130,
  List<ItemSize> sizes = const [],
  ItemDiscount? discount,
  bool isBestSeller = false,
  bool isNew = false,
  bool soldOut = false,
}) => MenuItem(
  id: 'margherita',
  categoryId: 'pizza',
  name: _name,
  description: description,
  price: sizes.isEmpty ? price : null,
  sizes: sizes,
  discount: discount,
  isBestSeller: isBestSeller,
  isNew: isNew,
  soldOut: soldOut,
);

void main() {
  const colors = HikaColors.light;
  final l10n = lookupAppLocalizations(const Locale('ar'));
  final now = DateTime(2026, 12, 12, 12);
  final discount = ItemDiscount(
    percent: 20,
    endsAt: now.add(const Duration(hours: 1)),
  );
  const trailingKey = Key('trailing');

  Future<void> pump(
    WidgetTester tester,
    MenuItem item, {
    List<MatchRange> nameMatches = const [],
    Widget? trailing,
    VoidCallback? onTap,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Align(
        alignment: Alignment.topCenter,
        child: MenuItemRow(
          item: item,
          now: now,
          nameMatches: nameMatches,
          trailing: trailing,
          onTap: onTap,
        ),
      ),
    ),
  );

  /// With no photo the thumb shows the name too, and it comes first in the
  /// tree, so the title is the last match.
  Finder title() => find.text(_name).last;

  Text textOf(WidgetTester tester, Finder finder) =>
      tester.widget<Text>(finder);

  Finder thumb() => find.byType(HikaNetworkImage);

  group('MenuItemRow', () {
    group('price', () {
      testWidgets('should show the fixed price in textPrimary', (tester) async {
        // Arrange + Act
        await pump(tester, _item());

        // Assert
        final price = textOf(tester, find.text(l10n.money(130)));
        expect(price.style!.color, colors.textPrimary);
        expect(find.textContaining('يبدأ من'), findsNothing);
      });

      testWidgets('should show starts from the lowest size when it has sizes', (
        tester,
      ) async {
        // Arrange
        final item = _item(
          sizes: const [
            ItemSize(key: SizeKey.small, price: 100, soldOut: false),
            ItemSize(key: SizeKey.medium, price: 140, soldOut: false),
          ],
        );

        // Act
        await pump(tester, item);

        // Assert
        expect(find.text('يبدأ من ${l10n.money(100)}'), findsOneWidget);
      });

      testWidgets(
        'should show the discounted price in positiveDeep and the old price struck when discounted',
        (tester) async {
          // Arrange + Act
          await pump(tester, _item(discount: discount));

          // Assert
          final price = textOf(tester, find.text(l10n.money(104)));
          expect(price.style!.color, colors.positiveDeep);
          final old = textOf(tester, find.text(l10n.money(130)));
          expect(old.style!.decoration, TextDecoration.lineThrough);
          expect(old.style!.color, colors.textSecondary);
        },
      );

      testWidgets('should show no old price when the discount has ended', (
        tester,
      ) async {
        // Arrange
        final ended = ItemDiscount(percent: 20, endsAt: now);

        // Act
        await pump(tester, _item(discount: ended));

        // Assert
        expect(find.text(l10n.money(130)), findsOneWidget);
        expect(find.text(l10n.money(104)), findsNothing);
      });
    });

    group('badge', () {
      final cases = <(String, MenuItem Function(), String, HikaBadgeTone)>[
        (
          'discount',
          () => _item(discount: discount, isNew: true, isBestSeller: true),
          'خصم 20%',
          HikaBadgeTone.positive,
        ),
        (
          'new',
          () => _item(isNew: true, isBestSeller: true),
          'جديد',
          HikaBadgeTone.neutral,
        ),
        (
          'best seller',
          () => _item(isBestSeller: true),
          'الأكثر طلبا',
          HikaBadgeTone.brand,
        ),
      ];
      for (final (name, item, label, tone) in cases) {
        testWidgets('should show one $label badge in ${tone.name} when $name', (
          tester,
        ) async {
          // Arrange + Act
          await pump(tester, item());

          // Assert
          final badge = tester.widget<HikaBadge>(find.byType(HikaBadge));
          expect((badge.label, badge.tone), (label, tone));
        });
      }

      testWidgets('should show no badge when nothing applies', (tester) async {
        // Arrange + Act
        await pump(tester, _item());

        // Assert
        expect(find.byType(HikaBadge), findsNothing);
      });
    });

    group('text', () {
      testWidgets('should show the name on 2 lines at most', (tester) async {
        // Arrange + Act
        await pump(tester, _item());

        // Assert
        final name = textOf(tester, title());
        expect((name.maxLines, name.overflow), (2, TextOverflow.ellipsis));
        expect(name.style!.color, colors.textPrimary);
      });

      testWidgets('should show the description on one line', (tester) async {
        // Arrange + Act
        await pump(tester, _item());

        // Assert
        final description = textOf(tester, find.text(_description));
        expect(
          (description.maxLines, description.overflow),
          (1, TextOverflow.ellipsis),
        );
      });

      testWidgets('should show no description when it is null', (tester) async {
        // Arrange + Act
        await pump(tester, _item(description: null));

        // Assert
        expect(find.text(_description), findsNothing);
      });
    });

    group('name matches', () {
      /// «مار» in «بيتزا مارجريتا».
      const matches = [(start: 6, end: 9)];

      Text highlightedName(WidgetTester tester) => tester.widget<Text>(
        find.descendant(
          of: find.byType(HighlightedText),
          matching: find.byType(Text),
        ),
      );

      List<(String?, Color?)> pieces(WidgetTester tester) => [
        for (final span
            in (highlightedName(tester).textSpan! as TextSpan).children!
                .cast<TextSpan>())
          (span.text, span.style?.color),
      ];

      testWidgets('should show the matched part of the name in primary when '
          'nameMatches is given', (tester) async {
        // Arrange + Act
        await pump(tester, _item(), nameMatches: matches);

        // Assert
        expect(pieces(tester), [
          ('بيتزا ', null),
          ('مار', colors.primary),
          ('جريتا', null),
        ]);
      });

      testWidgets('should show the name as plain text when nameMatches is not '
          'given', (tester) async {
        // Arrange + Act
        await pump(tester, _item());

        // Assert
        final name = highlightedName(tester);
        expect((name.data, name.textSpan), (_name, null));
      });

      testWidgets('should keep the match in primary on the grey name when '
          'sold out', (tester) async {
        // Arrange + Act
        await pump(tester, _item(soldOut: true), nameMatches: matches);

        // Assert
        expect(highlightedName(tester).style!.color, colors.textSecondary);
        expect(pieces(tester), [
          ('بيتزا ', null),
          ('مار', colors.primary),
          ('جريتا', null),
        ]);
      });

      testWidgets('should keep the name on 2 lines at most when nameMatches is '
          'given', (tester) async {
        // Arrange + Act
        await pump(tester, _item(), nameMatches: matches);

        // Assert
        final name = highlightedName(tester);
        expect((name.maxLines, name.overflow), (2, TextOverflow.ellipsis));
      });
    });

    group('thumb', () {
      testWidgets('should show the 96 no photo placeholder when url is null', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _item());

        // Assert
        expect(tester.getSize(thumb()), const Size.square(96));
        final icon = tester.widget<HikaIcon>(
          find.descendant(of: thumb(), matching: find.byType(HikaIcon)),
        );
        expect(icon.icon, HikaIcons.oven);
      });

      testWidgets('should not fade the thumb when available', (tester) async {
        // Arrange + Act
        await pump(tester, _item());

        // Assert
        expect(
          find.ancestor(of: thumb(), matching: find.byType(Opacity)),
          findsNothing,
        );
      });
    });

    group('sold out', () {
      Future<void> pumpSoldOut(WidgetTester tester) => pump(
        tester,
        _item(soldOut: true, isNew: true, discount: discount),
        trailing: const SizedBox.square(key: trailingKey, dimension: 40),
      );

      testWidgets('should show نفد اليوم in place of the price', (
        tester,
      ) async {
        // Arrange + Act
        await pumpSoldOut(tester);

        // Assert
        expect(find.text('نفد اليوم'), findsOneWidget);
        expect(find.text(l10n.money(104)), findsNothing);
        expect(find.text(l10n.money(130)), findsNothing);
      });

      testWidgets('should show no badge and no trailing', (tester) async {
        // Arrange + Act
        await pumpSoldOut(tester);

        // Assert
        expect(find.byType(HikaBadge), findsNothing);
        expect(find.byKey(trailingKey), findsNothing);
      });

      testWidgets('should fade the thumb to half and grey the name', (
        tester,
      ) async {
        // Arrange + Act
        await pumpSoldOut(tester);

        // Assert
        final opacity = tester.widget<Opacity>(
          find.ancestor(of: thumb(), matching: find.byType(Opacity)),
        );
        expect(opacity.opacity, 0.5);
        expect(textOf(tester, title()).style!.color, colors.textSecondary);
      });

      testWidgets('should be sold out when every size is sold out', (
        tester,
      ) async {
        // Arrange
        final item = _item(
          sizes: const [
            ItemSize(key: SizeKey.small, price: 100, soldOut: true),
            ItemSize(key: SizeKey.medium, price: 140, soldOut: true),
          ],
        );

        // Act
        await pump(tester, item);

        // Assert
        expect(find.text('نفد اليوم'), findsOneWidget);
      });
    });

    group('trailing', () {
      testWidgets(
        'should put trailing on the thumb bottom end corner 12 past it',
        (tester) async {
          // Arrange + Act
          await pump(
            tester,
            _item(),
            trailing: const SizedBox.square(key: trailingKey, dimension: 40),
          );

          // Assert: RTL, so the end side is the left.
          expect(
            tester.getBottomLeft(find.byKey(trailingKey)),
            tester.getBottomLeft(thumb()) + const Offset(-12, 12),
          );
        },
      );

      testWidgets('should get a tap on the part past the thumb', (
        tester,
      ) async {
        // Arrange
        var taps = 0;
        await pump(
          tester,
          _item(),
          trailing: GestureDetector(
            key: trailingKey,
            behavior: HitTestBehavior.opaque,
            onTap: () => taps++,
            child: const SizedBox.square(dimension: 40),
          ),
        );

        // Act
        await tester.tapAt(tester.getBottomLeft(thumb()) + const Offset(-6, 6));

        // Assert
        expect(taps, 1);
      });
    });

    group('semantics', () {
      testWidgets(
        'should read name badge description price and old price as one label',
        (tester) async {
          // Arrange
          final semantics = tester.ensureSemantics();
          final label = [
            _name,
            'خصم 20%',
            _description,
            l10n.money(104),
            'بدلا من ${l10n.money(130)}',
          ].join('\n');

          // Act
          await pump(tester, _item(discount: discount));

          // Assert
          expect(
            tester.getSemantics(find.bySemanticsLabel(label)),
            isSemantics(label: label),
          );
          semantics.dispose();
        },
      );

      testWidgets(
        'should read نفد اليوم with no badge and no old price when sold out',
        (tester) async {
          // Arrange
          final semantics = tester.ensureSemantics();
          final label = [_name, _description, 'نفد اليوم'].join('\n');

          // Act
          await pump(tester, _item(soldOut: true, discount: discount));

          // Assert
          expect(find.bySemanticsLabel(label), findsOneWidget);
          semantics.dispose();
        },
      );

      testWidgets('should keep trailing as its own node', (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(
          tester,
          _item(description: null),
          trailing: Semantics(
            label: 'أضف',
            button: true,
            child: const SizedBox.square(dimension: 40),
          ),
        );

        // Assert
        expect(find.bySemanticsLabel('أضف'), findsOneWidget);
        expect(
          find.bySemanticsLabel([_name, l10n.money(130)].join('\n')),
          findsOneWidget,
        );
        semantics.dispose();
      });
    });

    group('tap', () {
      final label = [_name, l10n.money(130)].join('\n');

      testWidgets('should call onTap once when the row is tapped', (
        tester,
      ) async {
        // Arrange
        var taps = 0;
        await pump(tester, _item(), onTap: () => taps++);

        // Act
        await tester.tap(title());

        // Assert
        expect(taps, 1);
      });

      testWidgets('should not call onTap when trailing is tapped', (
        tester,
      ) async {
        // Arrange
        var taps = 0;
        await pump(
          tester,
          _item(),
          trailing: GestureDetector(
            key: trailingKey,
            behavior: HitTestBehavior.opaque,
            onTap: () {},
            child: const SizedBox.square(dimension: 40),
          ),
          onTap: () => taps++,
        );

        // Act
        await tester.tap(find.byKey(trailingKey));

        // Assert
        expect(taps, 0);
      });

      testWidgets('should read as a button with a tap action when onTap is '
          'given', (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, _item(description: null), onTap: () {});

        // Assert
        expect(
          tester.getSemantics(find.bySemanticsLabel(label)),
          isSemantics(label: label, isButton: true, hasTapAction: true),
        );
        semantics.dispose();
      });

      testWidgets('should read as no button when onTap is null', (
        tester,
      ) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, _item(description: null));

        // Assert
        expect(
          tester.getSemantics(find.bySemanticsLabel(label)),
          isSemantics(label: label, isButton: false, hasTapAction: false),
        );
        semantics.dispose();
      });
    });
  });
}
