import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_app_bar.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_icon_button.dart';

void main() {
  const colors = HikaColors.light;
  const title = 'طلب رقم 1042';
  const below = 'الصفحة السابقة';

  void noop() {}

  /// Pumps [bar] in a Scaffold. With [canPop], the page sits on top of a
  /// first page that shows [below].
  Future<void> pump(
    WidgetTester tester,
    HikaAppBar bar, {
    bool canPop = false,
  }) {
    final page = Scaffold(appBar: bar);
    return tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        initialRoute: canPop ? '/bar' : '/',
        routes: {
          '/': (_) => canPop ? const Scaffold(body: Text(below)) : page,
          '/bar': (_) => page,
        },
      ),
    );
  }

  Finder back() => find.bySemanticsLabel('رجوع');

  group('HikaAppBar', () {
    testWidgets('should be 56 high', (tester) async {
      // Arrange + Act
      await pump(tester, const HikaAppBar(title: title));

      // Assert
      expect(tester.getSize(find.byType(HikaAppBar)).height, 56);
    });

    testWidgets('should use background with no elevation', (tester) async {
      // Arrange + Act
      await pump(tester, const HikaAppBar(title: title));

      // Assert
      final bar = tester.widget<AppBar>(find.byType(AppBar));
      expect(
        (bar.backgroundColor, bar.elevation, bar.scrolledUnderElevation),
        (colors.background, 0, 0),
      );
    });

    testWidgets('should show back when the route can pop', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester, const HikaAppBar(title: title), canPop: true);

      // Assert
      expect(back(), findsOneWidget);
      expect(
        tester.widget<HikaIconButton>(find.byType(HikaIconButton)).icon,
        HikaIcons.back,
      );
      semantics.dispose();
    });

    testWidgets('should hide back when the route cannot pop', (tester) async {
      // Arrange + Act
      await pump(tester, const HikaAppBar(title: title));

      // Assert
      expect(find.byType(HikaIconButton), findsNothing);
    });

    testWidgets(
      'should hide back when a first page rebuilds under an open sheet',
      (tester) async {
        // Arrange
        final barTitle = ValueNotifier(title);
        addTearDown(barTitle.dispose);
        await tester.pumpWidget(
          MaterialApp(
            theme: HikaTheme.light(),
            locale: const Locale('ar'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              appBar: PreferredSize(
                preferredSize: const Size.fromHeight(HikaAppBar.height),
                child: ValueListenableBuilder(
                  valueListenable: barTitle,
                  builder: (_, value, _) => HikaAppBar(title: value),
                ),
              ),
            ),
          ),
        );
        unawaited(
          showModalBottomSheet<void>(
            context: tester.element(find.byType(HikaAppBar)),
            builder: (_) => const SizedBox(height: 100),
          ),
        );
        await tester.pumpAndSettle();

        // Act: the page under the sheet rebuilds (a bloc emits)
        barTitle.value = 'طلب رقم 1043';
        await tester.pump();

        // Assert
        expect(find.text('طلب رقم 1043'), findsOneWidget);
        expect(find.byType(HikaIconButton), findsNothing);
      },
    );

    testWidgets('should pop when back is tapped', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();
      await pump(tester, const HikaAppBar(title: title), canPop: true);

      // Act
      await tester.tap(back());
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(below), findsOneWidget);
      expect(find.text(title), findsNothing);
      semantics.dispose();
    });

    testWidgets('should show the title in title style on one line', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, const HikaAppBar(title: title));

      // Assert
      final text = tester.widget<RichText>(
        find.descendant(of: find.text(title), matching: find.byType(RichText)),
      );
      expect(
        (
          text.text.style?.fontSize,
          text.text.style?.fontWeight,
          text.text.style?.color,
          text.softWrap,
          text.overflow,
        ),
        (16, FontWeight.w600, colors.textPrimary, false, TextOverflow.ellipsis),
      );
    });

    testWidgets('should put back 4 from the start and the title 4 after it', (
      tester,
    ) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act: RTL, so the start is the right edge.
      await pump(tester, const HikaAppBar(title: title), canPop: true);

      // Assert
      final screen = tester.getSize(find.byType(HikaAppBar)).width;
      final backRect = tester.getRect(back());
      expect(screen - backRect.right, 4);
      expect(backRect.left - tester.getRect(find.text(title)).right, 4);
      semantics.dispose();
    });

    testWidgets('should put actions at the end 4 apart', (tester) async {
      // Arrange + Act: RTL, so the end is the left edge.
      await pump(
        tester,
        HikaAppBar(
          title: title,
          actions: [
            HikaIconButton.bare(
              icon: HikaIcons.phone,
              semanticLabel: 'الاتصال بالمطعم',
              onPressed: noop,
            ),
            HikaIconButton.bare(
              icon: HikaIcons.more,
              semanticLabel: 'المزيد',
              onPressed: noop,
            ),
          ],
        ),
      );

      // Assert
      final buttons = find.byType(HikaIconButton);
      final phone = tester.getRect(buttons.first);
      final more = tester.getRect(buttons.last);
      expect(more.left, 4);
      expect(phone.left - more.right, 4);
      expect(phone.right, lessThan(tester.getRect(find.text(title)).left));
    });

    testWidgets('should show no title when none is given', (tester) async {
      // Arrange + Act
      await pump(tester, const HikaAppBar(), canPop: true);

      // Assert
      expect(tester.widget<AppBar>(find.byType(AppBar)).title, isNull);
      expect(tester.getSize(find.byType(HikaAppBar)).height, 56);
    });

    testWidgets('should mark the title as a header', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();

      // Act
      await pump(tester, const HikaAppBar(title: title));

      // Assert
      expect(
        tester.getSemantics(find.text(title)),
        isSemantics(label: title, isHeader: true),
      );
      semantics.dispose();
    });
  });
}
