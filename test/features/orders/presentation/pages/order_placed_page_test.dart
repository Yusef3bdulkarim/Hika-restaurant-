import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/launcher/url_launcher_service.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_stamp.dart';
import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
import 'package:hika_app/features/app_config/domain/entities/branch.dart';
import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/notifications/domain/entities/notification_permission.dart';
import 'package:hika_app/features/notifications/domain/entities/push_prompt.dart';
import 'package:hika_app/features/notifications/presentation/bloc/push_prompt_bloc.dart';
import 'package:hika_app/features/orders/domain/entities/order.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';
import 'package:hika_app/features/orders/presentation/bloc/order_placed_bloc.dart';
import 'package:hika_app/features/orders/presentation/pages/order_placed_page.dart';
import 'package:hika_app/features/orders/presentation/widgets/order_placed_skeleton.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fake_push_prompt.dart';
import '../../../../helpers/mock_app_config_bloc.dart';

class _MockUrlLauncherService extends Mock implements UrlLauncherService {}

class _MockOrderPlacedBloc extends MockBloc<OrderPlacedEvent, OrderPlacedState>
    implements OrderPlacedBloc {}

class _MockPushPromptBloc extends MockBloc<PushPromptEvent, PushPromptState>
    implements PushPromptBloc {}

/// Never opens the notifications sheet.
_MockPushPromptBloc _idlePushPromptBloc() {
  final bloc = _MockPushPromptBloc();
  whenListen(
    bloc,
    const Stream<PushPromptState>.empty(),
    initialState: const PushPromptIdle(),
  );
  return bloc;
}

const _title = 'تم تسجيل طلبك';
const _track = 'تتبع الطلب';
const _home = 'العودة إلى الرئيسية';
const _loadFailed = 'تعذر تحميل تفاصيل الطلب';
const _retry = 'إعادة المحاولة';
const _map = 'فتح في الخرائط';
const _mapFailed = 'تعذر فتح الخرائط';

const _loading = OrderPlacedState();
const _offline = OrderPlacedState(load: OrderPlacedLoad.offline);
const _failed = OrderPlacedState(load: OrderPlacedLoad.failed);

Order _order({
  OrderPlace place = _delivered,
  OrderStatus status = OrderStatus.received,
  OrderTime? time,
  OrderPayment payment = const CashPayment(),
}) => Order(
  id: 'o1',
  number: 1024,
  status: status,
  createdAt: DateTime(2026, 12, 22, 21),
  place: place,
  time: time ?? ExpectedAt(at: DateTime(2026, 12, 22, 21, 40)),
  lines: [
    ItemLine(itemId: 'i1', name: 'صنف', qty: 1, unitPrice: 100),
    ItemLine(itemId: 'i2', name: 'صنف', qty: 1, unitPrice: 100),
    ItemLine(itemId: 'i3', name: 'صنف', qty: 1, unitPrice: 203),
  ],
  promoCode: null,
  total: 403,
  deliveryFee: 20,
  points: const Points(points: 260, value: 13),
  payment: payment,
  cancelledBy: null,
);

final _vodafone = TransferPayment(
  method: PaymentMethod.vodafoneCash,
  account: const VodafoneCashAccount(number: '01012345678', name: 'هيكا'),
  holdUntil: DateTime(2026, 12, 22, 21, 30),
  reviewMinutes: 10,
  isHoldExtended: false,
  uploadFile: 'r1.jpg',
  isReceiptSent: true,
);

/// A transfer whose receipt was sent.
Order _transfer({
  OrderPlace place = _delivered,
  OrderTime? time,
  OrderStatus status = OrderStatus.received,
}) => _order(place: place, time: time, status: status, payment: _vodafone);

const _delivered = DeliveredTo(
  areaName: 'منطقة ج',
  description: 'بجوار مسجد النور',
);

OrderPlacedState _ready(Order order) =>
    OrderPlacedState(load: OrderPlacedLoad.ready, order: order);

const _withBranch = AppConfigLoaded(
  AppConfig(
    minSupportedVersion: '1.0.0',
    latestVersion: '1.0.0',
    isUnderMaintenance: false,
    branch: Branch(
      name: 'فرع هيكا',
      address: 'عنوان الفرع',
      mapsUrl: 'https://maps.app.goo.gl/x',
    ),
  ),
);

// The stamp ends at 850 ms (400 ms wait + 450 ms), the rest then fades in
// over 200 ms. With reduced motion both end at 600 ms.
const _stampEnd = Duration(milliseconds: 850);
const _fade = Duration(milliseconds: 200);

void main() {
  late _MockOrderPlacedBloc bloc;
  late int tracked;
  late int wentHome;
  late _MockUrlLauncherService launcher;

  setUp(() {
    tracked = 0;
    wentHome = 0;
    launcher = _MockUrlLauncherService();
  });

  /// Pumps the page with [number] over a bloc in [state] that then emits
  /// [changes]. The first frame is pumped, the motion is not. Without
  /// [pushPrompt] the notifications sheet never opens.
  Future<void> pump(
    WidgetTester tester, {
    int? number = 1024,
    OrderPlacedState state = _loading,
    Stream<OrderPlacedState> changes = const Stream.empty(),
    AppConfigState config = const AppConfigInitial(),
    bool mapOpens = true,
    bool reducedMotion = false,
    Size size = const Size(360, 800),
    double textScale = 1,
    ValueChanged<String>? onStillWaiting,
    PushPromptBloc? pushPrompt,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    bloc = _MockOrderPlacedBloc();
    whenListen(bloc, changes, initialState: state);
    when(() => launcher.openWebPage(any())).thenAnswer(
      (_) async =>
          mapOpens ? const ApiSuccess(null) : const ApiFailure(LaunchFailure()),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: HikaTheme.light(),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        // Reduced motion through the page's MediaQuery, as the stamp reads
        // it: the platform flag also speeds every controller up 20 times.
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(disableAnimations: reducedMotion),
          child: child!,
        ),
        home: MultiBlocProvider(
          providers: [
            BlocProvider<OrderPlacedBloc>.value(value: bloc),
            BlocProvider<AppConfigBloc>.value(
              value: mockAppConfigBloc(initial: config),
            ),
            BlocProvider<PushPromptBloc>.value(
              value: pushPrompt ?? _idlePushPromptBloc(),
            ),
          ],
          child: OrderPlacedPage(
            number: number,
            launcher: launcher,
            onTrack: () => tracked++,
            onHome: () => wentHome++,
            onStillWaiting: onStillWaiting,
          ),
        ),
      ),
    );
  }

  /// How much of [finder] shows: the product of the fades above it.
  double shown(WidgetTester tester, Finder finder) => tester
      .widgetList<FadeTransition>(
        find.ancestor(of: finder, matching: find.byType(FadeTransition)),
      )
      .fold(1, (shown, fade) => shown * fade.opacity.value);

  /// Pumps the whole motion: the stamp, then the fade.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump(_stampEnd);
    await tester.pump(_fade);
    await tester.pump(_fade);
  }

  group('stamp', () {
    testWidgets('should start the stamp with the number when the order is '
        'not here yet', (tester) async {
      // Arrange + Act
      await pump(tester);

      // Assert
      expect(find.byType(HikaStamp), findsOneWidget);
      expect(find.text('#1024'), findsOneWidget);
    });

    testWidgets('should wait for the number of the order when the page has '
        'none', (tester) async {
      // Arrange
      final changes = StreamController<OrderPlacedState>();
      addTearDown(changes.close);
      await pump(tester, number: null, changes: changes.stream);
      expect(find.byType(HikaStamp), findsNothing);

      // Act
      changes.add(_ready(_order()));
      await tester.pump();

      // Assert
      expect(find.text('#1024'), findsOneWidget);
    });

    testWidgets('should keep the rest hidden when the stamp waits for the '
        'number', (tester) async {
      // Arrange
      await pump(tester, number: null);

      // Act
      await settle(tester);

      // Assert
      expect(shown(tester, find.text(_track)), 0);
    });
  });

  group('motion', () {
    testWidgets('should keep the rest hidden while the stamp moves', (
      tester,
    ) async {
      // Arrange
      await pump(tester, state: _ready(_order()));

      // Act
      await tester.pump(_stampEnd - const Duration(milliseconds: 10));

      // Assert
      expect(shown(tester, find.text(_title)), 0);
      expect(shown(tester, find.text(_track)), 0);
    });

    testWidgets('should fade the rest in when the stamp is at rest', (
      tester,
    ) async {
      // Arrange
      await pump(tester, state: _ready(_order()));
      await tester.pump(_stampEnd);

      // Act
      await tester.pump(const Duration(milliseconds: 100));
      final halfway = shown(tester, find.text(_title));
      await tester.pump(_fade);

      // Assert
      expect(halfway, inExclusiveRange(0, 1));
      expect(shown(tester, find.text(_title)), 1);
      expect(shown(tester, find.text(_track)), 1);
      expect(shown(tester, find.text(_home)), 1);
    });

    testWidgets('should show gray bars when the order is not here', (
      tester,
    ) async {
      // Arrange
      await pump(tester);

      // Act
      await settle(tester);

      // Assert
      expect(find.byType(OrderPlacedSkeleton), findsOneWidget);
      expect(find.text(_title), findsNothing);
      expect(shown(tester, find.byType(OrderPlacedSkeleton)), 1);
    });

    testWidgets('should show the order when it comes after the bars', (
      tester,
    ) async {
      // Arrange
      final changes = StreamController<OrderPlacedState>();
      addTearDown(changes.close);
      await pump(tester, changes: changes.stream);
      await settle(tester);

      // Act
      changes.add(_ready(_order()));
      await tester.pump();

      // Assert
      expect(find.byType(OrderPlacedSkeleton), findsNothing);
      expect(find.text(_title), findsOneWidget);
    });

    testWidgets('should fade the whole page in with the stamp when motion is '
        'reduced', (tester) async {
      // Arrange
      await pump(tester, state: _ready(_order()), reducedMotion: true);

      // Act
      await tester.pump(HikaStamp.delay);
      final beforeFade = shown(tester, find.text(_title));
      await tester.pump(const Duration(milliseconds: 100));
      final halfway = shown(tester, find.text(_title));
      await tester.pump(const Duration(milliseconds: 100));

      // Assert
      expect(beforeFade, moreOrLessEquals(0));
      expect(halfway, inExclusiveRange(0, 1));
      expect(shown(tester, find.text(_title)), 1);
      expect(shown(tester, find.byType(HikaStamp)), 1);
    });

    testWidgets('should fade the page in at its planned time when the phone '
        'disables animations', (tester) async {
      // Arrange
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await pump(tester, state: _ready(_order()), reducedMotion: true);

      // Act
      await tester.pump(HikaStamp.delay);
      final beforeFade = shown(tester, find.text(_title));
      await tester.pump(const Duration(milliseconds: 100));
      final halfway = shown(tester, find.text(_title));
      await tester.pump(const Duration(milliseconds: 100));

      // Assert
      expect(beforeFade, moreOrLessEquals(0));
      expect(halfway, inExclusiveRange(0, 1));
      expect(shown(tester, find.text(_title)), 1);
    });
  });

  group('order not read', () {
    for (final (name, state) in [('failed', _failed), ('offline', _offline)]) {
      testWidgets('should show the box, the stamp and both buttons when the '
          'order is $name', (tester) async {
        // Arrange
        await pump(tester, state: state);

        // Act
        await settle(tester);

        // Assert
        expect(find.text(_loadFailed), findsOneWidget);
        expect(find.byType(HikaStamp), findsOneWidget);
        expect(shown(tester, find.text(_track)), 1);
        expect(shown(tester, find.text(_home)), 1);
      });
    }

    testWidgets('should show the box and the buttons at once when there is no '
        'number and the order failed', (tester) async {
      // Arrange
      await pump(tester, number: null, state: _failed);

      // Act
      await tester.pump(_fade);

      // Assert
      expect(find.byType(HikaStamp), findsNothing);
      expect(shown(tester, find.text(_loadFailed)), 1);
      expect(shown(tester, find.text(_home)), 1);
    });

    testWidgets('should start the stamp when the order comes after the box', (
      tester,
    ) async {
      // Arrange
      final changes = StreamController<OrderPlacedState>();
      addTearDown(changes.close);
      await pump(
        tester,
        number: null,
        state: _offline,
        changes: changes.stream,
      );
      await tester.pump(_fade);

      // Act
      changes.add(_ready(_order()));
      await tester.pump();

      // Assert
      expect(find.text('#1024'), findsOneWidget);
      expect(shown(tester, find.text(_title)), 1);
    });

    testWidgets('should read the order again when retry is tapped', (
      tester,
    ) async {
      // Arrange
      await pump(tester, state: _failed);
      await settle(tester);

      // Act
      await tester.tap(find.text(_retry));

      // Assert
      verify(() => bloc.add(const OrderPlacedRetried())).called(1);
    });
  });

  group('buttons', () {
    testWidgets('should ignore a tap on home when it does not show yet', (
      tester,
    ) async {
      // Arrange
      await pump(tester, state: _ready(_order()));
      await tester.pump(const Duration(milliseconds: 100));

      // Act
      await tester.tap(find.text(_home), warnIfMissed: false);
      await tester.pump(_stampEnd);
      await tester.pump(_fade);

      // Assert
      expect(wentHome, 0);
    });

    testWidgets('should call onTrack once when track is tapped', (
      tester,
    ) async {
      // Arrange
      await pump(tester, state: _ready(_order()));
      await settle(tester);

      // Act
      await tester.tap(find.text(_track));

      // Assert
      expect(tracked, 1);
      expect(wentHome, 0);
    });

    testWidgets('should call onHome once when home is tapped', (tester) async {
      // Arrange
      await pump(tester, state: _ready(_order()));
      await settle(tester);

      // Act
      await tester.tap(find.text(_home));

      // Assert
      expect(wentHome, 1);
      expect(tracked, 0);
    });

    testWidgets('should call onHome once when system back is used', (
      tester,
    ) async {
      // Arrange
      await pump(tester, state: _ready(_order()));
      await settle(tester);

      // Act
      await tester.binding.handlePopRoute();
      await tester.pump();

      // Assert
      expect(wentHome, 1);
      expect(find.byType(OrderPlacedPage), findsOneWidget);
    });
  });

  group('map', () {
    testWidgets('should show a snackbar when the map does not open', (
      tester,
    ) async {
      // Arrange
      await pump(
        tester,
        state: _ready(_order(place: const PickedUp())),
        config: _withBranch,
        mapOpens: false,
      );
      await settle(tester);

      // Act
      await tester.tap(find.text(_map));
      await tester.pump();

      // Assert
      verify(() => launcher.openWebPage('https://maps.app.goo.gl/x')).called(1);
      expect(find.text(_mapFailed), findsOneWidget);
    });

    testWidgets('should show no snackbar when the map opens', (tester) async {
      // Arrange
      await pump(
        tester,
        state: _ready(_order(place: const PickedUp())),
        config: _withBranch,
      );
      await settle(tester);

      // Act
      await tester.tap(find.text(_map));
      await tester.pump();

      // Assert
      verify(() => launcher.openWebPage(any())).called(1);
      expect(find.text(_mapFailed), findsNothing);
    });
  });

  group('small screen', () {
    Future<void> pumpSmall(WidgetTester tester) async {
      await pump(
        tester,
        state: _ready(_order()),
        size: const Size(360, 640),
        textScale: 1.3,
      );
      await settle(tester);
    }

    testWidgets('should keep the whole stamp on the screen when the font is '
        '130 % on 360 x 640', (tester) async {
      // Arrange + Act
      await pumpSmall(tester);

      // Assert: room for the 130 % frame of the motion on every side.
      final view = tester.getRect(find.byType(SingleChildScrollView));
      final stamp = tester
          .getRect(find.byType(HikaStamp))
          .inflate(HikaStamp.placedSize * 0.15);
      expect(view.intersect(stamp), stamp);
    });

    testWidgets('should scroll to track and tap it when the font is 130 % on '
        '360 x 640', (tester) async {
      // Arrange
      await pumpSmall(tester);

      // Act
      await tester.scrollUntilVisible(find.text(_track), 100);
      await tester.tap(find.text(_track));

      // Assert
      expect(tracked, 1);
    });

    testWidgets('should scroll to home and tap it when the font is 130 % on '
        '360 x 640', (tester) async {
      // Arrange
      await pumpSmall(tester);

      // Act
      await tester.scrollUntilVisible(find.text(_home), 100);
      await tester.tap(find.text(_home));

      // Assert
      expect(wentHome, 1);
    });
  });

  group('transfer', () {
    const receipt = 'تم استلام الإيصال';
    const review = 'نراجع الدفع خلال 10 دقائق عادة وسيصلك إشعار عند التأكيد';
    const afterPayment = 'بعد تأكيد الدفع';
    final nbsp = String.fromCharCode(0xA0);
    final slot = BookedFor(
      from: DateTime(2026, 12, 23, 22),
      to: DateTime(2026, 12, 23, 22, 30),
    );

    late List<String> calledBack;

    setUp(() => calledBack = []);

    /// Records every haptic the page asks for.
    List<String> recordHaptics(WidgetTester tester) {
      final haptics = <String>[];
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          haptics.add(call.arguments as String);
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      return haptics;
    }

    HikaStamp stamp(WidgetTester tester) =>
        tester.widget<HikaStamp>(find.byType(HikaStamp));

    for (final (name, place, time, timeText) in [
      ('a delivery is asap', _delivered, null, afterPayment),
      ('a delivery is booked', _delivered, slot, '10:00 \u2013 10:30$nbspم'),
      ('a pickup is asap', const PickedUp(), null, afterPayment),
      (
        'a pickup is booked',
        const PickedUp(),
        slot,
        '10:00 \u2013 10:30$nbspم',
      ),
    ]) {
      testWidgets(
        'should show the blue stamp, the title, the line and the time '
        'when $name',
        (tester) async {
          // Arrange
          await pump(
            tester,
            state: _ready(_transfer(place: place, time: time)),
            onStillWaiting: calledBack.add,
          );

          // Act
          await settle(tester);

          // Assert
          expect(stamp(tester).waiting, isTrue);
          expect(find.text('#1024'), findsOneWidget);
          expect(shown(tester, find.text(receipt)), 1);
          expect(find.text(review), findsOneWidget);
          expect(find.text(timeText), findsOneWidget);
          expect(find.text('قيد المراجعة'), findsOneWidget);
          expect(calledBack, isEmpty);
        },
      );
    }

    testWidgets(
      'should show the cash page when the order was changed to cash',
      (tester) async {
        // Arrange
        await pump(
          tester,
          state: _ready(_order()),
          onStillWaiting: calledBack.add,
        );

        // Act
        await settle(tester);

        // Assert
        expect(stamp(tester).waiting, isFalse);
        expect(find.text(_title), findsOneWidget);
        expect(find.text('الدفع نقدا'), findsOneWidget);
        expect(find.text(receipt), findsNothing);
        expect(find.text('قيد المراجعة'), findsNothing);
        expect(calledBack, isEmpty);
      },
    );

    testWidgets('should call back once with no stamp and no vibration when the '
        'order still waits', (tester) async {
      // Arrange
      final haptics = recordHaptics(tester);

      // Act
      await pump(
        tester,
        state: _ready(_transfer(status: OrderStatus.awaitingReceipt)),
        onStillWaiting: calledBack.add,
      );
      await tester.pump();
      await settle(tester);

      // Assert
      expect(calledBack, ['o1']);
      expect(find.byType(HikaStamp), findsNothing);
      expect(haptics, isEmpty);
      expect(shown(tester, find.text(_home)), 0);
    });

    testWidgets('should call back once when the order read later still waits', (
      tester,
    ) async {
      // Arrange
      final haptics = recordHaptics(tester);
      final changes = StreamController<OrderPlacedState>();
      addTearDown(changes.close);
      await pump(
        tester,
        changes: changes.stream,
        onStillWaiting: calledBack.add,
      );

      // Act
      changes.add(_ready(_transfer(status: OrderStatus.awaitingReceipt)));
      await tester.pump();
      await settle(tester);

      // Assert
      expect(calledBack, ['o1']);
      expect(find.byType(HikaStamp), findsNothing);
      expect(haptics, isEmpty);
    });

    testWidgets('should not start the stamp with the number before the order '
        'is read', (tester) async {
      // Arrange + Act
      await pump(tester, onStillWaiting: calledBack.add);
      await settle(tester);

      // Assert
      expect(find.byType(HikaStamp), findsNothing);
      expect(calledBack, isEmpty);
    });

    testWidgets('should start the stamp when the order read later was sent', (
      tester,
    ) async {
      // Arrange
      final changes = StreamController<OrderPlacedState>();
      addTearDown(changes.close);
      await pump(
        tester,
        changes: changes.stream,
        onStillWaiting: calledBack.add,
      );

      // Act
      changes.add(_ready(_transfer()));
      await tester.pump();

      // Assert
      expect(stamp(tester).waiting, isTrue);
      expect(calledBack, isEmpty);
    });

    testWidgets('should show the box and the buttons at once with no stamp '
        'when the order failed', (tester) async {
      // Arrange + Act
      await pump(tester, state: _failed, onStillWaiting: calledBack.add);
      await tester.pump(_fade);

      // Assert
      expect(find.byType(HikaStamp), findsNothing);
      expect(shown(tester, find.text(_loadFailed)), 1);
      expect(shown(tester, find.text(_home)), 1);
    });
  });

  group('notifications sheet', () {
    const wait = Duration(seconds: 1);
    const almost = Duration(milliseconds: 999);
    const reducedStampEnd = Duration(milliseconds: 600);
    const pushTitle = 'إشعارات بكل خطوة في طلبك';
    const pushTitleTransfer = 'إشعار فوري عند تأكيد الدفع';
    const pushLine = 'تصلك الإشعارات عند تأكيد الطلب وخروجه للتوصيل';
    const pushLinePickup = 'تصلك الإشعارات عند تأكيد الطلب وتجهيزه';
    const allow = 'تفعيل الإشعارات';
    const later = 'ليس الآن';
    const pushFailed = 'تعذر تفعيل الإشعارات';

    final sheet = find.byType(BottomSheet);

    late FakePushPhone phone;
    late StreamController<OrderPlacedState> changes;

    setUp(() {
      phone = FakePushPhone();
      changes = StreamController<OrderPlacedState>.broadcast();
      addTearDown(changes.close);
    });

    /// [pump] with a real [PushPromptBloc] on [phone].
    Future<void> pumpAsking(
      WidgetTester tester, {
      required OrderPlacedState state,
      bool reducedMotion = false,
      ValueChanged<String>? onStillWaiting,
    }) async {
      final pushPrompt = phone.bloc();
      // Not awaited: the pumped clock is gone by then.
      addTearDown(() => unawaited(pushPrompt.close()));
      await pump(
        tester,
        state: state,
        changes: changes.stream,
        reducedMotion: reducedMotion,
        onStillWaiting: onStillWaiting,
        pushPrompt: pushPrompt,
      );
    }

    /// The bloc of the order says [state].
    Future<void> change(WidgetTester tester, OrderPlacedState state) async {
      changes.add(state);
      await tester.pump();
    }

    /// The sheet, opened over a cash order.
    Future<void> openSheet(WidgetTester tester) async {
      await pumpAsking(tester, state: _ready(_order()));
      await tester.pump(_stampEnd);
      await tester.pump(wait);
      await tester.pumpAndSettle();
      expect(sheet, findsOneWidget);
    }

    /// Another page over this one.
    NavigatorState coverPage(WidgetTester tester) {
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      unawaited(
        navigator.push(
          MaterialPageRoute<void>(builder: (_) => const Scaffold()),
        ),
      );
      return navigator;
    }

    for (final (name, order, reducedMotion, stampEnd, text) in [
      ('the order is a cash delivery', _order(), false, _stampEnd, pushLine),
      (
        'the order is a cash pickup',
        _order(place: const PickedUp()),
        false,
        _stampEnd,
        pushLinePickup,
      ),
      (
        'the stamp is blue',
        _transfer(status: OrderStatus.underReview),
        false,
        _stampEnd,
        pushTitleTransfer,
      ),
      ('motion is reduced', _order(), true, reducedStampEnd, pushLine),
    ]) {
      testWidgets('should not open the sheet before the second is over when '
          '$name', (tester) async {
        // Arrange
        await pumpAsking(
          tester,
          state: _ready(order),
          reducedMotion: reducedMotion,
        );
        await tester.pump(stampEnd);

        // Act
        await tester.pump(almost);
        await tester.pump();

        // Assert
        expect(sheet, findsNothing);
        expect(phone.loads, 0);
      });

      testWidgets('should open its sheet when the second after the stamp is '
          'over and $name', (tester) async {
        // Arrange
        await pumpAsking(
          tester,
          state: _ready(order),
          reducedMotion: reducedMotion,
        );
        await tester.pump(stampEnd);

        // Act
        await tester.pump(wait);
        await tester.pumpAndSettle();

        // Assert
        expect(sheet, findsOneWidget);
        expect(find.text(text), findsOneWidget);
        expect(phone.kept, const PushPrompt(times: 1, lastOrderId: 'o1'));
      });
    }

    testWidgets('should not open the sheet before the second is over when '
        'the order comes after the stamp', (tester) async {
      // Arrange
      await pumpAsking(tester, state: _loading);
      await tester.pump(_stampEnd);
      await tester.pump(const Duration(seconds: 5));
      await change(tester, _ready(_order()));

      // Act
      await tester.pump(almost);
      await tester.pump();

      // Assert
      expect(sheet, findsNothing);
    });

    testWidgets('should open the sheet one second after the order when it '
        'comes after the stamp', (tester) async {
      // Arrange
      await pumpAsking(tester, state: _loading);
      await tester.pump(_stampEnd);
      await tester.pump(const Duration(seconds: 5));
      await change(tester, _ready(_order()));

      // Act
      await tester.pump(wait);
      await tester.pumpAndSettle();

      // Assert
      expect(sheet, findsOneWidget);
    });

    for (final (name, state) in [('failed', _failed), ('offline', _offline)]) {
      testWidgets('should open and count nothing when the order is $name', (
        tester,
      ) async {
        // Arrange
        await pumpAsking(tester, state: state);
        await tester.pump(_stampEnd);

        // Act
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();

        // Assert
        expect(sheet, findsNothing);
        expect(phone.loads, 0);
        expect(phone.kept, isNull);
      });

      testWidgets('should open the sheet one second after the order when it '
          'was $name and comes on a retry', (tester) async {
        // Arrange
        await pumpAsking(tester, state: state);
        await tester.pump(_stampEnd);
        await tester.pump(const Duration(seconds: 5));
        await change(tester, _loading);
        await change(tester, _ready(_order()));

        // Act
        await tester.pump(wait);
        await tester.pumpAndSettle();

        // Assert
        expect(sheet, findsOneWidget);
      });
    }

    for (final status in OrderStatus.values) {
      final opens = switch (status) {
        OrderStatus.underReview ||
        OrderStatus.received ||
        OrderStatus.preparing ||
        OrderStatus.onTheWay ||
        OrderStatus.ready => true,
        OrderStatus.awaitingReceipt ||
        OrderStatus.receiptRejected ||
        OrderStatus.delivered ||
        OrderStatus.cancelled => false,
      };
      testWidgets('should ${opens ? 'open the' : 'open and count no'} sheet '
          'when the order is ${status.name}', (tester) async {
        // Arrange
        await pumpAsking(tester, state: _ready(_transfer(status: status)));
        await tester.pump(_stampEnd);

        // Act
        await tester.pump(wait);
        await tester.pumpAndSettle();

        // Assert
        expect(sheet, opens ? findsOneWidget : findsNothing);
        expect(phone.kept, opens ? isNotNull : isNull);
      });
    }

    testWidgets('should open no sheet when the page gives way to the transfer '
        'page', (tester) async {
      // Arrange
      await pumpAsking(
        tester,
        state: _ready(_transfer(status: OrderStatus.awaitingReceipt)),
        onStillWaiting: (_) {},
      );

      // Act
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Assert
      expect(sheet, findsNothing);
      expect(phone.loads, 0);
    });

    testWidgets('should open no sheet when the order is cancelled inside the '
        'second', (tester) async {
      // Arrange
      await pumpAsking(tester, state: _ready(_order()));
      await tester.pump(_stampEnd);
      await change(tester, _ready(_order(status: OrderStatus.cancelled)));

      // Act
      await tester.pump(wait);
      await tester.pumpAndSettle();

      // Assert
      expect(sheet, findsNothing);
      expect(phone.loads, 0);
    });

    testWidgets('should not start the second again when the order changes '
        'inside it', (tester) async {
      // Arrange
      await pumpAsking(tester, state: _ready(_order()));
      await tester.pump(_stampEnd);
      await tester.pump(const Duration(milliseconds: 600));
      await change(tester, _ready(_order(status: OrderStatus.preparing)));

      // Act
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      // Assert
      expect(sheet, findsOneWidget);
    });

    testWidgets('should not open the sheet again when the order changes after '
        'it was closed', (tester) async {
      // Arrange
      await openSheet(tester);
      await tester.tap(find.text(later));
      await tester.pumpAndSettle();

      // Act
      await change(tester, _ready(_order(status: OrderStatus.preparing)));
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Assert
      expect(sheet, findsNothing);
      expect(phone.loads, 1);
    });

    testWidgets('should open and count nothing when another page is over it '
        'as the second ends', (tester) async {
      // Arrange
      await pumpAsking(tester, state: _ready(_order()));
      await tester.pump(_stampEnd);
      coverPage(tester);

      // Act
      await tester.pump(wait);
      await tester.pumpAndSettle();

      // Assert
      expect(sheet, findsNothing);
      expect(phone.loads, 0);
    });

    testWidgets('should not open the sheet later when the page over it is '
        'closed after the second', (tester) async {
      // Arrange
      await pumpAsking(tester, state: _ready(_order()));
      await tester.pump(_stampEnd);
      final navigator = coverPage(tester);
      await tester.pump(wait);
      await tester.pumpAndSettle();

      // Act
      navigator.pop();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Assert
      expect(sheet, findsNothing);
      expect(phone.loads, 0);
    });

    testWidgets('should open no sheet when another page came over it before '
        'the phone answered', (tester) async {
      // Arrange
      final status = Completer<ApiResult<NotificationPermission>>();
      phone.onStatus = () => status.future;
      await pumpAsking(tester, state: _ready(_order()));
      await tester.pump(_stampEnd);
      await tester.pump(wait);
      coverPage(tester);
      await tester.pumpAndSettle();

      // Act
      status.complete(const ApiSuccess(NotificationPermission.notAsked));
      await tester.pumpAndSettle();

      // Assert
      expect(sheet, findsNothing);
    });

    testWidgets('should ask nothing when the page is gone inside the second', (
      tester,
    ) async {
      // Arrange
      await pumpAsking(tester, state: _ready(_order()));
      await tester.pump(_stampEnd);

      // Act: a timer left behind fails the test too.
      await tester.pumpWidget(const SizedBox());
      await tester.pump(wait);

      // Assert
      expect(phone.loads, 0);
    });

    testWidgets('should show the sheet on the return when the app was in the '
        'background as the second ended', (tester) async {
      // Arrange
      await pumpAsking(tester, state: _ready(_order()));
      await tester.pump(_stampEnd);
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump(const Duration(seconds: 5));

      // Act
      for (final state in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();

      // Assert
      expect(sheet, findsOneWidget);
      expect(find.text(pushTitle), findsOneWidget);
    });

    testWidgets('should close the sheet and say so when the notifications '
        'could not be turned on', (tester) async {
      // Arrange
      phone.answer = const ApiFailure(ServerFailure());
      await openSheet(tester);
      expect(find.text(pushFailed), findsNothing);

      // Act
      await tester.tap(find.text(allow));
      await tester.pumpAndSettle();

      // Assert
      expect(sheet, findsNothing);
      expect(find.text(pushFailed), findsOneWidget);
    });

    for (final (name, button) in [
      ('the system dialog was answered', allow),
      ('«ليس الآن» is tapped', later),
    ]) {
      testWidgets('should close the sheet with no message when $name', (
        tester,
      ) async {
        // Arrange
        await openSheet(tester);

        // Act
        await tester.tap(find.text(button));
        await tester.pumpAndSettle();

        // Assert
        expect(sheet, findsNothing);
        expect(find.byType(SnackBar), findsNothing);
      });
    }

    testWidgets('should track the order when the button is tapped after the '
        'sheet was closed', (tester) async {
      // Arrange
      await openSheet(tester);
      await tester.tap(find.text(later));
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.text(_track));

      // Assert
      expect(tracked, 1);
    });
  });
}
