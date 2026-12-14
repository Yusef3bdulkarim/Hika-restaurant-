import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_multiline_field.dart';
import 'package:hika_app/features/menu/domain/entities/item_selection.dart';
import 'package:hika_app/features/menu/presentation/widgets/item_notes_row.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));

  /// Pumps [ItemNotesRow] with [note] and records each change in [changes].
  Future<void> pump(
    WidgetTester tester, {
    String note = '',
    List<String>? changes,
    double textScale = 1,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: HikaTheme.light(),
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ItemNotesRow(
            note: note,
            onChanged: (value) => changes?.add(value),
          ),
        ),
      ),
    ),
  );

  Future<void> toggle(WidgetTester tester) async {
    await tester.tap(find.text(l10n.itemNotesTitle));
    await tester.pump();
  }

  bool fieldFocused(WidgetTester tester) =>
      tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus;

  group('ItemNotesRow', () {
    testWidgets('should show the title and optional with no field', (
      tester,
    ) async {
      // Act
      await pump(tester);

      // Assert
      expect(find.text(l10n.itemNotesTitle), findsOneWidget);
      expect(find.text(l10n.itemOptional), findsOneWidget);
      expect(find.byType(HikaMultilineField), findsNothing);
    });

    testWidgets('should show the note in place of optional', (tester) async {
      // Act
      await pump(tester, note: 'بدون بصل');

      // Assert
      expect(find.text('بدون بصل'), findsOneWidget);
      expect(find.text(l10n.itemOptional), findsNothing);
    });

    testWidgets('should open the field with the focus when tapped', (
      tester,
    ) async {
      // Arrange
      await pump(tester);

      // Act
      await toggle(tester);

      // Assert
      expect(find.text(l10n.itemNotesFieldLabel), findsOneWidget);
      expect(fieldFocused(tester), isTrue);
    });

    testWidgets('should close the field when tapped again', (tester) async {
      // Arrange
      await pump(tester);
      await toggle(tester);

      // Act
      await toggle(tester);

      // Assert
      expect(find.byType(HikaMultilineField), findsNothing);
    });

    testWidgets('should read expanded when open', (tester) async {
      // Arrange
      final semantics = tester.ensureSemantics();
      await pump(tester);

      // Act
      await toggle(tester);

      // Assert
      expect(
        tester.getSemantics(find.text(l10n.itemNotesTitle)),
        isSemantics(isButton: true, hasExpandedState: true, isExpanded: true),
      );
      semantics.dispose();
    });

    testWidgets('should start the field with the note', (tester) async {
      // Arrange
      await pump(tester, note: 'بدون بصل');

      // Act
      await toggle(tester);

      // Assert
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        'بدون بصل',
      );
    });

    testWidgets('should report each change of the text', (tester) async {
      // Arrange
      final changes = <String>[];
      await pump(tester, changes: changes);
      await toggle(tester);

      // Act
      await tester.enterText(find.byType(TextField), 'حار');
      await tester.pump();

      // Assert
      expect(changes, ['حار']);
    });

    testWidgets('should count the typed characters out of the max', (
      tester,
    ) async {
      // Arrange
      await pump(tester);
      await toggle(tester);

      // Act
      await tester.enterText(find.byType(TextField), 'حار');
      await tester.pump();

      // Assert
      expect(find.text('3/$maxNoteLength'), findsOneWidget);
    });

    testWidgets('should show the typed note in the row', (tester) async {
      // Arrange
      await pump(tester);
      await toggle(tester);

      // Act
      await tester.enterText(find.byType(TextField), 'حار');
      await tester.pump();

      // Assert
      expect(
        find.descendant(of: find.byType(Row), matching: find.text('حار')),
        findsOneWidget,
      );
      expect(find.text(l10n.itemOptional), findsNothing);
    });

    testWidgets('should not overflow when open at font 1.3', (tester) async {
      // Arrange
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pump(
        tester,
        note: 'بدون بصل وزود الجبنة وخلي العجينة رفيعة',
        textScale: 1.3,
      );

      // Act
      await toggle(tester);

      // Assert
      expect(tester.takeException(), isNull);
    });
  });
}
