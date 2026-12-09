import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_dropdown_field.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';

void main() {
  const label = 'المنطقة أو القرية';
  const value = 'سيدي سالم';

  Future<void> pump(
    WidgetTester tester, {
    String? value = value,
    VoidCallback? onTap,
    String? errorText,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              HikaDropdownField(
                label: label,
                value: value,
                onTap: onTap,
                errorText: errorText,
              ),
            ],
          ),
        ),
      ),
    ),
  );

  InputDecoration decoration(WidgetTester tester) =>
      tester.widget<InputDecorator>(find.byType(InputDecorator)).decoration;

  group('HikaDropdownField', () {
    testWidgets('should call onTap when dropdown is tapped', (tester) async {
      // Arrange
      var taps = 0;
      await pump(tester, onTap: () => taps++);

      // Act
      await tester.tap(find.byType(HikaDropdownField));

      // Assert
      expect(taps, 1);
    });

    testWidgets('should show value when value is given', (tester) async {
      // Arrange + Act
      await pump(tester, onTap: () {});

      // Assert
      expect(find.text(value), findsOneWidget);
      expect(
        tester.widget<InputDecorator>(find.byType(InputDecorator)).isEmpty,
        isFalse,
      );
    });

    testWidgets('should rest the label inside when value is null', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, value: null, onTap: () {});

      // Assert
      expect(
        tester.widget<InputDecorator>(find.byType(InputDecorator)).isEmpty,
        isTrue,
      );
      expect(
        tester.getCenter(find.text(label)).dy,
        moreOrLessEquals(
          tester.getCenter(find.byType(InputDecorator)).dy,
          epsilon: 1,
        ),
      );
    });

    testWidgets('should float the label onto the border when value is given', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, onTap: () {});

      // Assert
      expect(
        tester.getCenter(find.text(label)).dy,
        moreOrLessEquals(
          tester.getTopLeft(find.byType(InputDecorator)).dy,
          epsilon: 1,
        ),
      );
    });

    testWidgets('should be 52 high when value is null', (tester) async {
      // Arrange + Act
      await pump(tester, value: null, onTap: () {});

      // Assert
      expect(tester.getSize(find.byType(InputDecorator)).height, 52);
    });

    testWidgets('should expose dropdown as one button with label and value', (
      tester,
    ) async {
      // Arrange
      final handle = tester.ensureSemantics();
      await pump(tester, onTap: () {});

      // Act
      final node = tester.getSemantics(find.text(label));

      // Assert
      expect(
        node,
        matchesSemantics(
          label: '$label\n$value',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('should be 52 high', (tester) async {
      // Arrange + Act
      await pump(tester, onTap: () {});

      // Assert
      expect(tester.getSize(find.byType(InputDecorator)).height, 52);
    });

    testWidgets('should show chevron at the end', (tester) async {
      // Arrange + Act
      await pump(tester, onTap: () {});

      // Assert
      final chevron = find.byWidgetPredicate(
        (w) => w is HikaIcon && w.icon == HikaIcons.chevronDown,
      );
      final field = tester.getRect(find.byType(InputDecorator));
      // RTL: the end side is the left.
      expect(tester.getRect(chevron).left, field.left + 16);
    });

    testWidgets('should use disabled look and lock when onTap is null', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      expect(decoration(tester).enabled, isFalse);
      expect(decoration(tester).fillColor, HikaColors.light.surfaceMuted);
      expect(
        find.byWidgetPredicate(
          (w) => w is HikaIcon && w.icon == HikaIcons.lock,
        ),
        findsOneWidget,
      );
    });

    testWidgets('should show error border when errorText is given', (
      tester,
    ) async {
      // Arrange + Act
      await pump(tester, onTap: () {}, errorText: 'اختر المنطقة');

      // Assert
      final border = decoration(tester).enabledBorder! as OutlineInputBorder;
      expect(border.borderSide.color, HikaColors.light.errorFg);
      expect(border.borderSide.width, 1.5);
    });
  });
}
