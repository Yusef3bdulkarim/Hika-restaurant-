import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_motion.dart';
import 'package:hika_app/core/theme/hika_radii.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_network_image.dart';
import 'package:hika_app/core/widgets/skeleton.dart';

import '../../helpers/fake_cache_manager.dart';

void main() {
  const colors = HikaColors.light;
  const url = 'https://example.com/pizza.png';
  const name = 'بيتزا تونة';
  const size = 156.0;

  // Loaded photos stay in the image cache; each test starts empty.
  tearDown(() {
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
  });

  /// Pumps [image] in a [size] box.
  Future<void> pump(
    WidgetTester tester,
    HikaNetworkImage image, {
    bool disableAnimations = false,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: disableAnimations),
        child: Center(
          child: SizedBox.square(dimension: size, child: image),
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
        expect(photo(), findsOneWidget);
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
  });
}
