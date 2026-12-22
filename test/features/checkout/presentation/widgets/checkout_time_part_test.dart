import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_colors.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_icon.dart';
import 'package:hika_app/core/widgets/hika_link_button.dart';
import 'package:hika_app/core/widgets/hika_radio_mark.dart';
import 'package:hika_app/core/widgets/inline_alert.dart';
import 'package:hika_app/core/widgets/inline_error_block.dart';
import 'package:hika_app/core/widgets/section_title.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_options.dart';
import 'package:hika_app/features/checkout/presentation/bloc/checkout_bloc.dart';
import 'package:hika_app/features/checkout/presentation/widgets/checkout_time_part.dart';
import 'package:hika_app/features/checkout/presentation/widgets/checkout_time_skeleton.dart';

const _nbsp = '\u00A0';
const _dash = ' \u2013 ';

const _titleDelivery = 'وقت التوصيل';
const _titlePickup = 'وقت الاستلام';
const _asap = 'في أقرب وقت';
const _slot = 'وقت محدد';
const _change = 'تغيير';
const _changeDelivery = 'تغيير وقت التوصيل';
const _changePickup = 'تغيير وقت الاستلام';
const _closedNoTime = 'مغلق الآن';
const _closedUntil = 'مغلق الآن ونفتح الساعة 11:00$_nbspص';
const _byPhone = 'يحدد المطعم وقت الوصول عند التواصل';
const _byPhoneClosed = 'يمكن إرسال الطلب إلى هذه المنطقة بعد الفتح';
const _pickup = 'استلام من الفرع';
const _asapEnded = 'انتهى استقبال الطلبات الفورية اليوم';
const _pickSlot = 'اختيار وقت محدد';
const _slotGone = 'لم يعد الوقت المختار متاحا';
const _pickOther = 'اختيار وقت آخر';
const _loading = 'جار تحميل الأوقات';
const _failed = 'تعذر تحميل الأوقات المتاحة';
const _offline = 'لا يوجد اتصال بالإنترنت';
const _retry = 'إعادة المحاولة';
const _tonight = 'الليلة';
const _today = 'اليوم';
const _tomorrow = 'غدا';
const _minutes45 = 'حوالي 45 دقيقة';
const _minutes20 = 'حوالي 20 دقيقة';
const _range = '10:00${_dash}10:30$_nbspم';

const _elevenAm = 11 * 60;
const _tenPm = 22 * 60;

/// 10:00 – 10:30 م of 22 October.
final _slotAt10 = TimeSlot(
  start: DateTime.utc(2026, 10, 22, 19),
  from: _tenPm,
  to: _tenPm + 30,
  transfer: true,
);

/// Another slot, never in any day.
final _strangeSlot = TimeSlot(
  start: DateTime.utc(2026, 10, 25, 19),
  from: _tenPm,
  to: _tenPm + 30,
  transfer: true,
);

SlotDay _day(SlotDayKind kind, {List<TimeSlot>? slots}) => SlotDay(
  day: kind,
  date: DateTime(2026, 10, 22),
  slots: slots ?? [_slotAt10],
);

CheckoutOptions _options({
  PlaceState place = PlaceState.ok,
  AsapState asap = const AsapOk(minutes: 45, transfer: true),
  List<SlotDay>? days,
}) => CheckoutOptions(
  place: place,
  asap: asap,
  days: days ?? [_day(SlotDayKind.today)],
  transfers: const [],
);

/// How many times each callback was called.
final class _Taps {
  int asap = 0;
  int slot = 0;
  int retry = 0;
  int pickup = 0;
}

void main() {
  /// Pumps the part on a [width] wide screen, in a scroll as in the page.
  Future<_Taps> pump(
    WidgetTester tester, {
    CheckoutMethod method = CheckoutMethod.delivery,
    CheckoutOptions? options,
    CheckoutLoad times = CheckoutLoad.ready,
    TimeChoice choice = const AsapChoice(),
    double width = 360,
    double textScale = 1,
  }) async {
    final taps = _Taps();
    await tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: Material(
            child: SingleChildScrollView(
              child: Center(
                child: SizedBox(
                  width: width,
                  child: CheckoutTimePart(
                    method: method,
                    options: options,
                    times: times,
                    choice: choice,
                    onAsap: () => taps.asap++,
                    onSlot: () => taps.slot++,
                    onRetry: () => taps.retry++,
                    onPickup: () => taps.pickup++,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return taps;
  }

  /// Every text of the part, from the title down.
  List<String?> textsOf(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(find.byType(Text))) text.data,
  ];

  /// The radio marks, asap first.
  List<HikaRadioMark> marksOf(WidgetTester tester) =>
      tester.widgetList<HikaRadioMark>(find.byType(HikaRadioMark)).toList();

  /// Whether the row that holds [title] is drawn on yellow (a lost choice).
  bool isTinted(WidgetTester tester, String title) => find
      .ancestor(
        of: find.text(title),
        matching: find.byWidgetPredicate(
          (w) =>
              w is DecoratedBox &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).color ==
                  HikaColors.light.warningBg,
        ),
      )
      .evaluate()
      .isNotEmpty;

  /// The semantics of the row that holds [title].
  SemanticsNode rowOf(WidgetTester tester, String title) =>
      tester.getSemantics(find.text(title));

  group('CheckoutTimePart', () {
    group('as soon as possible', () {
      testWidgets('should show the title, both rows and 45 minutes '
          'when asap is chosen with 45 minutes', (tester) async {
        // Act
        await pump(tester, options: _options());

        // Assert
        expect(
          find.widgetWithText(SectionTitle, _titleDelivery),
          findsOneWidget,
        );
        expect(textsOf(tester), [_titleDelivery, _asap, _minutes45, _slot]);
        expect(marksOf(tester).map((m) => m.selected), [true, false]);
        expect(find.byType(InlineAlert), findsNothing);
      });

      testWidgets('should show 20 minutes when the place gives 20', (
        tester,
      ) async {
        // Act
        await pump(
          tester,
          options: _options(asap: const AsapOk(minutes: 20, transfer: true)),
        );

        // Assert
        expect(find.text(_minutes20), findsOneWidget);
      });

      testWidgets('should show no minutes line when the place gives none', (
        tester,
      ) async {
        // Act
        await pump(
          tester,
          options: _options(asap: const AsapOk(minutes: null, transfer: true)),
          choice: const NoTime(lost: null),
        );

        // Assert
        expect(textsOf(tester), [_titleDelivery, _asap, _slot]);
        expect(marksOf(tester).map((m) => m.selected), [false, false]);
      });

      testWidgets('should show the chevron when no slot is chosen', (
        tester,
      ) async {
        // Act
        await pump(tester, options: _options());

        // Assert
        expect(
          find.byWidgetPredicate(
            (w) => w is HikaIcon && w.icon == HikaIcons.seeAll,
          ),
          findsOneWidget,
        );
        expect(find.text(_change), findsNothing);
      });
    });

    group('closed', () {
      testWidgets('should turn asap off with the opening time '
          'when the restaurant opens at 11', (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        final taps = await pump(
          tester,
          options: _options(asap: const AsapClosed(opensAt: _elevenAm)),
          choice: const NoTime(lost: null),
        );
        await tester.tap(find.text(_asap));

        // Assert
        expect(find.text(_closedUntil), findsOneWidget);
        expect(marksOf(tester).first.enabled, isFalse);
        expect(
          rowOf(tester, _asap),
          isSemantics(isEnabled: false, hasCheckedState: true, isChecked: false),
        );
        expect(taps.asap, 0);
        expect(find.byType(InlineAlert), findsNothing);
        semantics.dispose();
      });

      testWidgets('should turn asap off with «مغلق الآن» '
          'when closed by hand', (tester) async {
        // Act
        await pump(
          tester,
          options: _options(asap: const AsapClosed(opensAt: null)),
          choice: const NoTime(lost: null),
        );

        // Assert
        expect(find.text(_closedNoTime), findsOneWidget);
        expect(marksOf(tester).first.enabled, isFalse);
      });

      testWidgets('should keep the chosen slot when the restaurant is closed', (
        tester,
      ) async {
        // Act
        await pump(
          tester,
          options: _options(asap: const AsapClosed(opensAt: _elevenAm)),
          choice: SlotChoice(_slotAt10),
        );

        // Assert
        expect(textsOf(tester), [
          _titleDelivery,
          _asap,
          _closedUntil,
          _slot,
          _today,
          _range,
          _change,
        ]);
        expect(marksOf(tester).map((m) => m.selected), [false, true]);
      });
    });

    group('ended', () {
      testWidgets('should turn asap off with no line and show its alert '
          'when asap ended', (tester) async {
        // Act
        final taps = await pump(
          tester,
          options: _options(asap: const AsapEnded()),
          choice: const NoTime(lost: TimeLostReason.asapEnded),
        );
        await tester.tap(find.text(_pickSlot));

        // Assert
        expect(textsOf(tester), [
          _titleDelivery,
          _asapEnded,
          _pickSlot,
          _asap,
          _slot,
        ]);
        expect(marksOf(tester).first.enabled, isFalse);
        expect(marksOf(tester).map((m) => m.selected), [false, false]);
        expect(taps.slot, 1);
      });

      testWidgets('should show the ended alert when the choice was lost '
          'by the closing', (tester) async {
        // Act
        await pump(
          tester,
          options: _options(asap: const AsapClosed(opensAt: _elevenAm)),
          choice: const NoTime(lost: TimeLostReason.closed),
        );

        // Assert
        expect(find.text(_asapEnded), findsOneWidget);
        expect(find.text(_pickSlot), findsOneWidget);
        expect(find.text(_closedUntil), findsOneWidget);
      });
    });

    group('slot chosen', () {
      for (final (kind, name) in [
        (SlotDayKind.tonight, _tonight),
        (SlotDayKind.today, _today),
        (SlotDayKind.tomorrow, _tomorrow),
      ]) {
        testWidgets('should show the day and the time as two texts with '
            '«تغيير» when the slot is $name', (tester) async {
          // Act
          await pump(
            tester,
            options: _options(days: [_day(kind)]),
            choice: SlotChoice(_slotAt10),
          );

          // Assert
          expect(textsOf(tester), [
            _titleDelivery,
            _asap,
            _minutes45,
            _slot,
            name,
            _range,
            _change,
          ]);
          expect(marksOf(tester).map((m) => m.selected), [false, true]);
        });
      }

      testWidgets('should show the time alone when no day has the slot', (
        tester,
      ) async {
        // Act
        await pump(tester, options: _options(), choice: SlotChoice(_strangeSlot));

        // Assert
        expect(textsOf(tester), [
          _titleDelivery,
          _asap,
          _minutes45,
          _slot,
          _range,
          _change,
        ]);
      });

      testWidgets('should read «تغيير» as the delivery change label', (
        tester,
      ) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, options: _options(), choice: SlotChoice(_slotAt10));

        // Assert
        expect(
          tester.getSemantics(find.text(_change)),
          isSemantics(
            label: _changeDelivery,
            isButton: true,
            hasTapAction: true,
          ),
        );
        semantics.dispose();
      });
    });

    group('slot gone', () {
      testWidgets('should show its alert with nothing chosen '
          'when the slot went', (tester) async {
        // Act
        final taps = await pump(
          tester,
          options: _options(),
          choice: const NoTime(lost: TimeLostReason.slotGone),
        );
        await tester.tap(find.text(_pickOther));

        // Assert
        expect(textsOf(tester), [
          _titleDelivery,
          _slotGone,
          _pickOther,
          _asap,
          _minutes45,
          _slot,
        ]);
        expect(marksOf(tester).map((m) => m.selected), [false, false]);
        expect(marksOf(tester).map((m) => m.enabled), [true, true]);
        expect(taps.slot, 1);
      });
    });

    group('lost choice after the answer', () {
      testWidgets('should draw the asap row on yellow under the ended alert '
          'when asap ended', (tester) async {
        // Act
        await pump(
          tester,
          options: _options(asap: const AsapEnded()),
          choice: const NoTime(lost: TimeLostReason.asapEnded),
        );

        // Assert
        expect(find.text(_asapEnded), findsOneWidget);
        expect(isTinted(tester, _asap), isTrue);
        expect(isTinted(tester, _slot), isFalse);
      });

      testWidgets('should draw the slot row on yellow under the gone alert '
          'when the slot went', (tester) async {
        // Act
        await pump(
          tester,
          options: _options(),
          choice: const NoTime(lost: TimeLostReason.slotGone),
        );

        // Assert
        expect(find.text(_slotGone), findsOneWidget);
        expect(isTinted(tester, _slot), isTrue);
        expect(isTinted(tester, _asap), isFalse);
      });

      testWidgets('should drop the alert and the yellow row '
          'when a slot is chosen after asap ended', (tester) async {
        // Arrange
        final options = _options(asap: const AsapEnded());
        await pump(
          tester,
          options: options,
          choice: const NoTime(lost: TimeLostReason.asapEnded),
        );

        // Act
        await pump(tester, options: options, choice: SlotChoice(_slotAt10));

        // Assert
        expect(find.byType(InlineAlert), findsNothing);
        expect(isTinted(tester, _asap), isFalse);
        expect(isTinted(tester, _slot), isFalse);
      });

      testWidgets('should drop the alert and the yellow row '
          'when asap is chosen after the slot went', (tester) async {
        // Arrange
        await pump(
          tester,
          options: _options(),
          choice: const NoTime(lost: TimeLostReason.slotGone),
        );

        // Act: asap is the default choice
        await pump(tester, options: _options());

        // Assert
        expect(find.byType(InlineAlert), findsNothing);
        expect(isTinted(tester, _asap), isFalse);
        expect(isTinted(tester, _slot), isFalse);
      });
    });

    group('by phone', () {
      testWidgets('should show one line and no choices '
          'when the area is by phone and open', (tester) async {
        // Act
        await pump(
          tester,
          options: _options(
            place: PlaceState.byPhone,
            asap: const AsapOk(minutes: null, transfer: false),
            days: [],
          ),
          choice: const NoTime(lost: null),
        );

        // Assert
        expect(textsOf(tester), [_titleDelivery, _byPhone]);
        expect(find.byType(HikaRadioMark), findsNothing);
        expect(
          find.byWidgetPredicate(
            (w) => w is HikaIcon && w.icon == HikaIcons.clock,
          ),
          findsOneWidget,
        );
      });

      testWidgets('should show the closed block with «استلام من الفرع» '
          'when the area is by phone and the restaurant is closed', (
        tester,
      ) async {
        // Act
        final taps = await pump(
          tester,
          options: _options(
            place: PlaceState.byPhone,
            asap: const AsapClosed(opensAt: _elevenAm),
            days: [],
          ),
          choice: const NoTime(lost: null),
        );
        await tester.tap(find.text(_pickup));

        // Assert
        expect(textsOf(tester), [
          _titleDelivery,
          _closedUntil,
          _byPhoneClosed,
          _pickup,
        ]);
        expect(find.byType(HikaRadioMark), findsNothing);
        expect(find.byType(InlineAlert), findsNothing);
        expect(taps.pickup, 1);
        expect(taps.slot, 0);
      });

      testWidgets('should say «مغلق الآن» in the closed block '
          'when closed by hand', (tester) async {
        // Act
        await pump(
          tester,
          options: _options(
            place: PlaceState.byPhone,
            asap: const AsapClosed(opensAt: null),
            days: [],
          ),
          choice: const NoTime(lost: null),
        );

        // Assert
        expect(textsOf(tester), [
          _titleDelivery,
          _closedNoTime,
          _byPhoneClosed,
          _pickup,
        ]);
      });
    });

    group('times not here', () {
      testWidgets('should show the gray bars when the times load', (
        tester,
      ) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, times: CheckoutLoad.loading);

        // Assert
        expect(find.byType(CheckoutTimeSkeleton), findsOneWidget);
        expect(find.byType(HikaRadioMark), findsNothing);
        expect(textsOf(tester), [_titleDelivery]);
        expect(
          tester.getSemantics(find.byType(CheckoutTimeSkeleton)),
          isSemantics(label: _loading),
        );
        semantics.dispose();
      });

      testWidgets('should show the failed box with retry '
          'when the times could not be loaded', (tester) async {
        // Act
        final taps = await pump(tester, times: CheckoutLoad.failed);
        await tester.tap(find.text(_retry));

        // Assert
        expect(find.byType(InlineErrorBlock), findsOneWidget);
        expect(textsOf(tester), [_titleDelivery, _failed, _retry]);
        expect(taps.retry, 1);
      });

      testWidgets('should show the offline box with retry '
          'when there is no connection', (tester) async {
        // Act
        final taps = await pump(tester, times: CheckoutLoad.offline);
        await tester.tap(find.text(_retry));

        // Assert
        expect(find.byType(InlineErrorBlock), findsOneWidget);
        expect(textsOf(tester), [_titleDelivery, _offline, _retry]);
        expect(taps.retry, 1);
      });

      testWidgets('should keep the known rows when a quiet ask failed', (
        tester,
      ) async {
        // Act
        await pump(tester, options: _options(), times: CheckoutLoad.failed);

        // Assert
        expect(find.byType(InlineErrorBlock), findsNothing);
        expect(find.byType(CheckoutTimeSkeleton), findsNothing);
        expect(textsOf(tester), [_titleDelivery, _asap, _minutes45, _slot]);
      });
    });

    group('pickup', () {
      testWidgets('should use the pickup title and change label '
          'when the method is pickup', (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(
          tester,
          method: CheckoutMethod.pickup,
          options: _options(asap: const AsapOk(minutes: 20, transfer: true)),
          choice: SlotChoice(_slotAt10),
        );

        // Assert
        expect(find.widgetWithText(SectionTitle, _titlePickup), findsOneWidget);
        expect(find.text(_titleDelivery), findsNothing);
        expect(
          tester.getSemantics(find.text(_change)),
          isSemantics(label: _changePickup, isButton: true),
        );
        semantics.dispose();
      });
    });

    group('taps', () {
      testWidgets('should call onAsap once when the asap row is tapped', (
        tester,
      ) async {
        // Act
        final taps = await pump(
          tester,
          options: _options(),
          choice: const NoTime(lost: null),
        );
        await tester.tap(find.text(_minutes45));

        // Assert
        expect(taps.asap, 1);
        expect(taps.slot, 0);
      });

      testWidgets('should call onSlot once when the slot row is tapped', (
        tester,
      ) async {
        // Act
        final taps = await pump(tester, options: _options());
        await tester.tap(find.text(_slot));

        // Assert
        expect(taps.slot, 1);
        expect(taps.asap, 0);
      });

      testWidgets('should call onSlot once when «تغيير» is tapped', (
        tester,
      ) async {
        // Act
        final taps = await pump(
          tester,
          options: _options(),
          choice: SlotChoice(_slotAt10),
        );
        await tester.tap(find.text(_change));

        // Assert
        expect(taps.slot, 1);
      });

      testWidgets('should call onSlot once when the chosen slot row is '
          'tapped on its time', (tester) async {
        // Act
        final taps = await pump(
          tester,
          options: _options(),
          choice: SlotChoice(_slotAt10),
        );
        await tester.tap(find.text(_range));

        // Assert
        expect(taps.slot, 1);
      });

      testWidgets('should do nothing when the ended asap row is tapped', (
        tester,
      ) async {
        // Act
        final taps = await pump(
          tester,
          options: _options(asap: const AsapEnded()),
          choice: const NoTime(lost: TimeLostReason.asapEnded),
        );
        await tester.tap(find.text(_asap));

        // Assert
        expect(taps.asap, 0);
        expect(taps.slot, 0);
      });
    });

    group('screen readers', () {
      testWidgets('should read the two rows as one radio group '
          'when asap is chosen', (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, options: _options());

        // Assert
        final asap = rowOf(tester, _asap);
        final slot = rowOf(tester, _slot);
        expect(
          asap,
          isSemantics(
            hasCheckedState: true,
            isChecked: true,
            isInMutuallyExclusiveGroup: true,
            isEnabled: true,
            hasTapAction: true,
          ),
        );
        expect(
          slot,
          isSemantics(
            hasCheckedState: true,
            isChecked: false,
            isInMutuallyExclusiveGroup: true,
            isEnabled: true,
            hasTapAction: true,
          ),
        );
        expect(asap.parent, same(slot.parent));
        semantics.dispose();
      });

      testWidgets('should keep «تغيير» out of the slot radio '
          'when a slot is chosen', (tester) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(tester, options: _options(), choice: SlotChoice(_slotAt10));

        // Assert
        expect(
          rowOf(tester, _slot),
          isSemantics(
            label: '$_slot\n$_today\n$_range',
            hasCheckedState: true,
            isChecked: true,
          ),
        );
        semantics.dispose();
      });

      testWidgets('should give the by phone pickup link a tap action', (
        tester,
      ) async {
        // Arrange
        final semantics = tester.ensureSemantics();

        // Act
        await pump(
          tester,
          options: _options(
            place: PlaceState.byPhone,
            asap: const AsapClosed(opensAt: _elevenAm),
            days: [],
          ),
          choice: const NoTime(lost: null),
        );

        // Assert
        expect(find.byType(HikaLinkButton), findsOneWidget);
        expect(
          tester.getSemantics(find.text(_pickup)),
          isSemantics(label: _pickup, isButton: true, hasTapAction: true),
        );
        semantics.dispose();
      });
    });

    group('large font', () {
      for (final (kind, options, choice) in [
        ('asap chosen', _options(), const AsapChoice()),
        (
          'a chosen slot',
          _options(days: [_day(SlotDayKind.tomorrow)]),
          SlotChoice(_slotAt10),
        ),
        (
          'closed with a chosen slot',
          _options(asap: const AsapClosed(opensAt: _elevenAm)),
          SlotChoice(_slotAt10),
        ),
        (
          'asap ended',
          _options(asap: const AsapEnded()),
          const NoTime(lost: TimeLostReason.asapEnded),
        ),
        (
          'the slot gone',
          _options(),
          const NoTime(lost: TimeLostReason.slotGone),
        ),
        (
          'by phone open',
          _options(
            place: PlaceState.byPhone,
            asap: const AsapOk(minutes: null, transfer: false),
            days: [],
          ),
          const NoTime(lost: null),
        ),
        (
          'by phone closed',
          _options(
            place: PlaceState.byPhone,
            asap: const AsapClosed(opensAt: _elevenAm),
            days: [],
          ),
          const NoTime(lost: null),
        ),
      ]) {
        testWidgets(
          'should not overflow at font 1.3 on 360 when it shows $kind',
          (tester) async {
            // Act
            await pump(
              tester,
              options: options,
              choice: choice,
              textScale: 1.3,
            );

            // Assert
            expect(tester.takeException(), isNull);
          },
        );
      }

      for (final (kind, times) in [
        ('loading', CheckoutLoad.loading),
        ('failed', CheckoutLoad.failed),
        ('offline', CheckoutLoad.offline),
      ]) {
        testWidgets(
          'should not overflow at font 1.3 on 360 when the times are $kind',
          (tester) async {
            // Act
            await pump(tester, times: times, textScale: 1.3);

            // Assert
            expect(tester.takeException(), isNull);
          },
        );
      }
    });
  });
}
