import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_text_field.dart';
import 'package:hika_app/core/widgets/hika_toggle_chip.dart';
import 'package:hika_app/features/address/domain/utils/address_rules.dart';
import 'package:hika_app/features/address/presentation/bloc/address_form_bloc.dart';
import 'package:hika_app/features/address/presentation/widgets/address_name_field.dart';

const _title = 'اسم العنوان';
const _home = 'البيت';
const _work = 'العمل';
const _other = 'آخر';
const _typed = 'بيت الجد';
const _example = 'بيت العائلة';
const _missing = 'اختر اسم العنوان';
const _empty = 'اكتب اسم العنوان';
const _taken = 'هذا الاسم مستخدم لعنوان آخر';

/// 20 UTF-16 units.
const _full = 'بيت العائلة القديم ب';

/// One visible character of 11 units.
const _family = '👨‍👩‍👧‍👦';

void main() {
  const colors = HikaColors.light;

  late TextEditingController controller;
  late List<AddressLabelChoice> chosen;
  late List<String> typed;

  setUp(() {
    controller = TextEditingController();
    chosen = [];
    typed = [];
  });
  tearDown(() => controller.dispose());

  /// Pumps the field 328 wide in a scroll, as in the page on a 360 screen.
  Future<void> pump(
    WidgetTester tester, {
    List<AddressLabelChoice> offered = AddressLabelChoice.values,
    AddressLabelChoice? choice,
    NameError? error,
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
          child: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: 328,
              child: SingleChildScrollView(
                child: AddressNameField(
                  offered: offered,
                  choice: choice,
                  otherController: controller,
                  error: error,
                  onChosen: chosen.add,
                  onOtherChanged: typed.add,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Finder chip(String name) => find.widgetWithText(HikaToggleChip, name);

  List<String> names(WidgetTester tester) => [
    for (final chip in tester.widgetList<HikaToggleChip>(
      find.byType(HikaToggleChip),
    ))
      chip.label,
  ];

  List<String> selectedNames(WidgetTester tester) => [
    for (final chip in tester.widgetList<HikaToggleChip>(
      find.byType(HikaToggleChip),
    ))
      if (chip.selected) chip.label,
  ];

  Color? colorOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style?.color;

  Color borderColor(WidgetTester tester) => tester
      .widget<InputDecorator>(find.byType(InputDecorator))
      .decoration
      .enabledBorder!
      .borderSide
      .color;

  /// Types [text] in place of the whole selection, as a keyboard does.
  Future<void> insert(WidgetTester tester, String text) async {
    final value = controller.value;
    final selection = value.selection;
    tester.testTextInput.updateEditingValue(
      TextEditingValue(
        text: value.text.replaceRange(selection.start, selection.end, text),
        selection: TextSelection.collapsed(
          offset: selection.start + text.length,
        ),
      ),
    );
    await tester.pump();
  }

  group('AddressNameField', () {
    group('names', () {
      testWidgets('should show the title over the three names with none chosen '
          'when the form is new', (tester) async {
        // Act
        await pump(tester);

        // Assert
        final title = tester.getRect(find.text(_title));
        final home = tester.getRect(chip(_home));
        final work = tester.getRect(chip(_work));
        expect(names(tester), [_home, _work, _other]);
        expect(selectedNames(tester), isEmpty);
        expect(colorOf(tester, _title), colors.textPrimary);
        expect(home.top, title.bottom + 8);
        expect(home.right, title.right);
        expect(work.right, home.left - 8);
      });

      for (final (choice, name) in const [
        (AddressLabelChoice.home, _home),
        (AddressLabelChoice.work, _work),
        (AddressLabelChoice.other, _other),
      ]) {
        testWidgets('should select only «$name» when it is chosen', (
          tester,
        ) async {
          // Act
          await pump(tester, choice: choice);

          // Assert
          expect(selectedNames(tester), [name]);
        });

        testWidgets('should report ${choice.name} once when «$name» is '
            'tapped', (tester) async {
          // Arrange
          await pump(tester);

          // Act
          await tester.tap(chip(name));

          // Assert
          expect(chosen, [choice]);
        });
      }

      testWidgets('should show only the offered names when another address has '
          'one', (tester) async {
        // Act
        await pump(
          tester,
          offered: const [AddressLabelChoice.work, AddressLabelChoice.other],
        );

        // Assert
        expect(names(tester), [_work, _other]);
      });
    });

    group('typed name', () {
      for (final choice in [
        null,
        AddressLabelChoice.home,
        AddressLabelChoice.work,
      ]) {
        testWidgets('should show no field when the choice is '
            '${choice?.name}', (tester) async {
          // Act
          await pump(tester, choice: choice);

          // Assert
          expect(find.byType(HikaTextField), findsNothing);
        });
      }

      testWidgets('should show the typed name in a field under the names when '
          '«آخر» is chosen', (tester) async {
        // Arrange
        controller.text = _typed;

        // Act
        await pump(tester, choice: AddressLabelChoice.other);

        // Assert
        final field = find.byType(HikaTextField);
        expect(
          find.descendant(of: field, matching: find.text(_typed)),
          findsOneWidget,
        );
        expect(tester.widget<HikaTextField>(field).label, _title);
        expect(
          tester.getRect(field).top,
          tester.getRect(chip(_other)).bottom + 8,
        );
        expect(borderColor(tester), colors.borderInput);
      });

      testWidgets('should close the field when another name is chosen', (
        tester,
      ) async {
        // Arrange
        await pump(tester, choice: AddressLabelChoice.other);

        // Act
        await pump(tester, choice: AddressLabelChoice.home);

        // Assert
        expect(find.byType(HikaTextField), findsNothing);
      });

      testWidgets('should show the same text when «آخر» is chosen again', (
        tester,
      ) async {
        // Arrange
        await pump(tester, choice: AddressLabelChoice.other);
        await tester.enterText(find.byType(TextField), _typed);
        await pump(tester, choice: AddressLabelChoice.home);

        // Act
        await pump(tester, choice: AddressLabelChoice.other);

        // Assert
        expect(find.text(_typed), findsOneWidget);
      });

      testWidgets('should have an example of a name when «آخر» is chosen', (
        tester,
      ) async {
        // Act
        await pump(tester, choice: AddressLabelChoice.other);

        // Assert
        expect(
          tester.widget<HikaTextField>(find.byType(HikaTextField)).hintText,
          _example,
        );
      });

      testWidgets('should report the text when it is typed', (tester) async {
        // Arrange
        await pump(tester, choice: AddressLabelChoice.other);

        // Act
        await tester.enterText(find.byType(TextField), _typed);

        // Assert
        expect(typed, [_typed]);
      });
    });

    group('length', () {
      for (final (name, text, kept) in const [
        ('20 letters', _full, _full),
        ('21 letters', '$_fullت', _full),
        ('20 units with emoji', 'بيت 🏠🏠🏠🏠🏠🏠🏠🏠', 'بيت 🏠🏠🏠🏠🏠🏠🏠🏠'),
        ('emoji past 20 units', 'بيتي 🏠🏠🏠🏠🏠🏠🏠🏠', 'بيتي 🏠🏠🏠🏠🏠🏠🏠'),
        ('a joined emoji past 20 units', 'بيت العائلة$_family', 'بيت العائلة'),
      ]) {
        testWidgets('should keep «$kept» when $name are pasted', (
          tester,
        ) async {
          // Arrange
          await pump(tester, choice: AddressLabelChoice.other);
          await tester.showKeyboard(find.byType(TextField));

          // Act
          await insert(tester, text);

          // Assert
          expect(controller.text, kept);
          expect(controller.selection.baseOffset, kept.length);
          expect(typed, [kept]);
        });
      }

      testWidgets('should keep the last letters when one is typed inside a '
          'full name', (tester) async {
        // Arrange
        controller.text = _full;
        await pump(tester, choice: AddressLabelChoice.other);
        await tester.showKeyboard(find.byType(TextField));
        controller.selection = const TextSelection.collapsed(offset: 3);
        await tester.pump();

        // Act
        await insert(tester, 'ي');

        // Assert
        expect(controller.text, _full);
        expect(controller.selection.baseOffset, 3);
      });

      testWidgets('should take the pasted text up to the limit when the whole '
          'full name is selected', (tester) async {
        // Arrange
        controller.text = _full;
        await pump(tester, choice: AddressLabelChoice.other);
        await tester.showKeyboard(find.byType(TextField));
        controller.selection = const TextSelection(
          baseOffset: 0,
          extentOffset: _full.length,
        );
        await tester.pump();

        // Act
        await insert(tester, 'س' * 25);

        // Assert
        expect(controller.text, 'س' * 20);
      });

      testWidgets('should stop a word still being composed at the limit when '
          'the phone is an iPhone', (tester) async {
        // Arrange
        await pump(tester, choice: AddressLabelChoice.other);
        await tester.showKeyboard(find.byType(TextField));

        // Act
        tester.testTextInput.updateEditingValue(
          TextEditingValue(
            text: 'س' * 25,
            selection: const TextSelection.collapsed(offset: 25),
            composing: const TextRange(start: 0, end: 25),
          ),
        );
        await tester.pump();

        // Assert
        expect(controller.text, 'س' * 20);
      }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
    });

    group('error', () {
      for (final (name, choice, error, text) in const [
        ('no name is chosen', null, NameError.notChosen, _missing),
        ('home is taken', AddressLabelChoice.home, NameError.taken, _taken),
        ('work is taken', AddressLabelChoice.work, NameError.taken, _taken),
      ]) {
        testWidgets('should show «$text» in red under the names when $name', (
          tester,
        ) async {
          // Act
          await pump(tester, choice: choice, error: error);

          // Assert
          expect(colorOf(tester, text), colors.errorFg);
          expect(
            tester.getRect(find.text(text)).top,
            tester.getRect(chip(_other)).bottom + 6,
          );
        });
      }

      for (final (name, text, error) in const [
        ('nothing is typed', _empty, NameError.empty),
        ('the typed name is taken', _taken, NameError.taken),
      ]) {
        testWidgets('should show «$text» once under a red field when $name', (
          tester,
        ) async {
          // Act
          await pump(tester, choice: AddressLabelChoice.other, error: error);

          // Assert
          expect(borderColor(tester), colors.errorFg);
          expect(colorOf(tester, text), colors.errorFg);
          expect(
            tester.getRect(find.text(text)).top,
            tester.getRect(find.byType(InputDecorator)).bottom + 6,
          );
        });
      }

      for (final (name, choice, error, text) in const [
        ('under the names', null, NameError.notChosen, _missing),
        ('under the field', AddressLabelChoice.other, NameError.empty, _empty),
      ]) {
        testWidgets('should be announced when it shows $name', (tester) async {
          // Arrange
          final semantics = tester.ensureSemantics();
          await pump(tester, choice: choice);

          // Act
          await pump(tester, choice: choice, error: error);

          // Assert
          expect(
            tester.getSemantics(find.text(text)),
            isSemantics(label: text, isLiveRegion: true),
          );
          semantics.dispose();
        });
      }
    });

    group('screen readers', () {
      testWidgets('should read the title as the name of the radio group', (
        tester,
      ) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester);

        // Assert
        final group = find.semantics.byPredicate(
          (node) => node.role == SemanticsRole.radioGroup,
        );
        expect(group.evaluate().single.label, _title);
        semantics.dispose();
      });

      testWidgets('should read the title once when no field is open', (
        tester,
      ) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester);

        // Assert
        expect(find.semantics.byLabel(_title), findsOne);
        semantics.dispose();
      });

      for (final (name, isChecked) in const [(_home, true), (_work, false)]) {
        testWidgets('should read «$name» as a radio that is '
            '${isChecked ? '' : 'not '}checked when home is chosen', (
          tester,
        ) async {
          // Arrange
          final semantics = tester.ensureSemantics();

          // Act
          await pump(tester, choice: AddressLabelChoice.home);

          // Assert
          expect(
            tester.getSemantics(chip(name)),
            isSemantics(
              label: name,
              hasCheckedState: true,
              isChecked: isChecked,
              isInMutuallyExclusiveGroup: true,
              hasTapAction: true,
            ),
          );
          semantics.dispose();
        });
      }

      testWidgets('should read the field with its name and text when «آخر» is '
          'chosen', (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();
        controller.text = _typed;

        // Act
        await pump(tester, choice: AddressLabelChoice.other);

        // Assert
        expect(
          tester.getSemantics(find.byType(EditableText)),
          isSemantics(label: _title, value: _typed, isTextField: true),
        );
        semantics.dispose();
      });
    });

    for (final (name, choice, error) in const [
      ('no name is chosen', null, NameError.notChosen),
      ('home is taken', AddressLabelChoice.home, NameError.taken),
      ('a typed name is taken', AddressLabelChoice.other, NameError.taken),
    ]) {
      testWidgets('should not overflow at font 1.3 when $name', (tester) async {
        // Arrange
        controller.text = _full;

        // Act
        await pump(tester, choice: choice, error: error, textScale: 1.3);

        // Assert
        expect(tester.takeException(), isNull);
      });
    }
  });
}
