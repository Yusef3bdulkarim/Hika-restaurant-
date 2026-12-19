import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_motion.dart';
import 'package:hika_app/core/theme/hika_radii.dart';
import 'package:hika_app/core/theme/hika_text_styles.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_network_image.dart';
import 'package:hika_app/core/widgets/skeleton.dart';

import '../../helpers/fake_cache_manager.dart';

void main() {
  const colors = HikaColors.light;
  const styles = HikaTextStyles.standard;
  const url = 'https://example.com/pizza.png';
  const name = 'بيتزا تونة';
  const size = 156.0;

  // Loaded photos stay in the image cache; each test starts empty.
  tearDown(() {
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
  });

  /// Pumps [image] in a [dimension] square (card size by default).
  Future<void> pump(
    WidgetTester tester,
    HikaNetworkImage image, {
    bool disableAnimations = false,
    double dimension = size,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: disableAnimations),
        child: Center(
          child: SizedBox.square(dimension: dimension, child: image),
        ),
      ),
    ),
  );

  /// A cache that holds the photo, already decoded into the image cache, so
  /// the widget shows it on its first frame.
  Future<FakeCacheManager> loadedCache(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    final context = tester.element(find.byType(SizedBox));
    final cache = await tester.runAsync(() async {
      final cache = FakeCacheManager.loaded(await pngBytes());
      await precacheImage(
        CachedNetworkImageProvider(url, cacheManager: cache),
        context,
      );
      return cache;
    });
    return cache!;
  }

  Finder photo() =>
      find.byWidgetPredicate((w) => w is Image && w.semanticLabel == name);

  ShapeDecoration frame(WidgetTester tester) =>
      tester
              .widget<DecoratedBox>(
                find.ancestor(of: photo(), matching: find.byType(DecoratedBox)),
              )
              .decoration
          as ShapeDecoration;

  /// Pumps a photo whose load fails, until the failed tile shows.
  Future<void> pumpFailed(
    WidgetTester tester,
    FakeCacheManager cache, {
    double dimension = size,
  }) async {
    await pump(
      tester,
      HikaNetworkImage(url: url, name: name, cacheManager: cache),
      dimension: dimension,
    );
    await tester.pump();
  }

  /// The shape painted behind [inside].
  ShapeDecoration background(WidgetTester tester, Finder inside) =>
      tester
              .widget<DecoratedBox>(
                find
                    .ancestor(of: inside, matching: find.byType(DecoratedBox))
                    .first,
              )
              .decoration
          as ShapeDecoration;

  HikaIcon icon(WidgetTester tester) =>
      tester.widget<HikaIcon>(find.byType(HikaIcon));

  TextStyle textStyle(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!;

  group('HikaNetworkImage', () {
    testWidgets('should show a skeleton in the same shape while loading', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        HikaNetworkImage(
          url: url,
          name: name,
          cacheManager: FakeCacheManager.loading(),
        ),
      );

      // Assert
      final skeleton = tester.widget<SkeletonBox>(find.byType(SkeletonBox));
      expect(
        (skeleton.width, skeleton.height, skeleton.radius),
        (size, size, HikaRadii.md),
      );
      expect(photo(), findsNothing);
    });

    testWidgets(
      'should show a circle skeleton while loading when shape is circle',
      (tester) async {
        // Arrange + Act
        await pump(
          tester,
          HikaNetworkImage(
            url: url,
            name: name,
            shape: const HikaImageCircle(),
            cacheManager: FakeCacheManager.loading(),
          ),
        );

        // Assert
        expect(
          tester.getSize(find.byType(SkeletonBox)),
          const Size(size, size),
        );
        expect(
          find.descendant(
            of: find.byType(SkeletonBox),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is DecoratedBox &&
                  (w.decoration as BoxDecoration).shape == BoxShape.circle,
            ),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'should show the image on a surface box with a border when loaded',
      (tester) async {
        // Arrange
        final cache = await loadedCache(tester);

        // Act
        await pump(
          tester,
          HikaNetworkImage(url: url, name: name, cacheManager: cache),
        );

        // Assert
        expect(tester.widget<Image>(photo()).fit, BoxFit.contain);
        expect(frame(tester).color, colors.surface);
        expect(
          frame(tester).shape,
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(HikaRadii.md),
            side: BorderSide(color: colors.border),
          ),
        );
      },
    );

    testWidgets('should keep the inset around the image', (tester) async {
      // Arrange
      final cache = await loadedCache(tester);

      // Act
      await pump(
        tester,
        HikaNetworkImage(url: url, name: name, inset: 10, cacheManager: cache),
      );

      // Assert
      final box = tester.getRect(find.byType(HikaNetworkImage));
      expect(tester.getRect(photo()), box.deflate(10));
    });

    testWidgets('should clip to a circle when shape is circle', (tester) async {
      // Arrange
      final cache = await loadedCache(tester);

      // Act
      await pump(
        tester,
        HikaNetworkImage(
          url: url,
          name: name,
          shape: const HikaImageCircle(),
          cacheManager: cache,
        ),
      );

      // Assert
      final clip = tester.widget<ClipPath>(
        find.ancestor(of: photo(), matching: find.byType(ClipPath)),
      );
      expect((clip.clipper! as ShapeBorderClipper).shape, const CircleBorder());
      expect(
        frame(tester).shape,
        CircleBorder(side: BorderSide(color: colors.border)),
      );
    });

    testWidgets('should fade the image in over base', (tester) async {
      // Arrange + Act
      await pump(
        tester,
        HikaNetworkImage(
          url: url,
          name: name,
          cacheManager: FakeCacheManager.loading(),
        ),
      );

      // Assert
      final image = tester.widget<CachedNetworkImage>(
        find.byType(CachedNetworkImage),
      );
      expect(image.fadeInDuration, HikaMotion.base);
    });

    testWidgets('should show the image at once when animations are disabled', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        HikaNetworkImage(
          url: url,
          name: name,
          cacheManager: FakeCacheManager.loading(),
        ),
        disableAnimations: true,
      );

      // Assert
      final image = tester.widget<CachedNetworkImage>(
        find.byType(CachedNetworkImage),
      );
      expect(image.fadeInDuration, Duration.zero);
    });

    testWidgets('should read the name when the image is loaded', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();
      final cache = await loadedCache(tester);

      // Act
      await pump(
        tester,
        HikaNetworkImage(url: url, name: name, cacheManager: cache),
      );

      // Assert
      expect(
        tester.getSemantics(photo()),
        isSemantics(label: name, isImage: true),
      );
      semantics.dispose();
    });

    testWidgets(
      'should show surfaceMuted with oven icon and name when url is null',
      (tester) async {
        // Arrange + Act
        await pump(tester, const HikaNetworkImage(url: null, name: name));

        // Assert
        expect(background(tester, find.text(name)).color, colors.surfaceMuted);
        expect(icon(tester).icon, HikaIcons.oven);
        expect(icon(tester).size, 22);
        expect(textStyle(tester, name).fontSize, styles.caption.fontSize);
      },
    );

    testWidgets('should show the small placeholder when width is under 120', (
      tester,
    ) async {
      // Arrange + Act
      await pump(
        tester,
        const HikaNetworkImage(url: null, name: name),
        dimension: 96,
      );

      // Assert
      expect(icon(tester).icon, HikaIcons.oven);
      expect(icon(tester).size, 18);
      expect(textStyle(tester, name).fontSize, styles.micro.fontSize);
    });

    for (final dimension in [36.0, 64.0]) {
      testWidgets(
        'should show the oven icon only with no overflow when width is '
        '$dimension',
        (tester) async {
          // Arrange + Act
          await pump(
            tester,
            const HikaNetworkImage(url: null, name: name),
            dimension: dimension,
          );

          // Assert
          expect(icon(tester).icon, HikaIcons.oven);
          expect(icon(tester).size, 18);
          expect(find.text(name), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets(
      'should show the name only when shape is circle and url is null',
      (tester) async {
        // Arrange + Act
        await pump(
          tester,
          const HikaNetworkImage(
            url: null,
            name: name,
            shape: HikaImageCircle(),
          ),
          dimension: 64,
        );

        // Assert
        final box = background(tester, find.text(name));
        expect(box.color, colors.surfaceMuted);
        expect(box.shape, const CircleBorder());
        expect(find.byType(HikaIcon), findsNothing);
      },
    );

    testWidgets(
      'should show the failed tile with text and retry when the load fails '
      'and width is 120 or more',
      (tester) async {
        // Arrange + Act
        await pumpFailed(tester, FakeCacheManager.failing());

        // Assert
        final box = background(tester, find.byType(HikaIcon));
        expect(box.color, colors.surface);
        expect(
          box.shape,
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(HikaRadii.md),
            side: BorderSide(color: colors.border),
          ),
        );
        expect(icon(tester).icon, HikaIcons.imageOff);
        expect(icon(tester).size, 24);
        expect(find.text('تعذر تحميل الصورة'), findsOneWidget);
        expect(find.text('إعادة التحميل'), findsOneWidget);
      },
    );

    testWidgets(
      'should show the icon only when the load fails and width is under 120',
      (tester) async {
        // Arrange + Act
        await pumpFailed(tester, FakeCacheManager.failing(), dimension: 96);

        // Assert
        expect(icon(tester).icon, HikaIcons.imageOff);
        expect(icon(tester).size, 22);
        expect(find.byType(Text), findsNothing);
      },
    );

    testWidgets('should reload when the failed tile is tapped', (tester) async {
      // Arrange
      final cache = FakeCacheManager.failing();
      await pumpFailed(tester, cache);

      // Act
      await tester.tap(find.byType(HikaNetworkImage));
      await tester.pump();

      // Assert
      expect(cache.removedKeys, [url]);
      expect(cache.requests, 2);
    });

    testWidgets('should read the failed label as a button', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pumpFailed(tester, FakeCacheManager.failing());

      // Assert
      const label = 'تعذر تحميل صورة $name اضغط لإعادة التحميل';
      expect(
        tester.getSemantics(find.bySemanticsLabel(label)),
        isSemantics(label: label, isButton: true, hasTapAction: true),
      );
      semantics.dispose();
    });

    group('cover', () {
      testWidgets('should fill the shape with no box when loaded', (
        tester,
      ) async {
        // Arrange
        final cache = await loadedCache(tester);

        // Act
        await pump(
          tester,
          HikaNetworkImage.cover(
            url: url,
            name: name,
            shape: const HikaImageRounded(16),
            alignment: AlignmentDirectional.centerStart,
            cacheManager: cache,
          ),
        );

        // Assert
        final image = tester.widget<Image>(photo());
        expect(
          (image.fit, image.alignment),
          (BoxFit.cover, AlignmentDirectional.centerStart),
        );
        expect(tester.getSize(photo()), const Size.square(size));
        expect(
          find.ancestor(of: photo(), matching: find.byType(DecoratedBox)),
          findsNothing,
        );
        final clip = tester.widget<ClipPath>(
          find.ancestor(of: photo(), matching: find.byType(ClipPath)),
        );
        expect(
          (clip.clipper! as ShapeBorderClipper).shape,
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        );
      });

      testWidgets('should show a muted tile with no border when the load '
          'fails', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          HikaNetworkImage.cover(
            url: url,
            name: name,
            cacheManager: FakeCacheManager.failing(),
          ),
        );
        await tester.pump();

        // Assert
        final box = tester.widget<DecoratedBox>(
          find.ancestor(
            of: find.byType(HikaIcon),
            matching: find.byType(DecoratedBox),
          ),
        );
        expect(
          box.decoration,
          ShapeDecoration(
            color: colors.surfaceMuted,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(HikaRadii.md),
            ),
          ),
        );
        expect(find.text('تعذر تحميل الصورة'), findsOneWidget);
      });
    });
  });
}
