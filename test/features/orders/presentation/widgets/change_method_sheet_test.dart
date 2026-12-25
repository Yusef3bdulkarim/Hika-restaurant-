import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/core/widgets/hika_radio_card.dart';
import 'package:hika_app/core/widgets/skeleton.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_options.dart';
import 'package:hika_app/features/checkout/domain/usecases/get_checkout_options.dart';
import 'package:hika_app/features/orders/domain/entities/order.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';
import 'package:hika_app/features/orders/presentation/bloc/transfer_action_bloc.dart';
import 'package:hika_app/features/orders/presentation/widgets/change_method_sheet.dart';
import 'package:mocktail/mocktail.dart';

class _MockTransferActionBloc
    extends MockBloc<TransferActionEvent, TransferActionState>
    implements TransferActionBloc {}

class _MockGetCheckoutOptions extends Mock implements GetCheckoutOptions {}

const _openText = 'فتح';
const _title = 'تغيير طريقة الدفع';
const _hint = 'رقم الطلب ووقت الحجز لن يتغيرا';
const _confirm = 'تأكيد التغيير';
const _vodafone = 'Vodafone Cash';
const _instapay = 'InstaPay';
const _cash = 'الدفع نقدا';
const _courier = 'للمندوب عند الاستلام';
const _branch = 'في الفرع عند الاستلام';
const _failed = 'تعذر تغيير طريقة الدفع';
const _instapayOff = 'الدفع عبر InstaPay غير متاح الآن';
const _offline = 'لا يوجد اتصال بالإنترنت';
const _orderId = 'order-1';

const _delivered = DeliveredTo(
  areaName: 'الحي الأول',
  description: 'شارع النيل',
);

/// How the sheet asks for the transfer methods.
const _asked = (method: CheckoutMethod.pickup, areaId: null, fresh: false);

CheckoutOptions _optionsWith(List<PaymentMethod> transfers) => CheckoutOptions(
  place: PlaceState.ok,
  asap: const AsapOk(minutes: 30, transfer: true),
  days: const [],
  transfers: transfers,
);

const _working = TransferActionWorking(TransferActionKind.change);

void main() {
  late _MockTransferActionBloc bloc;
  late StreamController<TransferActionState> states;
  late _MockGetCheckoutOptions getOptions;

  setUp(() {
    bloc = _MockTransferActionBloc();
    states = StreamController<TransferActionState>();
    whenListen(bloc, states.stream, initialState: const TransferActionIdle());
    getOptions = _MockGetCheckoutOptions();
    when(() => getOptions(_asked)).thenAnswer(
      (_) async => ApiSuccess(
        _optionsWith(const [
          PaymentMethod.vodafoneCash,
          PaymentMethod.instapay,
        ]),
      ),
    );
  });

  tearDown(() => unawaited(states.close()));

  /// Opens the sheet from a page pushed over another one: a second pop would
  /// close that page. With [settle] false the frames are pumped by time, for
  /// a gray card or a spinner that never settles.
  Future<void> open(
    WidgetTester tester, {
    PaymentMethod current = PaymentMethod.vodafoneCash,
    OrderPlace place = _delivered,
    bool settle = true,
    Size size = const Size(400, 900),
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearAllTestValues);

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
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showChangeMethodSheet(
                  context,
                  bloc: bloc,
                  getOptions: getOptions,
                  orderId: _orderId,
                  current: current,
                  place: place,
                ),
                child: const Text(_openText),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(_openText));
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }
  }

  /// Pumps one second: a spinner never settles.
  Future<void> wait(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  final confirmButton = find.widgetWithText(HikaButton, _confirm);

  HikaRadioCard cardOf(WidgetTester tester, String title) =>
      tester.widget<HikaRadioCard>(find.widgetWithText(HikaRadioCard, title));

  group('showChangeMethodSheet', () {
    testWidgets('should show the title and its line when it opens', (
      tester,
    ) async {
      // Arrange & Act
      await open(tester);

      // Assert
      expect(find.text(_title), findsOneWidget);
      expect(find.text(_hint), findsOneWidget);
    });

    testWidgets('should show InstaPay and cash when the order pays by '
        'Vodafone Cash', (tester) async {
      // Arrange & Act
      await open(tester);

      // Assert
      expect(find.widgetWithText(HikaRadioCard, _instapay), findsOneWidget);
      expect(find.widgetWithText(HikaRadioCard, _cash), findsOneWidget);
      expect(find.widgetWithText(HikaRadioCard, _vodafone), findsNothing);
    });

    testWidgets('should show Vodafone Cash and cash when the order pays by '
        'InstaPay', (tester) async {
      // Arrange & Act
      await open(tester, current: PaymentMethod.instapay);

      // Assert
      expect(find.widgetWithText(HikaRadioCard, _vodafone), findsOneWidget);
      expect(find.widgetWithText(HikaRadioCard, _cash), findsOneWidget);
      expect(find.widgetWithText(HikaRadioCard, _instapay), findsNothing);
    });

    testWidgets('should show the other transfer over cash when both are on', (
      tester,
    ) async {
      // Arrange & Act
      await open(tester);

      // Assert
      expect(
        tester.getTopLeft(find.text(_instapay)).dy,
        lessThan(tester.getTopLeft(find.text(_cash)).dy),
      );
    });

    testWidgets('should ask the kept options of a pickup once when it opens', (
      tester,
    ) async {
      // Arrange & Act
      await open(tester);

      // Assert
      verify(() => getOptions(_asked)).called(1);
    });

    testWidgets('should show a gray card and cash while the options load', (
      tester,
    ) async {
      // Arrange
      when(() => getOptions(_asked))
          .thenAnswer((_) => Completer<ApiResult<CheckoutOptions>>().future);

      // Act
      await open(tester, settle: false);

      // Assert
      expect(find.byType(HikaShimmer), findsOneWidget);
      expect(find.widgetWithText(HikaRadioCard, _cash), findsOneWidget);
      expect(find.widgetWithText(HikaRadioCard, _instapay), findsNothing);
    });

    testWidgets('should show cash only when the other transfer is off', (
      tester,
    ) async {
      // Arrange
      when(() => getOptions(_asked)).thenAnswer(
        (_) async =>
            ApiSuccess(_optionsWith(const [PaymentMethod.vodafoneCash])),
      );

      // Act
      await open(tester);

      // Assert
      expect(find.byType(HikaRadioCard), findsOneWidget);
      expect(find.widgetWithText(HikaRadioCard, _cash), findsOneWidget);
    });

    testWidgets('should show cash only when the options could not be asked', (
      tester,
    ) async {
      // Arrange
      when(() => getOptions(_asked))
          .thenAnswer((_) async => const ApiFailure(NetworkFailure()));

      // Act
      await open(tester);

      // Assert
      expect(find.byType(HikaShimmer), findsNothing);
      expect(find.byType(HikaRadioCard), findsOneWidget);
      expect(find.widgetWithText(HikaRadioCard, _cash), findsOneWidget);
    });

    testWidgets('should say the courier takes the cash when the order is '
        'delivered', (tester) async {
      // Arrange & Act
      await open(tester);

      // Assert
      expect(cardOf(tester, _cash).subtitle, _courier);
    });

    testWidgets('should say the branch takes the cash when the order is '
        'picked up', (tester) async {
      // Arrange & Act
      await open(tester, place: const PickedUp());

      // Assert
      expect(cardOf(tester, _cash).subtitle, _branch);
    });

    testWidgets('should keep confirm off until a method is chosen', (
      tester,
    ) async {
      // Arrange
      await open(tester);
      final before = tester.widget<HikaButton>(confirmButton).onPressed;

      // Act
      await tester.tap(find.text(_cash));
      await tester.pump();

      // Assert
      expect(before, isNull);
      expect(tester.widget<HikaButton>(confirmButton).onPressed, isNotNull);
      expect(cardOf(tester, _cash).selected, isTrue);
    });

    testWidgets('should send the chosen method when confirm is tapped', (
      tester,
    ) async {
      // Arrange
      await open(tester);
      await tester.tap(find.text(_instapay));
      await tester.pump();

      // Act
      await tester.tap(confirmButton);
      await tester.pump();

      // Assert
      verify(
        () => bloc.add(
          const TransferMethodChanged(
            orderId: _orderId,
            method: PaymentMethod.instapay,
          ),
        ),
      ).called(1);
    });

    testWidgets('should spin on confirm while the change runs', (tester) async {
      // Arrange
      await open(tester);
      await tester.tap(find.text(_cash));
      await tester.pump();
      await tester.tap(confirmButton);

      // Act
      states.add(_working);
      await wait(tester);

      // Assert
      expect(tester.widget<HikaButton>(confirmButton).isLoading, isTrue);
    });

    testWidgets('should close when the change is done', (tester) async {
      // Arrange
      await open(tester);
      await tester.tap(find.text(_cash));
      await tester.pump();
      await tester.tap(confirmButton);
      states.add(_working);
      await wait(tester);

      // Act
      states.add(const TransferActionDone(TransferActionKind.change, 1));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(_title), findsNothing);
      expect(find.text(_openText), findsOneWidget);
    });

    testWidgets('should take away a method that was switched off and show '
        'its message', (tester) async {
      // Arrange
      await open(tester);
      await tester.tap(find.text(_instapay));
      await tester.pump();
      await tester.tap(confirmButton);
      states.add(_working);
      await wait(tester);

      // Act
      states.add(
        const TransferActionRefused(
          TransferActionKind.change,
          TransferActionRefusal.methodOff,
          1,
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(_instapayOff), findsOneWidget);
      expect(find.widgetWithText(HikaRadioCard, _instapay), findsNothing);
      expect(tester.widget<HikaButton>(confirmButton).onPressed, isNull);
    });

    testWidgets('should stay open with its message when the change failed', (
      tester,
    ) async {
      // Arrange
      await open(tester);
      await tester.tap(find.text(_cash));
      await tester.pump();
      await tester.tap(confirmButton);
      states.add(_working);
      await wait(tester);

      // Act
      states.add(
        const TransferActionRefused(
          TransferActionKind.change,
          TransferActionRefusal.failed,
          1,
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(_failed), findsOneWidget);
      expect(find.text(_title), findsOneWidget);
      expect(cardOf(tester, _cash).selected, isTrue);
      expect(tester.widget<HikaButton>(confirmButton).isLoading, isFalse);
    });

    testWidgets('should show the offline message when there is no '
        'connection', (tester) async {
      // Arrange
      await open(tester);
      await tester.tap(find.text(_cash));
      await tester.pump();
      await tester.tap(confirmButton);

      // Act
      states.add(
        const TransferActionRefused(
          TransferActionKind.change,
          TransferActionRefusal.offline,
          1,
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(_offline), findsOneWidget);
      expect(find.text(_title), findsOneWidget);
    });

    testWidgets('should take the message away when confirm is tapped again', (
      tester,
    ) async {
      // Arrange
      await open(tester);
      await tester.tap(find.text(_cash));
      await tester.pump();
      await tester.tap(confirmButton);
      states.add(
        const TransferActionRefused(
          TransferActionKind.change,
          TransferActionRefusal.failed,
          1,
        ),
      );
      await tester.pumpAndSettle();

      // Act
      await tester.tap(confirmButton);
      await tester.pump();

      // Assert
      expect(find.text(_failed), findsNothing);
    });

    testWidgets('should not close by back while the change runs', (
      tester,
    ) async {
      // Arrange
      await open(tester);
      await tester.tap(find.text(_cash));
      await tester.pump();
      await tester.tap(confirmButton);
      states.add(_working);
      await wait(tester);

      // Act
      await tester.binding.handlePopRoute();
      await wait(tester);

      // Assert
      expect(find.text(_title), findsOneWidget);
    });

    testWidgets('should not close by a scrim tap while the change runs', (
      tester,
    ) async {
      // Arrange
      await open(tester);
      await tester.tap(find.text(_cash));
      await tester.pump();
      await tester.tap(confirmButton);
      states.add(_working);
      await wait(tester);

      // Act
      await tester.tapAt(const Offset(20, 20));
      await wait(tester);

      // Assert
      expect(find.text(_title), findsOneWidget);
    });

    testWidgets('should not close by a drag down while the change runs', (
      tester,
    ) async {
      // Arrange
      await open(tester);
      await tester.tap(find.text(_cash));
      await tester.pump();
      await tester.tap(confirmButton);
      states.add(_working);
      await wait(tester);

      // Act: the body takes no hit while busy, the drag still reaches the
      // sheet.
      await tester.drag(
        find.text(_title),
        const Offset(0, 400),
        warnIfMissed: false,
      );
      await wait(tester);

      // Assert
      expect(find.text(_title), findsOneWidget);
    });

    testWidgets('should take no tap on the cards while the change runs', (
      tester,
    ) async {
      // Arrange
      await open(tester);
      await tester.tap(find.text(_cash));
      await tester.pump();
      await tester.tap(confirmButton);
      states.add(_working);
      await wait(tester);

      // Act
      await tester.tap(find.text(_instapay), warnIfMissed: false);
      await wait(tester);

      // Assert
      expect(cardOf(tester, _cash).selected, isTrue);
      expect(cardOf(tester, _instapay).selected, isFalse);
    });

    testWidgets('should close by a drag down when no call runs', (
      tester,
    ) async {
      // Arrange
      await open(tester);

      // Act
      await tester.drag(find.text(_title), const Offset(0, 400));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(_title), findsNothing);
      expect(find.text(_openText), findsOneWidget);
    });

    testWidgets('should throw when the order pays cash', (tester) async {
      // Arrange
      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      final context = tester.element(find.byType(SizedBox));

      // Act
      void show() => showChangeMethodSheet(
        context,
        bloc: bloc,
        getOptions: getOptions,
        orderId: _orderId,
        current: PaymentMethod.cash,
        place: _delivered,
      );

      // Assert
      expect(show, throwsArgumentError);
    });

    testWidgets('should fit 360 x 640 at 130 % font with no overflow', (
      tester,
    ) async {
      // Arrange
      await open(tester, size: const Size(360, 640), textScale: 1.3);
      await tester.tap(find.text(_instapay));
      await tester.pump();
      await tester.tap(confirmButton);

      // Act
      states.add(
        const TransferActionRefused(
          TransferActionKind.change,
          TransferActionRefusal.methodOff,
          1,
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(tester.takeException(), isNull);
      expect(confirmButton.hitTestable(), findsOneWidget);
    });
  });
}
