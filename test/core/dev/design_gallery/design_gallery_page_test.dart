import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/dev/design_gallery/design_gallery_page.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';

void main() {
  group('DesignGalleryPage', () {
    const sections = [
      'Screens',
      'Colors',
      'Type',
      'Spacing',
      'Radii',
      'Shadows',
      'Icons',
      'Illustrations',
      'Logo',
      'Buttons',
      'Inputs',
      'Chips',
      'Checks',
      'Quantity',
      'Segmented and switch',
      'Rating',
      'Tabs',
      'Badges',
      'Alerts',
      'Snackbar',
      'Overlays',
      'Skeleton',
      'States',
      'Status view',
      'Navigation',
      'Images',
      'Stamp',
    ];

    // Smallest and largest supported widths, at the largest supported font scale.
    for (final width in [360.0, 430.0]) {
      testWidgets(
        'should render every section without overflow when width is ${width.toInt()} and font scale is 130%',
        (tester) async {
          // Arrange
          final size = Size(width, 800);
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          // Act
          await tester.pumpWidget(
            MaterialApp(
              theme: HikaTheme.light(),
              locale: const Locale('ar'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: MediaQuery(
                data: MediaQueryData(
                  size: size,
                  textScaler: const TextScaler.linear(1.3),
                ),
                child: const Directionality(
                  textDirection: TextDirection.rtl,
                  child: DesignGalleryPage(),
                ),
              ),
            ),
          );

          // Assert: the list is lazy, so scroll to each section in turn.
          // A missing section fails the find; an overflow is reported as an exception.
          // Text fields have their own Scrollable, so name the page list's one.
          // Jump instead of dragging: a drag that lands on a nested list
          // (pull to refresh, status view) moves that list, not the page.
          final page = find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first;
          final position = tester.state<ScrollableState>(page).position;
          for (final title in sections) {
            while (find.text(title).evaluate().isEmpty &&
                position.pixels < position.maxScrollExtent) {
              position.jumpTo(position.pixels + 300);
              await tester.pump();
            }
            expect(find.text(title), findsOneWidget);
            expect(tester.takeException(), isNull, reason: title);
          }
        },
      );
    }
  });
}
