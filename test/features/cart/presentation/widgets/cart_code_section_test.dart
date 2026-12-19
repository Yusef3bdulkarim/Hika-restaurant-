import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/core/widgets/hika_field_parts.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_spinner.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_code_section.dart';

void main() {
  const colors = HikaColors.light;
  const code = 'HIKA20';
  const wrong = 'HIKA2O';
  const haveCode = 'هل لديك كود خصم';
  const label = 'كود الخصم';
  const remove = 'إزالة';
  const longCode = 'ABCDEFGHIJKLMNOPQRST';
  const notFound = 'هذا الكود غير موجود';
  const notFoundHint = 'لا فرق بين الحروف الكبيرة والصغيرة';
  const used = 'سبق استخدام هذا الكود على حسابك';
  const applied = CodeApplied(code: code, discount: 50);
  const belowMin = CodeBelowMin(code: code, minOrder: 200, left: 35);
  const refused = CodeNotFound(code: wrong);

  final l10n = lookupAppLocalizations(const Locale('ar'));
  final expired = CodeExpired(code: wrong, endsAt: DateTime(2026, 10, 15, 18));

  late List<String> appliedCodes;
  late List<bool> focusChanges;
  late int removals;

  setUp(() {
    appliedCodes = [];
    focusChanges = [];
    removals = 0;
  });

  /// Pumped again in the same test, it updates the section in place.
  Future<void> pump(
    WidgetTester tester, {
    String? promoCode,
    CodeState? state,
    bool isPricing = false,
    bool showAmounts = true,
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
                // A 360 screen, less the page margins and the card border.
                width: 326,
                child: CartCodeSection(
                  promoCode: promoCode,
                  codeState: state,
                  isPricing: isPricing,
                  showAmounts: showAmounts,
                  onApply: appliedCodes.add,
                  onRemove: () => removals++,
                  onFocusChanged: focusChanges.add,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    // The post-frame focus report, and the label moving to its place.
    await tester.pump(const Duration(milliseconds: 300));
  }

  final field = find.byType(TextField);

  /// Every text under [of], in reading order.
  List<String> textsIn(WidgetTester tester, Finder of) => [
    for (final text in tester.widgetList<Text>(
      find.descendant(of: of, matching: find.byType(Text)),
    ))
      text.data!,
  ];

  List<String> textsOf(WidgetTester tester) =>
      textsIn(tester, find.byType(CartCodeSection));

  TextField fieldOf(WidgetTester tester) => tester.widget<TextField>(field);
  String textOf(WidgetTester tester) => fieldOf(tester).controller!.text;
  bool hasFocus(WidgetTester tester) => fieldOf(tester).focusNode!.hasFocus;

  Color borderOf(WidgetTester tester) =>
      fieldOf(tester).decoration!.enabledBorder!.borderSide.color;

  Finder iconOf(HikaIcons icon) =>
      find.byWidgetPredicate((w) => w is HikaIcon && w.icon == icon);

  /// Opens the field of a cart with no code.
  Future<void> open(WidgetTester tester) async {
    await pump(tester);
    await tester.tap(find.text(haveCode));
    await tester.pumpAndSettle();
  }

  Future<void> tapApply(WidgetTester tester) async {
    await tester.tap(find.byType(HikaButton));
    await tester.pump();
  }

  Future<void> sendDone(WidgetTester tester) async {
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
  }

  /// Opens the field, types [text] and applies it: [text] is being checked.
  Future<void> check(WidgetTester tester, String text) async {
    await open(tester);
    await tester.enterText(field, text);
    await tapApply(tester);
    await pump(tester, promoCode: text, isPricing: true);
  }

  group('CartCodeSection', () {
    group('collapsed', () {
      testWidgets('should show only the closed row when there is no code', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester);

        // Assert
        expect(textsOf(tester), [haveCode]);
      });

      testWidgets('should be 56 high when closed', (tester) async {
        // Arrange + Act
        await pump(tester);

        // Assert
        expect(tester.getSize(find.byType(CartCodeSection)).height, 56);
      });

      testWidgets(
        'should have the offers icon first and the chevron last when closed',
        (tester) async {
          // Arrange + Act
          await pump(tester);

          // Assert
          final text = tester.getRect(find.text(haveCode));
          expect(
            (
              tester.getRect(iconOf(HikaIcons.offers)).left > text.right,
              tester.getRect(iconOf(HikaIcons.chevronDown)).right < text.left,
            ),
            (true, true),
          );
        },
      );

      testWidgets('should color both icons as secondary text when closed', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester);

        // Assert
        expect(
          [
            for (final icon in tester.widgetList<HikaIcon>(
              find.byType(HikaIcon),
            ))
              icon.color,
          ],
          [colors.textSecondary, colors.textSecondary],
        );
      });

      testWidgets('should be read as a button when closed', (tester) async {
        // Arrange + Act
        await pump(tester);

        // Assert
        expect(
          tester.getSemantics(find.text(haveCode)),
          isSemantics(label: haveCode, isButton: true, hasTapAction: true),
        );
      });

      testWidgets('should open the field when tapped', (tester) async {
        // Arrange
        await pump(tester);

        // Act
        await tester.tap(find.text(haveCode));
        await tester.pumpAndSettle();

        // Assert
        expect(field, findsOneWidget);
      });

      testWidgets('should focus the field when tapped', (tester) async {
        // Arrange
        await pump(tester);

        // Act
        await tester.tap(find.text(haveCode));
        await tester.pumpAndSettle();

        // Assert
        expect(hasFocus(tester), isTrue);
      });
    });

    group('open', () {
      testWidgets('should show its label and the example when empty', (
        tester,
      ) async {
        // Arrange + Act
        await open(tester);

        // Assert
        expect(
          (
            find.text(label).evaluate().length,
            find.text('مثلا HIKA20').evaluate().length,
          ),
          (1, 1),
        );
      });

      testWidgets('should keep letters and digits in capitals when typed', (
        tester,
      ) async {
        // Arrange
        await open(tester);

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
        await open(tester);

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
        await open(tester);
        await tester.enterText(field, longCode);

        // Act
        await tester.enterText(field, '${longCode}X');

        // Assert
        expect(textOf(tester), longCode);
      });

      testWidgets('should read left to right when the page is Arabic', (
        tester,
      ) async {
        // Arrange + Act
        await open(tester);

        // Assert
        expect(fieldOf(tester).textDirection, TextDirection.ltr);
      });

      testWidgets(
        'should have a button 88 wide and 52 high when its label is short',
        (tester) async {
          // Arrange
          await open(tester);

          // Act: the letters of the test font are wider than the real ones.
          await pump(tester, textScale: 0.5);

          // Assert
          expect(tester.getSize(find.byType(HikaButton)), const Size(88, 52));
        },
      );

      testWidgets('should line the button up with the field when open', (
        tester,
      ) async {
        // Arrange + Act
        await open(tester);

        // Assert
        final box = tester.getRect(field);
        final button = tester.getRect(find.byType(HikaButton));
        expect((button.top, button.bottom), (box.top, box.bottom));
      });

      testWidgets('should keep the text when the cart is priced again', (
        tester,
      ) async {
        // Arrange
        await open(tester);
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
        await open(tester);

        // Act
        await pump(tester, isPricing: true);

        // Assert
        expect(hasFocus(tester), isTrue);
      });

      testWidgets('should show no spinner when a cart with no code is priced', (
        tester,
      ) async {
        // Arrange
        await open(tester);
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
        await open(tester);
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
        await open(tester);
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
        await open(tester);

        // Act
        await tapApply(tester);

        // Assert
        expect(appliedCodes, isEmpty);
      });

      testWidgets('should send the code when sent from the keyboard', (
        tester,
      ) async {
        // Arrange
        await open(tester);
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
          await open(tester);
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
          await open(tester);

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
        await open(tester);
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
          await open(tester);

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
        await open(tester);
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
              of: find.byType(HikaButton),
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
        'should show the chip with no amount when a code from Offers is priced',
        (tester) async {
          // Arrange + Act
          await pump(tester, promoCode: code, isPricing: true);

          // Assert
          expect(textsOf(tester), [code, remove]);
        },
      );

      testWidgets(
        'should show the chip with no amount when the app is offline',
        (tester) async {
          // Arrange + Act
          await pump(tester, promoCode: code);

          // Assert
          expect(textsOf(tester), [code, remove]);
        },
      );

      testWidgets('should show the chip when the network fails after apply', (
        tester,
      ) async {
        // Arrange
        await check(tester, code);

        // Act
        await pump(tester, promoCode: code);

        // Assert
        expect(textsOf(tester), [code, remove]);
      });

      testWidgets(
        'should keep the chip when it is priced again after a failure',
        (tester) async {
          // Arrange
          await check(tester, code);
          await pump(tester, promoCode: code);

          // Act
          await pump(tester, promoCode: code, isPricing: true);

          // Assert
          expect(textsOf(tester), [code, remove]);
        },
      );
    });

    group('accepted', () {
      testWidgets(
        'should show the chip with its discount when the code is applied',
        (tester) async {
          // Arrange
          await check(tester, code);

          // Act
          await pump(tester, promoCode: code, state: applied);

          // Assert
          expect(textsOf(tester), [code, 'خصم ${l10n.money(50)}', remove]);
        },
      );

      testWidgets('should show the chip with what is left when below min', (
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

      testWidgets('should show no amount when the amounts are off', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, promoCode: code, state: applied, showAmounts: false);

        // Assert
        expect(textsOf(tester), [code, remove]);
      });

      testWidgets('should keep the chip when priced again after applied', (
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

      testWidgets('should keep the chip when priced again after below min', (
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
        ('not found', refused, [notFound, notFoundHint]),
        ('expired', expired, ['انتهت صلاحية هذا الكود يوم 15\u00A0أكتوبر']),
        ('used', const CodeUsed(code: wrong), [used]),
      ]) {
        testWidgets('should show only its reason when the code is $name', (
          tester,
        ) async {
          // Arrange + Act
          await pump(tester, promoCode: wrong, state: state);

          // Assert, after the label and the hidden example
          expect(textsIn(tester, find.byType(HikaFieldFrame)).skip(2), reasons);
        });

        testWidgets(
          'should hold the code in red when a code from Offers is $name',
          (tester) async {
            // Arrange + Act
            await pump(tester, promoCode: wrong, state: state);

            // Assert
            expect((textOf(tester), borderOf(tester)), (wrong, colors.errorFg));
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
        expect((textOf(tester), borderOf(tester)), (wrong, colors.errorFg));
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

      testWidgets('should keep the button on the field when the reason shows', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, promoCode: wrong, state: refused);

        // Assert
        final box = tester.getRect(field);
        final button = tester.getRect(find.byType(HikaButton));
        expect((button.top, button.bottom), (box.top, box.bottom));
      });

      testWidgets(
        'should stay red with no spinner when the cart is priced again',
        (tester) async {
          // Arrange
          await pump(tester, promoCode: wrong, state: refused);

          // Act
          await pump(tester, promoCode: wrong, state: refused, isPricing: true);

          // Assert
          expect(
            (borderOf(tester), find.byType(HikaSpinner).evaluate().length),
            (colors.errorFg, 0),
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
          (find.text(notFound).evaluate().length, borderOf(tester)),
          (0, colors.borderInput),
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
            (find.text(notFound).evaluate().length, borderOf(tester)),
            (0, colors.borderInput),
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
            (find.text(notFound).evaluate().length, borderOf(tester)),
            (0, colors.borderInput),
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
          (find.text(notFound).evaluate().length, borderOf(tester)),
          (1, colors.errorFg),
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
        'should hold the code of the cart when it is refused after an edit and a chip',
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
          expect((textOf(tester), borderOf(tester)), (code, colors.errorFg));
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

    group('gone from the cart', () {
      testWidgets('should close when an applied code is removed', (
        tester,
      ) async {
        // Arrange
        await check(tester, code);
        await pump(tester, promoCode: code, state: applied);

        // Act
        await pump(tester);

        // Assert
        expect(textsOf(tester), [haveCode]);
      });

      testWidgets('should close when a refused code is dropped', (
        tester,
      ) async {
        // Arrange
        await pump(tester, promoCode: wrong, state: refused);

        // Act
        await pump(tester);

        // Assert
        expect(textsOf(tester), [haveCode]);
      });

      testWidgets('should be empty when opened again', (tester) async {
        // Arrange
        await pump(tester, promoCode: wrong, state: refused);
        await pump(tester);

        // Act
        await tester.tap(find.text(haveCode));
        await tester.pumpAndSettle();

        // Assert
        expect(textOf(tester), isEmpty);
      });
    });

    group('onFocusChanged', () {
      testWidgets('should report true when the row is tapped', (tester) async {
        // Arrange
        await pump(tester);

        // Act
        await tester.tap(find.text(haveCode));
        await tester.pumpAndSettle();

        // Assert
        expect(focusChanges, [true]);
      });

      testWidgets('should report false when a code is applied', (tester) async {
        // Arrange
        await open(tester);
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
        await open(tester);

        // Act
        await sendDone(tester);

        // Assert
        expect(focusChanges, [true]);
      });

      testWidgets(
        'should report false when the chip takes the place of the field',
        (tester) async {
          // Arrange
          await open(tester);

          // Act
          await pump(tester, promoCode: code, state: applied);

          // Assert
          expect(focusChanges, [true, false]);
        },
      );

      testWidgets(
        'should report false when the closed row takes the place of the field',
        (tester) async {
          // Arrange
          await pump(tester, promoCode: wrong, state: refused);
          await tester.showKeyboard(field);
          await tester.pump();

          // Act
          await pump(tester);

          // Assert
          expect(focusChanges, [true, false]);
        },
      );

      testWidgets('should report true again when the field is opened again', (
        tester,
      ) async {
        // Arrange
        await open(tester);
        await pump(tester, promoCode: code, state: applied);
        await pump(tester);

        // Act
        await tester.tap(find.text(haveCode));
        await tester.pumpAndSettle();

        // Assert
        expect(focusChanges, [true, false, true]);
      });

      testWidgets('should report nothing when the section goes while focused', (
        tester,
      ) async {
        // Arrange
        await open(tester);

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
          await open(tester);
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
      for (final (name, promoCode, state, isOpen) in [
        ('closed', null, null, false),
        ('open', null, null, true),
        ('checking', longCode, null, true),
        ('not found', longCode, const CodeNotFound(code: longCode), false),
        (
          'expired',
          longCode,
          CodeExpired(code: longCode, endsAt: DateTime(2026, 9, 30)),
          false,
        ),
        ('used', longCode, const CodeUsed(code: longCode), false),
        (
          'applied',
          longCode,
          const CodeApplied(code: longCode, discount: 50),
          false,
        ),
      ]) {
        testWidgets('should not overflow when the code part is $name', (
          tester,
        ) async {
          // Arrange
          if (isOpen) await open(tester);

          // Act
          await pump(
            tester,
            promoCode: promoCode,
            state: state,
            isPricing: true,
            textScale: 1.3,
          );

          // Assert
          expect(tester.takeException(), isNull);
        });
      }
    });
  });
}
