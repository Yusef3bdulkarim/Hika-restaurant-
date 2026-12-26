import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_spinner.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_code_box.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_code_section.dart';

void main() {
  const colors = HikaColors.light;
  const code = 'HIKA20';
  const wrong = 'HIKA2O';
  const hint = 'أدخل كود الخصم';
  const apply = 'تطبيق';
  const remove = 'إزالة';
  const longCode = 'ABCDEFGHIJKLMNOPQRST';
  const notFound = 'هذا الكود غير موجود';
  const unchecked = 'تعذر التحقق من الكود';
  const retry = 'إعادة المحاولة';
  const used = 'سبق استخدام هذا الكود على حسابك';
  const applied = CodeApplied(code: code, discount: 50);
  const belowMin = CodeBelowMin(code: code, minOrder: 200, left: 35);
  const refused = CodeNotFound(code: wrong);

  final l10n = lookupAppLocalizations(const Locale('ar'));
  final expired = CodeExpired(code: wrong, endsAt: DateTime(2026, 10, 15, 18));

  late List<String> appliedCodes;
  late List<bool> focusChanges;
  late int removals;
  late int retries;

  setUp(() {
    appliedCodes = [];
    focusChanges = [];
    removals = 0;
    retries = 0;
  });

  /// Pumped again in the same test, it updates the section in place.
  Future<void> pump(
    WidgetTester tester, {
    String? promoCode,
    CodeState? state,
    bool isPricing = false,
    bool isUnchecked = false,
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: Material(
            child: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                // A 360 screen, less the page margins, the card border and its
                // padding.
                width: 294,
                child: CartCodeSection(
                  promoCode: promoCode,
                  codeState: state,
                  isPricing: isPricing,
                  isUnchecked: isUnchecked,
                  onApply: appliedCodes.add,
                  onRetry: () => retries++,
                  onRemove: () => removals++,
                  onFocusChanged: focusChanges.add,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    // The post-frame focus report.
    await tester.pump();
  }

  final field = find.byType(TextField);

  /// Every text of the section, in reading order.
  List<String> textsOf(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(
      find.descendant(
        of: find.byType(CartCodeSection),
        matching: find.byType(Text),
      ),
    ))
      text.data!,
  ];

  TextField fieldOf(WidgetTester tester) => tester.widget<TextField>(field);
  String textOf(WidgetTester tester) => fieldOf(tester).controller!.text;
  bool hasFocus(WidgetTester tester) => fieldOf(tester).focusNode!.hasFocus;

  bool isRed(WidgetTester tester) =>
      tester.widget<CartCodeField>(find.byType(CartCodeField)).isRefused;

  CartCodeOnCart onCartOf(WidgetTester tester) =>
      tester.widget<CartCodeOnCart>(find.byType(CartCodeOnCart));

  /// Focuses the field of a cart with no code.
  Future<void> focus(WidgetTester tester) async {
    await pump(tester);
    await tester.tap(field);
    await tester.pump();
  }

  Future<void> tapApply(WidgetTester tester) async {
    // At its place: while checking, the label takes no taps.
    await tester.tapAt(tester.getCenter(find.text(apply)));
    await tester.pump();
  }

  Future<void> sendDone(WidgetTester tester) async {
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
  }

  /// Types [text] in the field and applies it: [text] is being checked.
  Future<void> check(WidgetTester tester, String text) async {
    await focus(tester);
    await tester.enterText(field, text);
    await tapApply(tester);
    await pump(tester, promoCode: text, isPricing: true);
  }

  group('CartCodeSection', () {
    group('empty', () {
      testWidgets('should show the hint and «تطبيق» when there is no code', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester);

        // Assert
        expect(textsOf(tester), [hint, apply]);
      });

      testWidgets('should not take the focus by itself when shown', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester);

        // Assert
        expect(hasFocus(tester), isFalse);
        expect(focusChanges, isEmpty);
      });

      testWidgets('should bring no padding when shown', (tester) async {
        // Arrange + Act
        await pump(tester);

        // Assert
        expect(
          tester.getRect(find.byType(CartCodeField)),
          tester.getRect(find.byType(CartCodeSection)),
        );
      });
    });

    group('typing', () {
      testWidgets('should keep letters and digits in capitals when typed', (
        tester,
      ) async {
        // Arrange
        await focus(tester);

        // Act
        await tester.enterText(field, 'hika 20');

        // Assert
        expect(textOf(tester), code);
      });

      testWidgets('should keep letters and digits in capitals when pasted', (
        tester,
      ) async {
        // Arrange
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (call) async =>
              call.method == 'Clipboard.getData' ? {'text': 'hika 20'} : null,
        );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            SystemChannels.platform,
            null,
          ),
        );
        await focus(tester);

        // Act
        await tester
            .state<EditableTextState>(find.byType(EditableText))
            .pasteText(SelectionChangedCause.toolbar);
        await tester.pump();

        // Assert
        expect(textOf(tester), code);
      });

      testWidgets('should not take a 21st character when the field is full', (
        tester,
      ) async {
        // Arrange
        await focus(tester);
        await tester.enterText(field, longCode);

        // Act
        await tester.enterText(field, '${longCode}X');

        // Assert
        expect(textOf(tester), longCode);
      });

      testWidgets('should keep the text when the cart is priced again', (
        tester,
      ) async {
        // Arrange
        await focus(tester);
        await tester.enterText(field, code);

        // Act
        await pump(tester, isPricing: true);

        // Assert
        expect(textOf(tester), code);
      });

      testWidgets('should keep the focus when the cart is priced again', (
        tester,
      ) async {
        // Arrange
        await focus(tester);

        // Act
        await pump(tester, isPricing: true);

        // Assert
        expect(hasFocus(tester), isTrue);
      });

      testWidgets('should show no spinner when a cart with no code is priced', (
        tester,
      ) async {
        // Arrange
        await focus(tester);
        await tester.enterText(field, code);

        // Act
        await pump(tester, isPricing: true);

        // Assert
        expect(find.byType(HikaSpinner), findsNothing);
      });
    });

    group('apply', () {
      testWidgets('should send the code when tapped', (tester) async {
        // Arrange
        await focus(tester);
        await tester.enterText(field, 'hika20');

        // Act
        await tapApply(tester);

        // Assert
        expect(appliedCodes, [code]);
      });

      testWidgets('should take the focus off the field when tapped', (
        tester,
      ) async {
        // Arrange
        await focus(tester);
        await tester.enterText(field, code);

        // Act
        await tapApply(tester);

        // Assert
        expect(hasFocus(tester), isFalse);
      });

      testWidgets('should send nothing when tapped with an empty field', (
        tester,
      ) async {
        // Arrange
        await focus(tester);

        // Act
        await tapApply(tester);

        // Assert
        expect(appliedCodes, isEmpty);
      });

      testWidgets('should send the code when sent from the keyboard', (
        tester,
      ) async {
        // Arrange
        await focus(tester);
        await tester.enterText(field, 'hika20');

        // Act
        await sendDone(tester);

        // Assert
        expect(appliedCodes, [code]);
      });

      testWidgets(
        'should take the focus off the field when sent from the keyboard',
        (tester) async {
          // Arrange
          await focus(tester);
          await tester.enterText(field, code);

          // Act
          await sendDone(tester);

          // Assert
          expect(hasFocus(tester), isFalse);
        },
      );

      testWidgets(
        'should send nothing when sent from the keyboard with an empty field',
        (tester) async {
          // Arrange
          await focus(tester);

          // Act
          await sendDone(tester);

          // Assert
          expect(appliedCodes, isEmpty);
        },
      );

      testWidgets('should focus the field when tapped with an empty field', (
        tester,
      ) async {
        // Arrange
        await focus(tester);
        fieldOf(tester).focusNode!.unfocus();
        await tester.pump();

        // Act
        await tapApply(tester);

        // Assert
        expect(hasFocus(tester), isTrue);
      });

      testWidgets(
        'should keep the focus when sent from the keyboard with an empty field',
        (tester) async {
          // Arrange
          await focus(tester);

          // Act
          await sendDone(tester);

          // Assert
          expect(hasFocus(tester), isTrue);
        },
      );

      testWidgets('should keep the text when the code could not be saved', (
        tester,
      ) async {
        // Arrange
        await focus(tester);
        await tester.enterText(field, code);
        await tapApply(tester);

        // Act
        await pump(tester);

        // Assert
        expect(textOf(tester), code);
      });
    });

    group('checking', () {
      testWidgets(
        'should show the spinner in the button when the answer is not here',
        (tester) async {
          // Arrange + Act
          await check(tester, code);

          // Assert
          expect(
            find.descendant(
              of: find.byType(CartCodeField),
              matching: find.byType(HikaSpinner),
            ),
            findsOneWidget,
          );
        },
      );

      testWidgets('should keep the code in a read-only field when checking', (
        tester,
      ) async {
        // Arrange + Act
        await check(tester, code);

        // Assert
        expect((textOf(tester), fieldOf(tester).readOnly), (code, true));
      });

      testWidgets('should send nothing more when tapped again', (tester) async {
        // Arrange
        await check(tester, code);

        // Act
        await tapApply(tester);

        // Assert
        expect(appliedCodes, [code]);
      });

      testWidgets(
        'should send nothing more when sent from the keyboard again',
        (tester) async {
          // Arrange
          await check(tester, code);

          // Act
          await sendDone(tester);

          // Assert
          expect(appliedCodes, [code]);
        },
      );

      testWidgets('should not focus the field when it is tapped', (
        tester,
      ) async {
        // Arrange
        await check(tester, code);

        // Act
        await tester.tap(field, warnIfMissed: false);
        await tester.pump();

        // Assert
        expect(hasFocus(tester), isFalse);
      });
    });

    group('not checked', () {
      testWidgets(
        'should show the code with no amount when a code from Offers is priced',
        (tester) async {
          // Arrange + Act
          await pump(tester, promoCode: code, isPricing: true);

          // Assert
          expect(textsOf(tester), [code, remove]);
        },
      );

      testWidgets(
        'should show the code with no amount when it was not asked about yet',
        (tester) async {
          // Arrange + Act
          await pump(tester, promoCode: code);

          // Assert
          expect(textsOf(tester), [code, remove]);
        },
      );

      testWidgets('should show the code with no amount when a code from Offers '
          'comes to the empty field', (tester) async {
        // Arrange
        await pump(tester);

        // Act
        await pump(tester, promoCode: code, isPricing: true);

        // Assert
        expect(textsOf(tester), [code, remove]);
      });

      testWidgets('should show the code with no amount when a code from Offers '
          'takes the place of a refused one', (tester) async {
        // Arrange
        await check(tester, wrong);
        await pump(tester, promoCode: wrong, state: refused);

        // Act
        await pump(tester, promoCode: code, isPricing: true);

        // Assert
        expect(textsOf(tester), [code, remove]);
      });

      testWidgets('should show the code, why and a retry when the check fails '
          'after apply', (tester) async {
        // Arrange
        await check(tester, code);

        // Act
        await pump(tester, promoCode: code, isUnchecked: true);

        // Assert
        expect(textsOf(tester), [code, remove, unchecked, retry]);
      });

      testWidgets('should read why when the check fails', (tester) async {
        // Arrange + Act
        await pump(tester, promoCode: code, isUnchecked: true);

        // Assert
        expect(
          tester.getSemantics(find.text(unchecked)),
          isSemantics(label: unchecked, isLiveRegion: true),
        );
      });

      testWidgets('should call onRetry when the retry is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester, promoCode: code, isUnchecked: true);

        // Act
        await tester.tap(find.text(retry));

        // Assert
        expect(retries, 1);
      });

      testWidgets('should check in the field when the retry is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester, promoCode: code, isUnchecked: true);
        await tester.tap(find.text(retry));

        // Act
        await pump(tester, promoCode: code, isPricing: true);

        // Assert
        expect(textOf(tester), code);
        expect(find.byType(HikaSpinner), findsOneWidget);
        expect(find.text(unchecked), findsNothing);
      });

      testWidgets('should not overflow at 130 % font when the check '
          'failed', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          promoCode: longCode,
          isUnchecked: true,
          textScale: 1.3,
        );

        // Assert
        expect(tester.takeException(), isNull);
      });

      testWidgets(
        'should keep the code when it is priced again after a failure',
        (tester) async {
          // Arrange
          await check(tester, code);
          await pump(tester, promoCode: code, isUnchecked: true);

          // Act
          await pump(tester, promoCode: code, isPricing: true);

          // Assert
          expect(textsOf(tester), [code, remove]);
        },
      );
    });

    group('accepted', () {
      testWidgets(
        'should show the code with its discount when the code is applied',
        (tester) async {
          // Arrange
          await check(tester, code);

          // Act
          await pump(tester, promoCode: code, state: applied);

          // Assert
          expect(textsOf(tester), [code, 'خصم ${l10n.money(50)}', remove]);
        },
      );

      testWidgets('should show the code with what is left when below min', (
        tester,
      ) async {
        // Arrange
        await check(tester, code);

        // Act
        await pump(tester, promoCode: code, state: belowMin);

        // Assert
        expect(textsOf(tester), [
          code,
          remove,
          'يطبق HIKA20 على الطلبات من ${l10n.money(200)}',
          'تبقى ${l10n.money(35)}',
        ]);
      });

      testWidgets('should keep the code when priced again after applied', (
        tester,
      ) async {
        // Arrange
        await check(tester, code);
        await pump(tester, promoCode: code, state: applied);

        // Act
        await pump(tester, promoCode: code, isPricing: true);

        // Assert
        expect(textsOf(tester), [code, remove]);
      });

      testWidgets('should keep the code when priced again after below min', (
        tester,
      ) async {
        // Arrange
        await check(tester, code);
        await pump(tester, promoCode: code, state: belowMin);

        // Act
        await pump(tester, promoCode: code, isPricing: true);

        // Assert
        expect(textsOf(tester), [code, remove]);
      });

      testWidgets('should be green when the code is applied', (tester) async {
        // Arrange + Act
        await pump(tester, promoCode: code, state: applied);

        // Assert
        expect(onCartOf(tester).isApplied, isTrue);
      });

      for (final (name, state) in [
        ('not checked yet', null),
        ('below min', belowMin),
      ]) {
        testWidgets('should not be green when the code is $name', (
          tester,
        ) async {
          // Arrange + Act
          await pump(tester, promoCode: code, state: state);

          // Assert
          expect(onCartOf(tester).isApplied, isFalse);
        });
      }

      testWidgets('should show no amount when the discount is 0', (
        tester,
      ) async {
        // Arrange + Act
        await pump(
          tester,
          promoCode: code,
          state: const CodeApplied(code: code, discount: 0),
        );

        // Assert
        expect(textsOf(tester), [code, remove]);
      });

      testWidgets('should call onRemove when «إزالة» is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester, promoCode: code, state: applied);

        // Act
        await tester.tap(find.text(remove));

        // Assert
        expect(removals, 1);
      });
    });

    group('refused', () {
      for (final (name, state, reasons) in [
        ('not found', refused, [notFound]),
        ('expired', expired, ['انتهت صلاحية هذا الكود يوم 15\u00A0أكتوبر']),
        ('used', const CodeUsed(code: wrong), [used]),
      ]) {
        testWidgets('should show only its reason when the code is $name', (
          tester,
        ) async {
          // Arrange + Act
          await pump(tester, promoCode: wrong, state: state);

          // Assert, after the hidden hint and «تطبيق»
          expect(textsOf(tester).skip(2), reasons);
        });

        testWidgets(
          'should hold the code in red when a code from Offers is $name',
          (tester) async {
            // Arrange + Act
            await pump(tester, promoCode: wrong, state: state);

            // Assert
            expect((textOf(tester), isRed(tester)), (wrong, true));
          },
        );
      }

      testWidgets('should turn red when the typed code is refused', (
        tester,
      ) async {
        // Arrange
        await check(tester, wrong);

        // Act
        await pump(tester, promoCode: wrong, state: refused);

        // Assert
        expect((textOf(tester), isRed(tester)), (wrong, true));
      });

      testWidgets('should take typing again when the code is refused', (
        tester,
      ) async {
        // Arrange
        await check(tester, wrong);

        // Act
        await pump(tester, promoCode: wrong, state: refused);

        // Assert
        expect(fieldOf(tester).readOnly, isFalse);
      });

      testWidgets(
        'should name the day before when the code ended at midnight',
        (tester) async {
          // Arrange + Act
          await pump(
            tester,
            promoCode: wrong,
            state: CodeExpired(code: wrong, endsAt: DateTime(2026, 10, 16)),
          );

          // Assert
          expect(
            find.text('انتهت صلاحية هذا الكود يوم 15\u00A0أكتوبر'),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'should stay red with no spinner when the cart is priced again',
        (tester) async {
          // Arrange
          await pump(tester, promoCode: wrong, state: refused);

          // Act
          await pump(tester, promoCode: wrong, state: refused, isPricing: true);

          // Assert
          expect(
            (isRed(tester), find.byType(HikaSpinner).evaluate().length),
            (true, 0),
          );
        },
      );

      testWidgets('should drop the red when the text is edited', (
        tester,
      ) async {
        // Arrange
        await pump(tester, promoCode: wrong, state: refused);

        // Act
        await tester.enterText(field, 'HIKA2');
        await tester.pump();

        // Assert
        expect(
          (find.text(notFound).evaluate().length, isRed(tester)),
          (0, false),
        );
      });

      testWidgets(
        'should not turn red again when the cart is priced after an edit',
        (tester) async {
          // Arrange
          await pump(tester, promoCode: wrong, state: refused);
          await tester.enterText(field, code);

          // Act
          await pump(tester, promoCode: wrong, state: refused, isPricing: true);

          // Assert
          expect(
            (find.text(notFound).evaluate().length, isRed(tester)),
            (0, false),
          );
        },
      );

      testWidgets(
        'should not turn red when a new code is applied and not on the cart yet',
        (tester) async {
          // Arrange
          await pump(tester, promoCode: wrong, state: refused);
          await tester.enterText(field, code);

          // Act
          await tapApply(tester);

          // Assert
          expect(
            (find.text(notFound).evaluate().length, isRed(tester)),
            (0, false),
          );
        },
      );

      testWidgets('should check the new code when it reaches the cart', (
        tester,
      ) async {
        // Arrange
        await pump(tester, promoCode: wrong, state: refused);
        await tester.enterText(field, code);
        await tapApply(tester);

        // Act
        await pump(tester, promoCode: code, isPricing: true);

        // Assert
        expect(
          (textOf(tester), find.byType(HikaSpinner).evaluate().length),
          (code, 1),
        );
      });

      testWidgets('should turn red again when the same code is applied', (
        tester,
      ) async {
        // Arrange
        await pump(tester, promoCode: wrong, state: refused);
        await tester.enterText(field, 'HIKA2');
        await tester.enterText(field, wrong);
        await tester.pump();

        // Act
        await tapApply(tester);

        // Assert
        expect(
          (find.text(notFound).evaluate().length, isRed(tester)),
          (1, true),
        );
      });

      testWidgets('should show no spinner when the same code is applied', (
        tester,
      ) async {
        // Arrange
        await pump(tester, promoCode: wrong, state: refused);
        await tester.enterText(field, 'HIKA2');
        await tester.enterText(field, wrong);
        await tester.pump();

        // Act
        await tapApply(tester);

        // Assert
        expect(find.byType(HikaSpinner), findsNothing);
      });

      testWidgets(
        'should hold the code of the cart when it is refused after an edit and an answer',
        (tester) async {
          // Arrange
          await pump(
            tester,
            promoCode: code,
            state: const CodeNotFound(code: code),
          );
          await tester.enterText(field, 'ABC');
          await pump(tester, promoCode: code, state: applied);

          // Act
          await pump(
            tester,
            promoCode: code,
            state: const CodeUsed(code: code),
          );

          // Assert
          expect((textOf(tester), isRed(tester)), (code, true));
        },
      );

      testWidgets(
        'should follow the cart when another code comes from outside',
        (tester) async {
          // Arrange
          await pump(tester, promoCode: wrong, state: refused);

          // Act
          await pump(
            tester,
            promoCode: 'OLD10',
            state: const CodeUsed(code: 'OLD10'),
          );

          // Assert
          expect(textOf(tester), 'OLD10');
        },
      );
    });

    group('reason', () {
      final belowMinText = 'يطبق HIKA20 على الطلبات من ${l10n.money(200)}';
      final leftText = 'تبقى ${l10n.money(35)}';

      for (final (name, promoCode, state, icon, color, lines) in [
        (
          'below min',
          code,
          belowMin,
          HikaIcons.info,
          colors.warningFg,
          [belowMinText, leftText],
        ),
        (
          'not found',
          wrong,
          refused,
          HikaIcons.error,
          colors.errorFg,
          [notFound],
        ),
      ]) {
        testWidgets('should color only its first line when the code is $name', (
          tester,
        ) async {
          // Arrange + Act
          await pump(tester, promoCode: promoCode, state: state);

          // Assert
          Color? colorOf(String text) =>
              tester.widget<Text>(find.text(text)).style!.color;
          expect(lines.map(colorOf), [
            color,
            for (final _ in lines.skip(1)) colors.textSecondary,
          ]);
        });

        testWidgets('should have its icon when the code is $name', (
          tester,
        ) async {
          // Arrange + Act
          await pump(tester, promoCode: promoCode, state: state);

          // Assert
          final shown = tester.widget<HikaIcon>(find.byType(HikaIcon));
          expect((shown.icon, shown.color), (icon, color));
        });

        testWidgets(
          'should be one live region with all its lines when the code is $name',
          (tester) async {
            // Arrange + Act
            await pump(tester, promoCode: promoCode, state: state);

            // Assert
            expect(
              tester.getSemantics(find.text(lines.first)),
              isSemantics(label: lines.join('\n'), isLiveRegion: true),
            );
          },
        );
      }

      testWidgets('should be 8 under the box when shown', (tester) async {
        // Arrange + Act
        await pump(tester, promoCode: wrong, state: refused);

        // Assert
        expect(
          tester.getTopLeft(find.text(notFound)).dy,
          tester.getBottomLeft(find.byType(CartCodeField)).dy + 8,
        );
      });
    });

    group('gone from the cart', () {
      for (final (name, promoCode, state) in [
        ('an applied code is removed', code, applied),
        ('a refused code is dropped', wrong, refused),
      ]) {
        testWidgets('should show the empty field when $name', (tester) async {
          // Arrange
          await pump(tester, promoCode: promoCode, state: state);

          // Act
          await pump(tester);

          // Assert
          expect(textsOf(tester), [hint, apply]);
          expect(textOf(tester), isEmpty);
        });

        testWidgets('should not take the focus when $name', (tester) async {
          // Arrange
          await pump(tester, promoCode: promoCode, state: state);

          // Act
          await pump(tester);

          // Assert
          expect(hasFocus(tester), isFalse);
          expect(focusChanges, isEmpty);
        });
      }

      testWidgets('should not take the focus back when a code typed here is '
          'removed', (tester) async {
        // Arrange
        await check(tester, code);
        await pump(tester, promoCode: code, state: applied);

        // Act
        await pump(tester);

        // Assert
        expect(hasFocus(tester), isFalse);
        expect(focusChanges, [true, false]);
      });

      testWidgets('should not check a code in the field when it comes again '
          'from Offers', (tester) async {
        // Arrange
        await check(tester, code);
        await pump(tester, promoCode: code, state: applied);
        await pump(tester);

        // Act
        await pump(tester, promoCode: code, isPricing: true);

        // Assert
        expect(textsOf(tester), [code, remove]);
      });
    });

    group('onFocusChanged', () {
      testWidgets('should report true when the field is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester);

        // Act
        await tester.tap(field);
        await tester.pump();

        // Assert
        expect(focusChanges, [true]);
      });

      testWidgets('should report false when a code is applied', (tester) async {
        // Arrange
        await focus(tester);
        await tester.enterText(field, code);

        // Act
        await tapApply(tester);

        // Assert
        expect(focusChanges, [true, false]);
      });

      testWidgets('should report nothing more when the empty field is sent', (
        tester,
      ) async {
        // Arrange
        await focus(tester);

        // Act
        await sendDone(tester);

        // Assert
        expect(focusChanges, [true]);
      });

      testWidgets(
        'should report false when the code on the cart takes its place',
        (tester) async {
          // Arrange
          await focus(tester);

          // Act
          await pump(tester, promoCode: code, state: applied);

          // Assert
          expect(focusChanges, [true, false]);
        },
      );

      testWidgets(
        'should report true again when the field is back and tapped',
        (tester) async {
          // Arrange
          await focus(tester);
          await pump(tester, promoCode: code, state: applied);
          await pump(tester);

          // Act
          await tester.tap(field);
          await tester.pump();

          // Assert
          expect(focusChanges, [true, false, true]);
        },
      );

      testWidgets('should report nothing when the section goes while focused', (
        tester,
      ) async {
        // Arrange
        await focus(tester);

        // Act
        await tester.pumpWidget(const SizedBox());
        await tester.pump();

        // Assert
        expect(focusChanges, [true]);
      });
    });

    group('dispose', () {
      testWidgets(
        'should dispose the controller and the focus node when removed',
        (tester) async {
          // Arrange
          await focus(tester);
          final TextField(:controller, :focusNode) = fieldOf(tester);

          // Act
          await tester.pumpWidget(const SizedBox());

          // Assert
          expect(() => controller!.addListener(() {}), throwsFlutterError);
          expect(() => focusNode!.addListener(() {}), throwsFlutterError);
        },
      );
    });

    group('360 wide and 130 % font', () {
      for (final (name, promoCode, state) in [
        ('empty', null, null),
        ('not checked yet', longCode, null),
        ('not found', longCode, const CodeNotFound(code: longCode)),
        (
          'expired',
          longCode,
          CodeExpired(code: longCode, endsAt: DateTime(2026, 9, 30)),
        ),
        ('used', longCode, const CodeUsed(code: longCode)),
        (
          'applied with a long amount',
          longCode,
          const CodeApplied(code: longCode, discount: 12500),
        ),
        (
          'below min',
          longCode,
          const CodeBelowMin(code: longCode, minOrder: 12500, left: 12460),
        ),
      ]) {
        testWidgets('should not overflow when the code part is $name', (
          tester,
        ) async {
          // Arrange + Act
          await pump(
            tester,
            promoCode: promoCode,
            state: state,
            textScale: 1.3,
          );

          // Assert
          expect(tester.takeException(), isNull);
        });
      }

      testWidgets('should not overflow when a long code is checked', (
        tester,
      ) async {
        // Arrange
        await check(tester, longCode);

        // Act
        await pump(
          tester,
          promoCode: longCode,
          isPricing: true,
          textScale: 1.3,
        );

        // Assert
        expect(find.byType(HikaSpinner), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    });
  });
}
