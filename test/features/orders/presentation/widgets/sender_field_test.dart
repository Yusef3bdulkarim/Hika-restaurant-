import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_link_button.dart';
import 'package:hika_app/core/widgets/hika_text_field.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';
import 'package:hika_app/features/orders/domain/utils/check_sender.dart';
import 'package:hika_app/features/orders/presentation/widgets/sender_field.dart';

const _number = 'الرقم المحول منه';
const _useMine = 'استخدام رقمي';
const _missing = 'اكتب الرقم المحول منه';
const _invalid = 'اكتب رقم موبايل صحيح';
const _name = 'اسم المحول أو عنوانه';
const _optional = 'اختياري';
const _phone = '01123456789';

/// Two UTF-16 units, one visible character.
const _smile = '😀';

/// Three emoji joined by two U+200D: eight UTF-16 units, six once the server
/// takes the joiners away.
const _family = '👨\u200D👩\u200D👧';

void main() {
  late TextEditingController controller;

  /// What [SenderField.onChanged] got, in order.
  late List<String> changes;

  setUp(() {
    controller = TextEditingController();
    changes = [];
  });

  tearDown(() => controller.dispose());

  /// Pumps [field] on a 360 wide screen with the side margins of the page.
  Future<void> pump(
    WidgetTester tester,
    Widget field, {
    double textScale = 1,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: Material(
          child: Center(
            child: SizedBox(
              width: 360,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: field,
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget number({String? accountPhone = _phone, SenderError? error}) =>
      SenderField.number(
        controller: controller,
        accountPhone: accountPhone,
        error: error,
        onChanged: changes.add,
      );

  Widget name() =>
      SenderField.name(controller: controller, onChanged: changes.add);

  /// The number field with [error], cleared on the first change, as the page
  /// does.
  Widget clearedOnChange(SenderError error) {
    SenderError? shown = error;
    return StatefulBuilder(
      builder: (context, setState) => SenderField.number(
        controller: controller,
        accountPhone: _phone,
        error: shown,
        onChanged: (text) {
          changes.add(text);
          setState(() => shown = null);
        },
      ),
    );
  }

  /// Sends [value] as the keyboard would, after the field took the focus.
  Future<void> type(WidgetTester tester, TextEditingValue value) async {
    await tester.showKeyboard(find.byType(TextField));
    tester.testTextInput.updateEditingValue(value);
    await tester.pump();
  }

  group('SenderField', () {
    group('number', () {
      testWidgets('should show the title and the field of the number', (
        tester,
      ) async {
        // Act
        await pump(tester, number());

        // Assert
        expect(find.text(_number), findsNWidgets(2));
        final field = tester.widget<HikaTextField>(find.byType(HikaTextField));
        expect(field.label, _number);
        expect(field.ltr, isTrue);
        expect(field.keyboardType, TextInputType.phone);
        expect(find.text(_optional), findsNothing);
      });

      testWidgets('should call onChanged with each typed text', (tester) async {
        // Arrange
        await pump(tester, number());

        // Act
        await tester.enterText(find.byType(TextField), '010');

        // Assert
        expect(changes, ['010']);
      });

      testWidgets('should take Arabic digits as they are', (tester) async {
        // Arrange
        await pump(tester, number());

        // Act
        await tester.enterText(find.byType(TextField), '٠١١٢٣٤٥٦٧٨٩');

        // Assert
        expect(controller.text, '٠١١٢٣٤٥٦٧٨٩');
        expect(
          checkSender(PaymentMethod.vodafoneCash, controller.text),
          const SenderOk(_phone),
        );
      });

      testWidgets('should drop what is not a digit when typed', (tester) async {
        // Arrange
        await pump(tester, number());

        // Act
        await tester.enterText(find.byType(TextField), '0112 345-6789');

        // Assert
        expect(controller.text, _phone);
      });

      testWidgets('should drop the country code when +20 is pasted', (
        tester,
      ) async {
        // Arrange
        await pump(tester, number());

        // Act
        await tester.enterText(find.byType(TextField), '+20 112 345 6789');

        // Assert
        expect(controller.text, _phone);
        expect(changes, [_phone]);
        expect(
          checkSender(PaymentMethod.vodafoneCash, controller.text),
          const SenderOk(_phone),
        );
      });

      testWidgets('should stop the number at 11 digits', (tester) async {
        // Arrange
        await pump(tester, number());

        // Act
        await tester.enterText(find.byType(TextField), '011234567890');

        // Assert
        expect(controller.text, _phone);
      });

      group('use mine', () {
        testWidgets('should put the account phone in the field when tapped', (
          tester,
        ) async {
          // Arrange
          await pump(tester, number());

          // Act
          await tester.tap(find.text(_useMine));
          await tester.pump();

          // Assert
          expect(controller.text, _phone);
          expect(controller.selection.baseOffset, _phone.length);
          expect(changes, [_phone]);
        });

        testWidgets('should replace a typed number when tapped', (
          tester,
        ) async {
          // Arrange
          await pump(tester, number());
          await tester.enterText(find.byType(TextField), '0109');

          // Act
          await tester.tap(find.text(_useMine));
          await tester.pump();

          // Assert
          expect(controller.text, _phone);
          expect(changes, ['0109', _phone]);
        });

        testWidgets('should not be there when the phone is not known', (
          tester,
        ) async {
          // Act
          await pump(tester, number(accountPhone: null));

          // Assert
          expect(find.text(_useMine), findsNothing);
          expect(find.byType(HikaLinkButton), findsNothing);
        });
      });

      group('errors', () {
        for (final (error, text) in [
          (SenderError.missing, _missing),
          (SenderError.invalid, _invalid),
        ]) {
          testWidgets('should show «$text» under the field when '
              '${error.name}', (tester) async {
            // Act
            await pump(tester, number(error: error));

            // Assert
            expect(find.text(text), findsOneWidget);
            expect(
              tester
                  .widget<HikaTextField>(find.byType(HikaTextField))
                  .errorText,
              text,
            );
          });

          testWidgets('should take «$text» away when the customer types', (
            tester,
          ) async {
            // Arrange
            await pump(tester, clearedOnChange(error));

            // Act
            await tester.enterText(find.byType(TextField), '0');
            await tester.pump();

            // Assert
            expect(find.text(text), findsNothing);
            expect(changes, ['0']);
          });

          testWidgets('should take «$text» away on «استخدام رقمي»', (
            tester,
          ) async {
            // Arrange
            await pump(tester, clearedOnChange(error));

            // Act
            await tester.tap(find.text(_useMine));
            await tester.pump();

            // Assert
            expect(find.text(text), findsNothing);
          });
        }

        testWidgets('should show no error when there is none', (tester) async {
          // Act
          await pump(tester, number());

          // Assert
          expect(find.text(_missing), findsNothing);
          expect(find.text(_invalid), findsNothing);
        });
      });

      for (final (name, error) in [
        ('empty', null),
        ('with an error', SenderError.missing),
      ]) {
        testWidgets('should not overflow at 130 % font on 360 wide when '
            '$name', (tester) async {
          // Act
          await pump(tester, number(error: error), textScale: 1.3);

          // Assert
          expect(tester.takeException(), isNull);
        });
      }
    });

    group('name', () {
      testWidgets('should show the title with «اختياري» and the field', (
        tester,
      ) async {
        // Act
        await pump(tester, name());

        // Assert
        expect(
          find.text('$_name $_optional', findRichText: true),
          findsOneWidget,
        );
        final field = tester.widget<HikaTextField>(find.byType(HikaTextField));
        expect(field.label, _name);
        expect(field.ltr, isFalse);
        expect(field.errorText, isNull);
        expect(find.text(_useMine), findsNothing);
      });

      testWidgets('should call onChanged with each typed text', (tester) async {
        // Arrange
        await pump(tester, name());

        // Act
        await tester.enterText(find.byType(TextField), 'أحمد علي');

        // Assert
        expect(changes, ['أحمد علي']);
      });

      testWidgets('should take 60 characters', (tester) async {
        // Arrange
        await pump(tester, name());

        // Act
        await tester.enterText(find.byType(TextField), 'ا' * 60);

        // Assert
        expect(controller.text, 'ا' * 60);
      });

      testWidgets('should stop a pasted name at 60 characters', (tester) async {
        // Arrange
        await pump(tester, name());

        // Act
        await tester.enterText(find.byType(TextField), 'ا' * 70);

        // Assert
        expect(controller.text, 'ا' * 60);
      });

      testWidgets('should count an emoji as the server does', (tester) async {
        // Arrange
        await pump(tester, name());

        // Act
        await tester.enterText(find.byType(TextField), _smile * 31);

        // Assert
        expect(controller.text, _smile * 30);
        expect(
          checkSender(PaymentMethod.instapay, controller.text),
          isA<SenderOk>(),
        );
      });

      testWidgets('should not cut an emoji in half', (tester) async {
        // Arrange
        await pump(tester, name());

        // Act
        await tester.enterText(find.byType(TextField), '${'ا' * 59}$_smile');

        // Assert
        expect(controller.text, 'ا' * 59);
      });

      testWidgets('should not count the joiners the server takes away', (
        tester,
      ) async {
        // Arrange
        await pump(tester, name());

        // Act
        await tester.enterText(find.byType(TextField), _family * 11);

        // Assert
        expect(controller.text, _family * 10);
        expect(
          checkSender(PaymentMethod.instapay, controller.text),
          isA<SenderOk>(),
        );
      });

      testWidgets('should not count the spaces the server takes away', (
        tester,
      ) async {
        // Arrange
        await pump(tester, name());
        final text = '  ${'ا' * 30}   ${'ب' * 29}  ';

        // Act
        await tester.enterText(find.byType(TextField), text);

        // Assert
        expect(controller.text, text);
        expect(
          checkSender(PaymentMethod.instapay, controller.text),
          isA<SenderOk>(),
        );
      });

      testWidgets('should keep the end of a full name when typing inside it', (
        tester,
      ) async {
        // Arrange
        await pump(tester, name());
        final full = '${'ا' * 30}${'ب' * 30}';
        await type(
          tester,
          TextEditingValue(
            text: full,
            selection: const TextSelection.collapsed(offset: 30),
          ),
        );

        // Act
        await type(
          tester,
          TextEditingValue(
            text: '${'ا' * 30}ج${'ب' * 30}',
            selection: const TextSelection.collapsed(offset: 31),
          ),
        );

        // Assert
        expect(controller.text, full);
        expect(controller.selection, const TextSelection.collapsed(offset: 30));
      });

      testWidgets('should cut only the pasted part when pasting inside', (
        tester,
      ) async {
        // Arrange
        await pump(tester, name());
        final start = '${'ا' * 10}${'ب' * 45}';
        await type(
          tester,
          TextEditingValue(
            text: start,
            selection: const TextSelection.collapsed(offset: 10),
          ),
        );

        // Act
        await type(
          tester,
          TextEditingValue(
            text: '${'ا' * 10}${'ج' * 10}${'ب' * 45}',
            selection: const TextSelection.collapsed(offset: 20),
          ),
        );

        // Assert
        expect(controller.text, '${'ا' * 10}${'ج' * 5}${'ب' * 45}');
        expect(controller.selection, const TextSelection.collapsed(offset: 15));
      });

      testWidgets('should not overflow at 130 % font on 360 wide', (
        tester,
      ) async {
        // Act
        await pump(tester, name(), textScale: 1.3);

        // Assert
        expect(tester.takeException(), isNull);
      });
    });
  });
}
