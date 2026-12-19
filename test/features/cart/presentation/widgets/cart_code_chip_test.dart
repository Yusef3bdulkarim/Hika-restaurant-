import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_code_chip.dart';

void main() {
  const colors = HikaColors.light;
  const code = 'HIKA20';
  const longCode = 'ABCDEFGHIJKLMNOPQRST';
  const remove = 'إزالة';
  const applied = CodeApplied(code: code, discount: 50);
  const belowMin = CodeBelowMin(code: code, minOrder: 200, left: 35);

  final l10n = lookupAppLocalizations(const Locale('ar'));
  final discountText = 'خصم ${l10n.money(50)}';
  final belowMinText = 'يطبق HIKA20 على الطلبات من ${l10n.money(200)}';
  final leftText = 'تبقى ${l10n.money(35)}';

  Future<void> pump(
    WidgetTester tester,
    CodeState? state, {
    String code = code,
    bool showAmounts = true,
    VoidCallback? onRemove,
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
            // A 360 screen, less the page margins and the card border.
            width: 326,
            child: CartCodeChip(
              code: code,
              state: state,
              showAmounts: showAmounts,
              onRemove: onRemove ?? () {},
            ),
          ),
        ),
      ),
    ),
  );

  /// Every text of the chip, in reading order.
  List<String> textsOf(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(find.byType(Text))) text.data!,
  ];

  Color? colorOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!.color;

  Finder iconOf(HikaIcons icon) =>
      find.byWidgetPredicate((w) => w is HikaIcon && w.icon == icon);

  group('CartCodeChip', () {
    group('code', () {
      testWidgets('should read left to right when the page is Arabic', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, applied);

        // Assert
        expect(
          tester.widget<Text>(find.text(code)).textDirection,
          TextDirection.ltr,
        );
      });

      testWidgets('should sit on the green tint when shown', (tester) async {
        // Arrange + Act
        await pump(tester, applied);

        // Assert
        final box = tester.widget<Container>(
          find.ancestor(of: find.text(code), matching: find.byType(Container)),
        );
        expect((box.decoration! as BoxDecoration).color, colors.positiveTint);
      });

      testWidgets('should have the offers icon before it when shown', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, applied);

        // Assert
        expect(
          tester.getTopLeft(iconOf(HikaIcons.offers)).dx,
          greaterThan(tester.getTopRight(find.text(code)).dx),
        );
      });
    });

    group('applied', () {
      testWidgets('should show the discount when the code takes money off', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, applied);

        // Assert
        expect(textsOf(tester), [code, discountText, remove]);
      });

      testWidgets('should show no amount when the discount is 0', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, const CodeApplied(code: code, discount: 0));

        // Assert
        expect(textsOf(tester), [code, remove]);
      });
    });

    group('no answer', () {
      testWidgets('should show no amount when the state is null', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, null);

        // Assert
        expect(textsOf(tester), [code, remove]);
      });

      testWidgets('should be 56 high when only the code is shown', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, null);

        // Assert
        expect(tester.getSize(find.byType(CartCodeChip)).height, 56);
      });
    });

    group('below min', () {
      testWidgets('should show the lowest order and what is left when below', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, belowMin);

        // Assert
        expect(textsOf(tester), [code, remove, belowMinText, leftText]);
      });

      testWidgets('should color only the reason as a warning when below', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, belowMin);

        // Assert
        expect(
          (colorOf(tester, belowMinText), colorOf(tester, leftText)),
          (colors.warningFg, colors.textSecondary),
        );
      });

      testWidgets('should show the info icon when below', (tester) async {
        // Arrange + Act
        await pump(tester, belowMin);

        // Assert
        expect(iconOf(HikaIcons.info), findsOneWidget);
      });

      testWidgets('should be one live region with both lines when below', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, belowMin);

        // Assert
        expect(
          tester.getSemantics(find.text(belowMinText)),
          isSemantics(label: '$belowMinText\n$leftText', isLiveRegion: true),
        );
      });
    });

    group('amounts off', () {
      testWidgets('should show the chip only when the code is applied', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, applied, showAmounts: false);

        // Assert
        expect(textsOf(tester), [code, remove]);
      });

      testWidgets('should show the chip only when the code is below min', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, belowMin, showAmounts: false);

        // Assert
        expect(textsOf(tester), [code, remove]);
      });
    });

    group('remove', () {
      testWidgets('should call onRemove when tapped', (tester) async {
        // Arrange
        var calls = 0;
        await pump(tester, applied, onRemove: () => calls++);

        // Act
        await tester.tap(find.text(remove));

        // Assert
        expect(calls, 1);
      });

      testWidgets('should name the code when read by a screen reader', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, applied);

        // Assert
        expect(
          tester.getSemantics(find.text(remove)),
          isSemantics(
            label: 'إزالة الكود HIKA20',
            isButton: true,
            hasTapAction: true,
          ),
        );
      });

      testWidgets('should be at least 48 on each side when shown', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, applied);

        // Assert
        final size = tester.getSize(
          find.ancestor(
            of: find.text(remove),
            matching: find.byType(GestureDetector),
          ),
        );
        expect(size.shortestSide, greaterThanOrEqualTo(48));
      });
    });

    group('long code at 360 wide and 130 % font', () {
      for (final (name, state) in const [
        ('applied', CodeApplied(code: longCode, discount: 50)),
        ('below min', CodeBelowMin(code: longCode, minOrder: 200, left: 35)),
        ('not checked yet', null),
      ]) {
        testWidgets('should not overflow when the code is $name', (
          tester,
        ) async {
          // Arrange + Act
          await pump(tester, state, code: longCode, textScale: 1.3);

          // Assert
          expect(tester.takeException(), isNull);
        });
      }

      testWidgets(
        'should show every letter when the code is wider than the row',
        (tester) async {
          // Arrange + Act
          await pump(tester, null, code: longCode, textScale: 1.3);

          // Assert
          expect(
            tester
                .renderObject<RenderParagraph>(find.text(longCode))
                .didExceedMaxLines,
            isFalse,
          );
        },
      );

      testWidgets(
        'should put the discount under the code when both do not fit',
        (tester) async {
          // Arrange + Act
          await pump(
            tester,
            const CodeApplied(code: longCode, discount: 50),
            code: longCode,
            textScale: 1.3,
          );

          // Assert
          expect(
            tester.getTopLeft(find.text(discountText)).dy,
            greaterThan(tester.getBottomLeft(find.text(longCode)).dy),
          );
        },
      );
    });
  });
}
