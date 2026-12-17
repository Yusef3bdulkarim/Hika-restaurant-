import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_network_image.dart';
import 'package:hika_app/core/widgets/hika_pressable.dart';
import 'package:hika_app/features/home/domain/entities/home_content.dart';
import 'package:hika_app/features/home/presentation/widgets/category_tiles.dart';

import '../../../../helpers/fake_cache_manager.dart';

CategoryTile _category(String name, {bool soldOut = false, String? imageUrl}) =>
    CategoryTile(
      categoryId: name,
      name: name,
      soldOut: soldOut,
      imageUrl: imageUrl,
    );

final _full = [
  const MealsTile(soldOut: false),
  for (final name in ['بيتزا', 'فطير', 'حلو', 'صاروخ', 'كريب', 'باستا'])
    _category(name),
  const AllMenuTile(),
];

void main() {
  const colors = HikaColors.light;

  // Loaded photos stay in the image cache; each test starts empty.
  tearDown(() {
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
  });

  /// On a 375 wide screen.
  Future<void> pump(
    WidgetTester tester,
    List<HomeTile> tiles, {
    ValueChanged<HomeTile>? onOpen,
    FakeCacheManager? cacheManager,
    double textScale = 1,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: 375,
            child: CategoryTiles(
              tiles: tiles,
              onOpen: onOpen ?? (_) {},
              cacheManager: cacheManager,
            ),
          ),
        ),
      ),
    ),
  );

  Finder tile(int i) => find.byType(HikaPressable).at(i);

  /// The square of tile [i].
  Finder square(int i) =>
      find.descendant(of: tile(i), matching: find.byType(AspectRatio));

  /// With no photo the square shows the name too, and it comes first in the
  /// tree, so the name under it is the last match.
  Finder label(String name) => find.text(name).last;

  double opacityOf(WidgetTester tester, int i) => tester
      .widget<Opacity>(
        find.descendant(of: tile(i), matching: find.byType(Opacity)),
      )
      .opacity;

  group('CategoryTiles', () {
    group('grid', () {
      testWidgets('should show 4 equal squares in each row from the right', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _full);

        // Assert: (375 - 2 × 16 - 3 × 10) / 4 = 78.25
        const side = 78.25;
        for (var i = 0; i < 8; i++) {
          expect(tester.getSize(square(i)), const Size.square(side));
        }
        final first = tester.getTopRight(square(0));
        expect(
          tester.getTopRight(square(3)),
          first - const Offset(3 * (side + 10), 0),
        );
        expect(tester.getTopRight(square(4)).dx, first.dx);
        expect(
          tester.getTopRight(tile(4)).dy,
          tester.getBottomRight(tile(0)).dy + 14,
        );
      });

      testWidgets('should keep the tile size when the last row is short', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, _full.take(5).toList());

        // Assert
        expect(tester.getSize(square(4)), tester.getSize(square(0)));
        expect(
          tester.getTopRight(square(4)).dx,
          tester.getTopRight(square(0)).dx,
        );
      });

      testWidgets('should grow the row when a name takes 2 lines', (
        tester,
      ) async {
        // Arrange: every name fits one line.
        final tiles = _full.skip(1).take(5).toList();
        await pump(tester, tiles);
        final oneLine = tester.getTopRight(square(4)).dy;

        // Act
        await pump(tester, [_category('فطير حلو فور'), ...tiles.skip(1)]);

        // Assert
        expect(tester.getTopRight(square(4)).dy, oneLine + 20);
      });

      testWidgets('should not overflow at 130 % with everything sold out', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, [
          const MealsTile(soldOut: true),
          for (var i = 0; i < 6; i++)
            _category('اسم قسم طويل جدا رقم $i', soldOut: true),
          const AllMenuTile(),
        ], textScale: 1.3);

        // Assert
        expect(tester.takeException(), isNull);
        final note = tester.getRect(find.text('نفدت اليوم'));
        final box = tester.getRect(square(0));
        expect(note.left, greaterThanOrEqualTo(box.left));
        expect(note.right, lessThanOrEqualTo(box.right));
      });
    });

    group('tile', () {
      testWidgets('should show the photo edge to edge with radius 16', (
        tester,
      ) async {
        // Arrange
        const url = 'https://example.com/pizza.png';
        final cache = await loadedPhotoCache(tester, url);

        // Act
        await pump(tester, [
          _category('بيتزا', imageUrl: url),
        ], cacheManager: cache);

        // Assert
        final photo = find.byType(HikaNetworkImage);
        final image = tester.widget<HikaNetworkImage>(photo);
        expect(image.url, url);
        expect((image.shape as HikaImageRounded).radius, 16);
        expect(tester.getRect(photo), tester.getRect(square(0)));
        final loaded = find.byWidgetPredicate(
          (w) => w is Image && w.semanticLabel == 'بيتزا',
        );
        expect(tester.widget<Image>(loaded).fit, BoxFit.cover);
      });

      testWidgets('should show the meals with their photo', (tester) async {
        // Arrange + Act
        const url = 'https://example.com/meal.png';
        await pump(tester, const [
          MealsTile(soldOut: false, imageUrl: url),
        ], cacheManager: FakeCacheManager.loading());

        // Assert
        expect(find.text('الوجبات'), findsOneWidget);
        expect(
          tester.widget<HikaNetworkImage>(find.byType(HikaNetworkImage)).url,
          url,
        );
      });

      testWidgets('should show the menu icon on a muted square when it is the '
          'whole menu', (tester) async {
        // Arrange + Act
        await pump(tester, const [AllMenuTile()]);

        // Assert
        expect(find.text('كل القائمة'), findsOneWidget);
        final icon = tester.widget<HikaIcon>(find.byType(HikaIcon));
        expect(
          (icon.icon, icon.size, icon.color),
          (HikaIcons.menu, 32, colors.primaryDeep),
        );
        final box = tester.widget<DecoratedBox>(
          find.ancestor(
            of: find.byType(HikaIcon),
            matching: find.byType(DecoratedBox),
          ),
        );
        expect(
          box.decoration,
          BoxDecoration(
            color: colors.surfaceMuted,
            borderRadius: BorderRadius.circular(16),
          ),
        );
      });

      testWidgets('should be solid with no note when available', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, [_category('كريب')]);

        // Assert
        expect(opacityOf(tester, 0), 1);
        expect(find.text('نفد اليوم'), findsNothing);
        expect(
          tester.widget<Text>(label('كريب')).style!.color,
          colors.textPrimary,
        );
      });

      testWidgets('should fade with a note when the category is sold out', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, [_category('كريب', soldOut: true)]);

        // Assert
        expect(opacityOf(tester, 0), 0.45);
        expect(find.text('نفد اليوم'), findsOneWidget);
        expect(
          tester.widget<Text>(label('كريب')).style!.color,
          colors.textSecondary,
        );
      });

      testWidgets('should use the feminine note when the meals are sold out', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, const [MealsTile(soldOut: true)]);

        // Assert
        expect(find.text('نفدت اليوم'), findsOneWidget);
      });
    });

    group('semantics', () {
      testWidgets('should read the name as a button', (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, [_category('كريب')]);

        // Assert
        expect(
          tester.getSemantics(find.bySemanticsLabel('كريب')),
          isSemantics(label: 'كريب', isButton: true, hasTapAction: true),
        );
        semantics.dispose();
      });

      testWidgets('should read the sold out note after the name', (
        tester,
      ) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, [_category('كريب', soldOut: true)]);

        // Assert
        expect(find.bySemanticsLabel('كريب\nنفد اليوم'), findsOneWidget);
        semantics.dispose();
      });
    });

    group('tap', () {
      testWidgets('should open the tapped tile', (tester) async {
        // Arrange
        final opened = <HomeTile>[];
        await pump(tester, _full, onOpen: opened.add);

        // Act
        await tester.tap(tile(5));

        // Assert
        expect(opened, [_full[5]]);
      });

      testWidgets('should open a sold out tile', (tester) async {
        // Arrange
        final opened = <HomeTile>[];
        final soldOut = _category('كريب', soldOut: true);
        await pump(tester, [soldOut], onOpen: opened.add);

        // Act
        await tester.tap(tile(0));

        // Assert
        expect(opened, [soldOut]);
      });

      testWidgets('should open the tile when its failed photo is tapped', (
        tester,
      ) async {
        // Arrange
        final opened = <HomeTile>[];
        final cache = FakeCacheManager.failing();
        final failed = _category(
          'بيتزا',
          imageUrl: 'https://example.com/p.png',
        );
        await pump(tester, [failed], onOpen: opened.add, cacheManager: cache);
        await tester.pump();

        // Act
        await tester.tap(find.byType(HikaNetworkImage), warnIfMissed: false);

        // Assert
        expect(opened, [failed]);
        expect(cache.requests, 1);
      });
    });
  });
}
