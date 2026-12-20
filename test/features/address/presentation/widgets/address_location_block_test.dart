import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_spinner.dart';
import 'package:hika_app/core/widgets/inline_alert.dart';
import 'package:hika_app/features/address/presentation/bloc/address_form_bloc.dart';
import 'package:hika_app/features/address/presentation/widgets/address_location_block.dart';

const _locate = 'أنا في هذا العنوان الآن';
const _locating = 'جار تحديد الموقع';
const _reason = 'يساعد المندوب على الوصول إليك';
const _privacy = 'يحفظ الموقع مع العنوان فقط';
const _located = 'تم تحديد الموقع';
const _update = 'تحديث';
const _remove = 'إزالة';

/// Each note with its drawn texts, tone and icon. A null icon is the one of
/// the tone.
const _notes = [
  (
    note: LocationNote.denied,
    title: 'إذن الموقع غير مفعل',
    message: 'الوصف وحده كاف',
    action: 'تفعيل الموقع من الإعدادات',
    tone: InlineAlertTone.neutral,
    icon: HikaIcons.pinOff,
  ),
  (
    note: LocationNote.approximate,
    title: 'الموقع تقريبي ولا يكفي ليصل المندوب',
    message: null,
    action: 'تفعيل الموقع الدقيق',
    tone: InlineAlertTone.warning,
    icon: null,
  ),
  (
    note: LocationNote.serviceOff,
    title: 'خدمة الموقع مغلقة على الهاتف',
    message: null,
    action: 'تشغيل الموقع',
    tone: InlineAlertTone.neutral,
    icon: HikaIcons.pinOff,
  ),
  (
    note: LocationNote.failed,
    title: 'تعذر تحديد الموقع',
    message: 'الوصف كاف وسيتصل المندوب عند الحاجة',
    action: 'إعادة المحاولة',
    tone: InlineAlertTone.neutral,
    icon: null,
  ),
];

void main() {
  const colors = HikaColors.light;

  /// Pumps the block 328 wide in a scroll, as in the page on a 360 screen. The
  /// returned list gets the name of each callback called.
  Future<List<String>> pump(
    WidgetTester tester, {
    bool hasLocation = false,
    bool isLocating = false,
    LocationNote? note,
    double textScale = 1,
  }) async {
    final calls = <String>[];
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
                width: 328,
                child: SingleChildScrollView(
                  child: AddressLocationBlock(
                    hasLocation: hasLocation,
                    isLocating: isLocating,
                    note: note,
                    onLocate: () => calls.add('locate'),
                    onRemove: () => calls.add('remove'),
                    onSettings: () => calls.add('settings'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return calls;
  }

  Color? colorOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style?.color;

  Finder icon(HikaIcons icon) =>
      find.byWidgetPredicate((w) => w is HikaIcon && w.icon == icon);

  group('AddressLocationBlock', () {
    testWidgets('should show the button with its two lines under it when '
        'there is no location', (tester) async {
      // Act
      await pump(tester);

      // Assert
      final button = tester.getRect(find.byType(HikaButton));
      final reason = tester.getRect(find.text(_reason));
      final privacy = tester.getRect(find.text(_privacy));
      expect(
        find.descendant(
          of: find.byType(HikaButton),
          matching: find.text(_locate),
        ),
        findsOneWidget,
      );
      expect(icon(HikaIcons.myLocation), findsOneWidget);
      expect(button.size, const Size(328, 52));
      expect(reason.top, button.bottom + 8);
      expect(privacy.top, reason.bottom + 8);
    });

    testWidgets('should show the shield before the privacy line when there is '
        'no location', (tester) async {
      // Act
      await pump(tester);

      // Assert
      final shield = tester.getRect(icon(HikaIcons.shieldCheck));
      expect(shield.size, const Size.square(16));
      expect(shield.left - tester.getRect(find.text(_privacy)).right, 6);
    });

    testWidgets('should show no card and no note when there is no location', (
      tester,
    ) async {
      // Act
      await pump(tester);

      // Assert
      expect(find.text(_located), findsNothing);
      expect(find.byType(InlineAlert), findsNothing);
    });

    testWidgets('should locate once when the button is tapped', (tester) async {
      // Arrange
      final calls = await pump(tester);

      // Act
      await tester.tap(find.text(_locate));

      // Assert
      expect(calls, ['locate']);
    });

    testWidgets('should show the busy button and keep the two lines when '
        'locating', (tester) async {
      // Act
      await pump(tester, isLocating: true);

      // Assert
      expect(find.text(_locating), findsOneWidget);
      expect(find.byType(HikaSpinner), findsOneWidget);
      expect(find.text(_reason), findsOneWidget);
      expect(find.text(_privacy), findsOneWidget);
    });

    testWidgets('should not take the disabled colors when locating', (
      tester,
    ) async {
      // Act
      await pump(tester, isLocating: true);

      // Assert
      expect(colorOf(tester, _locating), colors.textSecondary);
      expect(
        tester.widget<HikaSpinner>(find.byType(HikaSpinner)).color,
        colors.primary,
      );
    });

    testWidgets('should do nothing when the busy button is tapped', (
      tester,
    ) async {
      // Arrange
      final calls = await pump(tester, isLocating: true);

      // Act
      await tester.tap(find.byType(HikaButton));

      // Assert
      expect(calls, isEmpty);
    });

    testWidgets('should show the busy button in place of the card when '
        'locating again', (tester) async {
      // Act
      await pump(tester, hasLocation: true, isLocating: true);

      // Assert
      expect(find.text(_locating), findsOneWidget);
      expect(find.text(_located), findsNothing);
    });

    testWidgets('should show the card in place of the button and its lines '
        'when there is a location', (tester) async {
      // Act
      await pump(tester, hasLocation: true);

      // Assert
      expect(find.text(_located), findsOneWidget);
      expect(colorOf(tester, _update), colors.primaryDeep);
      expect(colorOf(tester, _remove), colors.textPrimary);
      expect(
        tester.widget<HikaIcon>(icon(HikaIcons.check)).color,
        colors.successFg,
      );
      expect(find.byType(HikaButton), findsNothing);
      expect(find.text(_reason), findsNothing);
      expect(find.text(_privacy), findsNothing);
      expect(find.byType(InlineAlert), findsNothing);
    });

    for (final (text, call) in const [
      (_update, 'locate'),
      (_remove, 'remove'),
    ]) {
      testWidgets('should $call once when «$text» is tapped', (tester) async {
        // Arrange
        final calls = await pump(tester, hasLocation: true);

        // Act
        await tester.tap(find.text(text));

        // Assert
        expect(calls, [call]);
      });

      testWidgets('should read «$text» as a button with «الموقع» when there is '
          'a location', (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, hasLocation: true);

        // Assert
        expect(
          tester.getSemantics(find.text(text)),
          isSemantics(
            label: '$text الموقع',
            isButton: true,
            hasTapAction: true,
          ),
        );
        semantics.dispose();
      });

      testWidgets('should give «$text» a 48 touch target when there is a '
          'location', (tester) async {
        // Arrange
        final calls = await pump(tester, hasLocation: true);

        // Act: the edges of the 48 around the text.
        final center = tester.getCenter(find.text(text));
        await tester.tapAt(center + const Offset(0, 23));
        await tester.tapAt(center - const Offset(0, 23));
        await tester.tapAt(center + const Offset(23, 0));
        await tester.tapAt(center - const Offset(23, 0));

        // Assert
        expect(calls, List.filled(4, call));
      });
    }

    for (final (:note, :title, :message, :action, :tone, :icon) in _notes) {
      group('with the ${note.name} note', () {
        testWidgets('should show its texts, tone and icon', (tester) async {
          // Act
          await pump(tester, note: note);

          // Assert
          final alert = tester.widget<InlineAlert>(find.byType(InlineAlert));
          expect(find.text(title), findsOneWidget);
          expect(alert.message, message);
          expect(find.text(action), findsOneWidget);
          expect(alert.tone, tone);
          expect(alert.icon, icon);
        });

        testWidgets('should take the place of the button and its lines when '
            'there is no location', (tester) async {
          // Act
          await pump(tester, note: note);

          // Assert
          expect(find.byType(HikaButton), findsNothing);
          expect(find.text(_reason), findsNothing);
          expect(find.text(_privacy), findsNothing);
          expect(find.text(_located), findsNothing);
        });

        testWidgets('should be under the card when there is a location', (
          tester,
        ) async {
          // Act
          await pump(tester, hasLocation: true, note: note);

          // Assert
          final card = tester.getRect(
            find
                .ancestor(
                  of: find.text(_located),
                  matching: find.byType(Container),
                )
                .first,
          );
          expect(tester.getRect(find.byType(InlineAlert)).top, card.bottom + 8);
          expect(find.byType(HikaButton), findsNothing);
        });

        final call = note == LocationNote.failed ? 'locate' : 'settings';
        testWidgets('should call $call once when its action is tapped', (
          tester,
        ) async {
          // Arrange
          final calls = await pump(tester, note: note);

          // Act
          await tester.tap(find.text(action));

          // Assert
          expect(calls, [call]);
        });

        testWidgets('should be announced when it shows', (tester) async {
          // Arrange
          final semantics = tester.ensureSemantics();

          // Act
          await pump(tester, note: note);

          // Assert
          expect(
            tester.getSemantics(find.byType(InlineAlert)),
            isSemantics(
              label: [title, ?message].join('\n'),
              isLiveRegion: true,
            ),
          );
          semantics.dispose();
        });

        testWidgets('should not overflow at font 1.3 when it is under the '
            'card', (tester) async {
          // Act
          await pump(tester, hasLocation: true, note: note, textScale: 1.3);

          // Assert
          expect(tester.takeException(), isNull);
        });
      });
    }

    for (final isLocating in [false, true]) {
      testWidgets('should not overflow at font 1.3 when the button shows and '
          'locating is $isLocating', (tester) async {
        // Act
        await pump(tester, isLocating: isLocating, textScale: 1.3);

        // Assert
        expect(tester.takeException(), isNull);
      });
    }
  });
}
