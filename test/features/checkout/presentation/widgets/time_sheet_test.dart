import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/core/widgets/hika_choice_chip.dart';
import 'package:hika_app/core/widgets/hika_icon_button.dart';
import 'package:hika_app/core/widgets/inline_alert.dart';
import 'package:hika_app/features/address/domain/entities/delivery_place.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_options.dart';
import 'package:hika_app/features/checkout/presentation/bloc/checkout_bloc.dart';
import 'package:hika_app/features/checkout/presentation/widgets/time_sheet.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';

class MockCheckoutBloc extends MockBloc<CheckoutEvent, CheckoutState>
    implements CheckoutBloc {}

const _nbsp = '\u00A0';
const _dash = ' \u2013 ';

const _openText = 'فتح';
const _titleDelivery = 'وقت التوصيل';
const _titlePickup = 'وقت الاستلام';
const _tonight = 'الليلة';
const _today = 'اليوم';
const _tomorrow = 'غدا';
const _dateToday = 'الخميس 22$_nbspأكتوبر';
const _dateTomorrow = 'الجمعة 23$_nbspأكتوبر';
const _untilThree = 'حتى 3:00$_nbspص';
const _fromNoon = 'من 12:00$_nbspم';
const _noon = 'الظهر';
const _evening = 'المساء';
const _afterMidnight = 'بعد منتصف الليل';
const _confirm = 'تأكيد الوقت';
const _passed = 'لم تعد هذه الفترة متاحة وتوجد فترات أقرب بالأسفل';
const _todayOver = 'انتهت فترات اليوم وتتوفر فترات غدا';
const _showTomorrow = 'عرض فترات الغد';
const _tonightOver = 'انتهت فترات الليلة وتتوفر فترات اليوم';
const _showToday = 'عرض فترات اليوم';
const _closedTomorrow = 'مغلق الآن وتتوفر فترات غدا';
const _closedToday = 'مغلق الآن وتتوفر فترات اليوم';
const _none = 'لا توجد فترات متاحة';
const _at10 = '10:00${_dash}10:30$_nbspم';
const _at1030 = '10:30${_dash}11:00$_nbspم';
const _atNoon = '12:00${_dash}12:30$_nbspم';
const _at1130 = '11:30$_nbspص${_dash}12:00$_nbspم';
const _at130 = '1:30${_dash}2:00$_nbspص';
const _last = '2:30${_dash}3:00$_nbspص';

const _minutesPerDay = 24 * 60;
const _slotMinutes = 30;
const _elevenThirtyAm = 11 * 60 + 30;
const _noonMinute = 12 * 60;
const _tenPm = 22 * 60;
const _oneThirtyAm = _minutesPerDay + 90;
const _threeAm = _minutesPerDay + 3 * 60;

final _dateOfYesterday = DateTime(2026, 10, 21);
final _dateOfToday = DateTime(2026, 10, 22);
final _dateOfTomorrow = DateTime(2026, 10, 23);

/// Half-hour slots from [from] up to [to], minutes counted from the midnight
/// that starts [date]; past 1440 they are after midnight.
List<TimeSlot> _slots(DateTime date, int from, int to) => [
  for (var m = from; m < to; m += _slotMinutes)
    TimeSlot(
      start: DateTime.utc(
        date.year,
        date.month,
        date.day,
      ).add(Duration(minutes: m)),
      from: m % _minutesPerDay,
      to: (m + _slotMinutes) % _minutesPerDay,
      transfer: true,
    ),
];

/// 10:00 م – 3:00 ص, 10 slots (design `today`).
final _todaySlots = _slots(_dateOfToday, _tenPm, _threeAm);

/// 11:30 ص – 3:00 ص, pickup (review S1).
final _pickupSlots = _slots(_dateOfToday, _elevenThirtyAm, _threeAm);

/// 12:00 م – 3:00 ص, 30 slots (design `tomorrow`).
final _tomorrowSlots = _slots(_dateOfTomorrow, _noonMinute, _threeAm);

/// 1:30 – 3:00 ص of the night that began yesterday (design `midnight`).
final _tonightSlots = _slots(_dateOfYesterday, _oneThirtyAm, _threeAm);

/// Today's working day from noon on, after midnight.
final _todayFromNoonSlots = _slots(_dateOfToday, _noonMinute, _threeAm);

SlotDay _todayDay(List<TimeSlot> slots) =>
    SlotDay(day: SlotDayKind.today, date: _dateOfToday, slots: slots);

SlotDay _tomorrowDay(List<TimeSlot> slots) =>
    SlotDay(day: SlotDayKind.tomorrow, date: _dateOfTomorrow, slots: slots);

SlotDay _tonightDay(List<TimeSlot> slots) =>
    SlotDay(day: SlotDayKind.tonight, date: _dateOfYesterday, slots: slots);

final _twoDays = [_todayDay(_todaySlots), _tomorrowDay(_tomorrowSlots)];
final _midnightDays = [
  _tonightDay(_tonightSlots),
  _todayDay(_todayFromNoonSlots),
];

CheckoutOptions _options({
  required List<SlotDay> days,
  AsapState asap = const AsapOk(minutes: 45, transfer: true),
}) => CheckoutOptions(
  place: days.isEmpty ? PlaceState.closed : PlaceState.ok,
  asap: asap,
  days: days,
  transfers: const [],
);

CheckoutState _state({
  required List<SlotDay> days,
  AsapState asap = const AsapOk(minutes: 45, transfer: true),
  CheckoutMethod method = CheckoutMethod.delivery,
  TimeChoice time = const AsapChoice(),
}) => CheckoutState(
  draft: CheckoutDraft(
    method: method,
    place: const NoPlace(),
    time: time,
    phone: null,
    payment: PaymentMethod.cash,
  ),
  options: _options(days: days, asap: asap),
  times: CheckoutLoad.ready,
);

void main() {
  late MockCheckoutBloc bloc;
  late StreamController<CheckoutState> changes;

  /// What each call of the sheet returned.
  late List<TimeSlot?> results;

  setUp(() {
    changes = StreamController.broadcast();
    results = [];
  });

  tearDown(() {
    unawaited(changes.close());
  });

  /// Opens the sheet from a page pushed over another one, in a navigator of
  /// its own like a tab. A second pop would close that page.
  Future<void> open(
    WidgetTester tester, {
    required CheckoutState state,
    Size size = const Size(400, 900),
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    bloc = MockCheckoutBloc();
    whenListen(bloc, changes.stream, initialState: state);
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(),
      ),
    );
    unawaited(
      navigatorKey.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => Scaffold(
            body: Navigator(
              onGenerateRoute: (_) => MaterialPageRoute<void>(
                builder: (context) => Center(
                  child: TextButton(
                    onPressed: () async =>
                        results.add(await showTimeSheet(context, bloc: bloc)),
                    child: const Text(_openText),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(_openText));
    await tester.pumpAndSettle();
  }

  /// A new state reaches the sheet.
  Future<void> emit(WidgetTester tester, CheckoutState state) async {
    changes.add(state);
    await tester.pumpAndSettle();
  }

  final confirmButton = find.widgetWithText(HikaButton, _confirm);
  final closeButton = find.byType(HikaIconButton);

  Finder chip(String text) => find.widgetWithText(HikaChoiceChip, text);

  bool isConfirmOn(WidgetTester tester) =>
      tester.widget<HikaButton>(confirmButton).onPressed != null;

  bool isSelected(WidgetTester tester, String text) =>
      tester.widget<HikaChoiceChip>(chip(text)).selected;

  int tabIndex(WidgetTester tester) =>
      tester.widget<TabBar>(find.byType(TabBar)).controller!.index;

  /// Every text of the sheet, top down.
  List<String?> textsOf(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(find.byType(Text))) text.data,
  ];

  /// The sheet is gone and the page under it is still there.
  void expectClosed() {
    expect(find.text(_confirm), findsNothing);
    expect(find.text(_openText).hitTestable(), findsOneWidget);
  }

  group('showTimeSheet', () {
    testWidgets(
      'should show the title the day tabs with their dates and the parts of '
      'today when it opens',
      (tester) async {
        // Arrange / Act
        await open(tester, state: _state(days: _twoDays));

        // Assert
        final texts = textsOf(tester);
        expect(
          texts,
          containsAll([
            _titleDelivery,
            _today,
            _dateToday,
            _tomorrow,
            _dateTomorrow,
            _evening,
            _afterMidnight,
          ]),
        );
        expect(texts.indexOf(_evening), lessThan(texts.indexOf(_at10)));
        expect(find.byType(HikaChoiceChip), findsNWidgets(10));
        expect(tabIndex(tester), 0);
      },
    );

    testWidgets('should show no title when a part has no slots', (
      tester,
    ) async {
      // Arrange / Act
      await open(tester, state: _state(days: _twoDays));

      // Assert
      expect(find.text(_noon), findsNothing);
    });

    testWidgets(
      'should put 11:30 ص first under الظهر with the pickup title when the '
      'method is pickup',
      (tester) async {
        // Arrange / Act
        await open(
          tester,
          state: _state(
            method: CheckoutMethod.pickup,
            days: [_todayDay(_pickupSlots), _tomorrowDay(_tomorrowSlots)],
          ),
        );

        // Assert
        final texts = textsOf(tester);
        expect(texts, contains(_titlePickup));
        expect(texts.indexOf(_noon), lessThan(texts.indexOf(_at1130)));
        expect(texts.indexOf(_at1130), lessThan(texts.indexOf(_atNoon)));
      },
    );

    testWidgets(
      'should show the 30 slots under three parts when the tomorrow tab is '
      'tapped',
      (tester) async {
        // Arrange
        await open(tester, state: _state(days: _twoDays));

        // Act
        await tester.tap(find.text(_tomorrow));
        await tester.pumpAndSettle();

        // Assert
        expect(tabIndex(tester), 1);
        expect(find.byType(HikaChoiceChip), findsNWidgets(30));
        expect(find.text(_noon), findsOneWidget);
        expect(find.text(_evening), findsOneWidget);
        expect(find.text(_afterMidnight), findsOneWidget);
        expect(find.text(_atNoon), findsOneWidget);
        expect(find.text(_last), findsOneWidget);
      },
    );

    testWidgets(
      'should show the night and the day tabs with their hours when it is '
      'after midnight',
      (tester) async {
        // Arrange / Act
        await open(tester, state: _state(days: _midnightDays));

        // Assert
        expect(
          textsOf(tester),
          containsAll([_tonight, _untilThree, _today, _fromNoon]),
        );
        expect(find.text(_dateToday), findsNothing);
        expect(find.text(_afterMidnight), findsOneWidget);
        expect(find.text(_evening), findsNothing);
        expect(find.byType(HikaChoiceChip), findsNWidgets(3));
        expect(find.text(_at130), findsOneWidget);
      },
    );

    testWidgets(
      'should open on the day of the chosen time scrolled to it with its chip '
      'red and the button on',
      (tester) async {
        // Arrange / Act
        await open(
          tester,
          state: _state(days: _twoDays, time: SlotChoice(_tomorrowSlots.last)),
          size: const Size(360, 640),
        );

        // Assert
        expect(tabIndex(tester), 1);
        expect(isSelected(tester, _last), isTrue);
        expect(find.text(_last).hitTestable(), findsOneWidget);
        expect(find.text(_atNoon).hitTestable(), findsNothing);
        expect(isConfirmOn(tester), isTrue);
      },
    );

    testWidgets('should keep the button off when nothing is picked yet', (
      tester,
    ) async {
      // Arrange / Act
      await open(tester, state: _state(days: _twoDays));

      // Assert
      expect(isConfirmOn(tester), isFalse);
      expect(
        tester.widgetList<HikaChoiceChip>(find.byType(HikaChoiceChip)),
        everyElement(
          isA<HikaChoiceChip>().having((c) => c.selected, 'selected', false),
        ),
      );
    });

    testWidgets('should turn the button on and mark the chip when a slot is '
        'tapped', (tester) async {
      // Arrange
      await open(tester, state: _state(days: _twoDays));

      // Act
      await tester.tap(chip(_at10));
      await tester.pump();

      // Assert
      expect(isSelected(tester, _at10), isTrue);
      expect(isSelected(tester, _at1030), isFalse);
      expect(isConfirmOn(tester), isTrue);
      expect(results, isEmpty);
    });

    testWidgets(
      'should return the picked slot once when تأكيد الوقت is tapped',
      (tester) async {
        // Arrange
        await open(tester, state: _state(days: _twoDays));
        await tester.tap(chip(_at1030));
        await tester.pump();

        // Act
        await tester.tap(confirmButton);
        await tester.pumpAndSettle();

        // Assert
        expect(results, [_todaySlots[1]]);
        expectClosed();
      },
    );

    for (final (name, close) in <(String, Future<void> Function(WidgetTester))>[
      ('the close button is tapped', (tester) => tester.tap(closeButton)),
      (
        'it is dragged down',
        (tester) =>
            tester.fling(find.text(_titleDelivery), const Offset(0, 400), 2000),
      ),
      (
        'the page above it is tapped',
        (tester) => tester.tapAt(const Offset(200, 10)),
      ),
      ('back is pressed', (tester) => tester.binding.handlePopRoute()),
    ]) {
      testWidgets('should give nothing when $name after a pick', (
        tester,
      ) async {
        // Arrange
        await open(tester, state: _state(days: _twoDays));
        await tester.tap(chip(_at10));
        await tester.pump();

        // Act
        await close(tester);
        await tester.pumpAndSettle();

        // Assert
        expect(results, [null]);
        expectClosed();
      });
    }

    testWidgets('should keep the pick when new times still have it', (
      tester,
    ) async {
      // Arrange
      await open(tester, state: _state(days: _twoDays));
      await tester.tap(chip(_at10));
      await tester.pump();

      // Act: the same times again, as a new answer.
      await emit(
        tester,
        _state(
          days: [
            _todayDay(_slots(_dateOfToday, _tenPm, _threeAm)),
            _tomorrowDay(_tomorrowSlots),
          ],
        ),
      );

      // Assert
      expect(isSelected(tester, _at10), isTrue);
      expect(isConfirmOn(tester), isTrue);
      expect(find.text(_passed), findsNothing);
    });

    testWidgets(
      'should show the passed text and turn the button off when new times '
      'lost the pick',
      (tester) async {
        // Arrange
        await open(tester, state: _state(days: _twoDays));
        await tester.tap(chip(_at10));
        await tester.pump();

        // Act: 10:00 passed.
        await emit(
          tester,
          _state(
            days: [
              _todayDay(_slots(_dateOfToday, _tenPm + 30, _threeAm)),
              _tomorrowDay(_tomorrowSlots),
            ],
          ),
        );

        // Assert
        final texts = textsOf(tester);
        expect(find.byType(InlineAlert), findsOneWidget);
        expect(texts.indexOf(_passed), lessThan(texts.indexOf(_evening)));
        expect(find.text(_at10), findsNothing);
        expect(isConfirmOn(tester), isFalse);
        expect(results, isEmpty);
      },
    );

    testWidgets(
      'should close with nothing when the area closed while it is open',
      (tester) async {
        // Arrange
        await open(tester, state: _state(days: _twoDays));
        await tester.tap(chip(_at10));
        await tester.pump();

        // Act
        await emit(
          tester,
          _state(days: const [], asap: const AsapClosed(opensAt: null)),
        );

        // Assert
        expect(results, [null]);
        expectClosed();
      },
    );

    testWidgets(
      'should show the tomorrow tab when عرض فترات الغد is tapped on an '
      'ended today',
      (tester) async {
        // Arrange
        await open(
          tester,
          state: _state(
            days: [_todayDay(const []), _tomorrowDay(_tomorrowSlots)],
          ),
        );
        expect(find.text(_todayOver), findsOneWidget);
        expect(find.byType(HikaChoiceChip), findsNothing);
        expect(find.text(_dateToday), findsOneWidget);

        // Act
        await tester.tap(find.text(_showTomorrow));
        await tester.pumpAndSettle();

        // Assert
        expect(tabIndex(tester), 1);
        expect(find.text(_todayOver), findsNothing);
        expect(find.byType(HikaChoiceChip), findsNWidgets(30));
      },
    );

    testWidgets('should keep the pick when another tab is shown and back', (
      tester,
    ) async {
      // Arrange
      await open(tester, state: _state(days: _twoDays));
      await tester.tap(chip(_at10));
      await tester.pump();

      // Act
      await tester.tap(find.text(_tomorrow));
      await tester.pumpAndSettle();
      expect(isConfirmOn(tester), isTrue);
      await tester.tap(find.text(_today));
      await tester.pumpAndSettle();

      // Assert
      expect(isSelected(tester, _at10), isTrue);
      expect(isConfirmOn(tester), isTrue);
    });

    group('P4 texts', () {
      testWidgets(
        'should say the night is over with no hours under its tab when '
        'tonight has no slots left',
        (tester) async {
          // Arrange / Act
          await open(
            tester,
            state: _state(
              days: [_tonightDay(const []), _todayDay(_todayFromNoonSlots)],
            ),
          );

          // Assert
          expect(find.text(_tonightOver), findsOneWidget);
          expect(find.text(_showToday), findsOneWidget);
          expect(find.textContaining('حتى'), findsNothing);
          expect(find.text(_fromNoon), findsOneWidget);

          // Act
          await tester.tap(find.text(_showToday));
          await tester.pumpAndSettle();

          // Assert
          expect(tabIndex(tester), 1);
          expect(find.text(_atNoon), findsOneWidget);
        },
      );

      testWidgets(
        'should say closed with tomorrow when the owner closed before '
        'midnight',
        (tester) async {
          // Arrange / Act
          await open(
            tester,
            state: _state(
              days: [_todayDay(const []), _tomorrowDay(_tomorrowSlots)],
              asap: const AsapClosed(opensAt: null),
            ),
          );

          // Assert
          expect(find.text(_closedTomorrow), findsOneWidget);
          expect(find.text(_showTomorrow), findsOneWidget);
          expect(find.text(_todayOver), findsNothing);
        },
      );

      testWidgets(
        'should say closed with today when the owner closed after midnight',
        (tester) async {
          // Arrange / Act
          await open(
            tester,
            state: _state(
              days: [_tonightDay(const []), _todayDay(_todayFromNoonSlots)],
              asap: const AsapClosed(opensAt: null),
            ),
          );

          // Assert
          expect(find.text(_closedToday), findsOneWidget);
          expect(find.text(_showToday), findsOneWidget);
        },
      );

      testWidgets(
        'should say no slots without a button when the second day has none',
        (tester) async {
          // Arrange
          await open(
            tester,
            state: _state(
              days: [_todayDay(_todaySlots), _tomorrowDay(const [])],
            ),
          );

          // Act
          await tester.tap(find.text(_tomorrow));
          await tester.pumpAndSettle();

          // Assert
          expect(find.text(_none), findsOneWidget);
          expect(find.text(_showTomorrow), findsNothing);
          expect(find.text(_showToday), findsNothing);
          expect(find.byType(HikaChoiceChip), findsNothing);
          expect(find.text(_dateTomorrow), findsOneWidget);
        },
      );
    });

    testWidgets(
      'should scroll the list and keep the button on the screen when the '
      'screen is 360 by 640 with a large font',
      (tester) async {
        // Arrange
        await open(
          tester,
          state: _state(days: _twoDays),
          size: const Size(360, 640),
          textScale: 1.3,
        );
        await tester.tap(find.text(_tomorrow));
        await tester.pumpAndSettle();
        expect(find.text(_atNoon).hitTestable(), findsOneWidget);
        expect(find.text(_last).hitTestable(), findsNothing);
        expect(confirmButton.hitTestable(), findsOneWidget);

        // Act
        await tester.drag(find.text(_noon), const Offset(0, -2000));
        await tester.pumpAndSettle();

        // Assert
        expect(find.text(_last).hitTestable(), findsOneWidget);
        expect(confirmButton.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
