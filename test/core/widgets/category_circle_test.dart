import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_text_styles.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/category_circle.dart';
import 'package:hika_app/core/widgets/hika_network_image.dart';

import '../../helpers/fake_cache_manager.dart';

void main() {
  const name = 'بيتزا';

  Future<void> pump(
    WidgetTester tester, {
    VoidCallback? onTap,
    String? imageUrl,
    FakeCacheManager? cache,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Center(
        child: CategoryCircle(
          name: name,
          imageUrl: imageUrl,
          onTap: onTap ?? () {},
          cacheManager: cache,
        ),
      ),
    ),
  );

  /// The name under the circle. With no photo the circle shows the name too,
  /// and it comes first in the tree, so the label is the last match.
  Finder label() => find.text(name).last;

  group('CategoryCircle', () {
    testWidgets('should be 64 wide with a 64 circle', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      expect(tester.getSize(find.byType(CategoryCircle)).width, 64);
      expect(tester.getSize(find.byType(HikaNetworkImage)), const Size(64, 64));
    });

    testWidgets('should show the name on one line under the circle', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      final text = tester.widget<Text>(label());
      expect((text.maxLines, text.overflow), (1, TextOverflow.ellipsis));
      expect(
        text.style,
        HikaTextStyles.standard.captionStrong.copyWith(
          color: HikaColors.light.textPrimary,
        ),
      );
      expect(
        tester.getTopLeft(label()).dy,
        tester.getBottomLeft(find.byType(HikaNetworkImage)).dy + 6,
      );
    });

    testWidgets('should call onTap when tapped', (tester) async {
      // Arrange
      var taps = 0;
      await pump(tester, onTap: () => taps++);

      // Act
      await tester.tap(find.byType(CategoryCircle));

      // Assert
      expect(taps, 1);
    });

    testWidgets('should read the name as a button', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester);

      // Assert
      expect(
        tester.getSemantics(find.bySemanticsLabel(name)),
        isSemantics(label: name, isButton: true, hasTapAction: true),
      );
      semantics.dispose();
    });

    testWidgets(
      'should show the name inside the circle when imageUrl is null',
      (tester) async {
        // Arrange + Act
        await pump(tester);

        // Assert
        expect(
          find.descendant(
            of: find.byType(HikaNetworkImage),
            matching: find.text(name),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'should call onTap and not reload when the photo failed and the circle '
      'is tapped',
      (tester) async {
        // Arrange
        var taps = 0;
        final cache = FakeCacheManager.failing();
        await pump(
          tester,
          onTap: () => taps++,
          imageUrl: 'https://example.com/pizza.png',
          cache: cache,
        );
        await tester.pump();

        // Act
        await tester.tap(find.byType(HikaNetworkImage));
        await tester.pump();

        // Assert
        expect(taps, 1);
        expect(cache.requests, 1);
      },
    );
  });
}
