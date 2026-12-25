import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/launcher/url_launcher_service.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/widgets/hika_spinner.dart';
import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_options.dart';
import 'package:hika_app/features/checkout/domain/usecases/get_checkout_options.dart';
import 'package:hika_app/features/connectivity/presentation/bloc/connectivity_bloc.dart';
import 'package:hika_app/features/orders/domain/entities/order.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';
import 'package:hika_app/features/orders/domain/entities/receipt.dart';
import 'package:hika_app/features/orders/presentation/bloc/transfer_action_bloc.dart';
import 'package:hika_app/features/orders/presentation/bloc/waiting_transfer_bloc.dart';
import 'package:hika_app/features/orders/presentation/pages/transfer_page.dart';
import 'package:hika_app/features/orders/presentation/widgets/hold_over_view.dart';
import 'package:hika_app/features/orders/presentation/widgets/receipt_part.dart';
import 'package:hika_app/features/orders/presentation/widgets/transfer_account_part.dart';
import 'package:hika_app/features/orders/presentation/widgets/transfer_footer.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/mock_app_config_bloc.dart';
import '../../../../helpers/mock_cart_bloc.dart';

class _MockWaitingTransferBloc
    extends MockBloc<WaitingTransferEvent, WaitingTransferState>
    implements WaitingTransferBloc {}

class _MockTransferActionBloc
    extends MockBloc<TransferActionEvent, TransferActionState>
    implements TransferActionBloc {}

class _MockConnectivityBloc
    extends MockBloc<ConnectivityEvent, ConnectivityState>
    implements ConnectivityBloc {}

class _MockUrlLauncherService extends Mock implements UrlLauncherService {}

class _MockGetCheckoutOptions extends Mock implements GetCheckoutOptions {}

const _uid = 'uid-1';
const _orderId = 'order-1';

const _vodafoneTitle = 'الدفع عبر Vodafone Cash';
const _instapayTitle = 'الدفع عبر InstaPay';
const _order = 'طلب #1024';
const _step1 = 'التحويل';
const _step2 = 'صورة الإيصال';
const _wallet = 'رقم المحفظة';
const _instapayAddress = 'hika@instapay';
const _openInstapay = 'فتح InstaPay';
const _upload = 'رفع صورة الإيصال';
const _gallery = 'من المعرض';
const _camera = 'الكاميرا';
const _uploading = 'جار الرفع';
const _uploaded = 'تم رفع الصورة';
const _change = 'تغيير الصورة';
const _failed = 'لم يكتمل الرفع وقد يكون الاتصال ضعيفا';
const _bad = 'تعذر فتح هذه الصورة';
const _other = 'اختيار صورة أخرى';
const _denied = 'الوصول إلى الكاميرا غير مسموح';
const _settings = 'فتح الإعدادات';
const _senderNumber = 'الرقم المحول منه';
const _senderName = 'اسم المحول أو عنوانه';
const _optional = 'اختياري';
const _useMine = 'استخدام رقمي';
const _senderMissing = 'اكتب الرقم المحول منه';
const _senderInvalid = 'اكتب رقم موبايل صحيح';
const _changeMethod = 'تغيير طريقة الدفع';
const _send = 'إرسال الإيصال';
const _sending = 'جار إرسال الإيصال';
const _first = 'يرجى رفع صورة الإيصال أولا';
const _extended = 'جار رفع الإيصال ويبقى الطلب محجوزا حتى ينتهي الرفع';
const _continue = 'متابعة الدفع';
const _home = 'العودة إلى الرئيسية';
const _holdOver = 'انتهت مدة الحجز';
const _returned = 'ألغي الطلب لعدم وصول صورة الإيصال وأعيدت الأصناف إلى السلة';
const _cartBusy = 'ألغي الطلب لعدم وصول صورة الإيصال والسلة فيها أصناف أخرى';
const _backToCart = 'العودة إلى السلة';
const _add = 'إضافة الأصناف إلى السلة';
const _call = 'الاتصال بالمطعم';
const _retry = 'إعادة المحاولة';
const _loadFailed = 'تعذر تحميل الطلب';
const _offline = 'لا يوجد اتصال بالإنترنت';
const _sendFailed = 'تعذر إرسال الإيصال';
const _instapayFailed = 'تعذر فتح InstaPay';
const _settingsFailed = 'تعذر فتح الإعدادات';
const _callFailed = 'تعذر فتح الاتصال';
const _cameraFailed = 'تعذر فتح الكاميرا';
const _galleryFailed = 'تعذر فتح المعرض';
const _cartFailed = 'تعذر تحديث السلة';
const _methodOff = 'الدفع عبر Vodafone Cash غير متاح الآن';
const _homePage = 'الصفحة الرئيسية';

/// The time the page reads.
final _now = DateTime(2026, 12, 24, 21, 35);

/// 30 minutes left: blue, no countdown.
final _holdUntil = DateTime(2026, 12, 24, 22, 5);

const _picture = ReceiptPicture(
  path: 'missing/receipt.png',
  type: ReceiptType.png,
);
const _file = 'receipt-1.png';

const _vodafoneAccount = VodafoneCashAccount(
  number: '01012345678',
  name: 'هيكا',
);
const _instapayAccount = InstapayAccount(
  address: _instapayAddress,
  name: 'هيكا',
  link: 'https://ipn.eg/hika',
);

TransferPayment _payment({
  PaymentMethod method = PaymentMethod.vodafoneCash,
  TransferAccount account = _vodafoneAccount,
  DateTime? holdUntil,
  bool isHoldExtended = false,
}) => TransferPayment(
  method: method,
  account: account,
  holdUntil: holdUntil ?? _holdUntil,
  reviewMinutes: 10,
  isHoldExtended: isHoldExtended,
  uploadFile: null,
  isReceiptSent: false,
);

final _line = ItemLine(itemId: 'i1', name: 'صنف', qty: 1, unitPrice: 403);

Order _orderWith({
  OrderPayment? payment,
  OrderStatus status = OrderStatus.awaitingReceipt,
  CancelledBy? cancelledBy,
}) => Order(
  id: _orderId,
  number: 1024,
  status: status,
  createdAt: DateTime(2026, 12, 24, 21, 5),
  place: const PickedUp(),
  time: null,
  lines: [_line],
  promoCode: 'HIKA10',
  total: 403,
  deliveryFee: null,
  points: null,
  payment: payment ?? _payment(),
  cancelledBy: cancelledBy,
);

/// The order of the page waits, with [receipt].
WaitingTransferState _waiting({
  ReceiptState receipt = const ReceiptEmpty(),
  OrderPayment? payment,
  String sender = '',
  ReceiptNotice? notice,
}) => WaitingTransferState(
  uid: _uid,
  orderId: _orderId,
  order: _orderWith(payment: payment),
  load: TransferLoad.ready,
  receipt: receipt,
  sender: sender,
  notice: notice,
);

WaitingTransferState _holdOverState(HoldOverItems items) =>
    WaitingTransferState(
      uid: _uid,
      orderId: _orderId,
      order: _orderWith(
        status: OrderStatus.cancelled,
        cancelledBy: CancelledBy.hold,
      ),
      load: TransferLoad.ready,
      end: TransferHoldOver(
        _orderWith(
          status: OrderStatus.cancelled,
          cancelledBy: CancelledBy.hold,
        ),
        items,
      ),
    );

const _uploadedReceipt = ReceiptUploaded(_picture, _file);

const _senderInvalidRefusal = TransferActionRefused(
  TransferActionKind.submit,
  TransferActionRefusal.senderInvalid,
  1,
);

const _withPhone = AppConfigLoaded(
  AppConfig(
    minSupportedVersion: '1.0.0',
    latestVersion: '1.0.0',
    isUnderMaintenance: false,
    restaurantPhone: '01000000000',
  ),
);

const _submitted = TransferSubmitted(
  orderId: _orderId,
  method: PaymentMethod.vodafoneCash,
  file: _file,
  sender: '01112345678',
);

void main() {
  late _MockWaitingTransferBloc transfer;
  late StreamController<WaitingTransferState> transferStates;
  late _MockTransferActionBloc action;
  late StreamController<TransferActionState> actionStates;
  late _MockConnectivityBloc connectivity;
  late StreamController<ConnectivityState> connectionStates;
  late MockCartBloc cart;
  late StreamController<CartState> cartStates;
  late _MockUrlLauncherService launcher;
  late _MockGetCheckoutOptions getOptions;
  late GlobalKey<NavigatorState> navigatorKey;
  late List<String> settled;
  late int wentHome;
  late int wentToCart;

  setUpAll(() {
    registerFallbackValue(const TransferAnswered());
    registerFallbackValue(const TransferActionOnlineChanged(true));
  });

  setUp(() {
    transferStates = StreamController<WaitingTransferState>();
    actionStates = StreamController<TransferActionState>();
    connectionStates = StreamController<ConnectivityState>();
    cartStates = StreamController<CartState>();
    action = _MockTransferActionBloc();
    whenListen(
      action,
      actionStates.stream,
      initialState: const TransferActionIdle(),
    );
    connectivity = _MockConnectivityBloc();
    whenListen(
      connectivity,
      connectionStates.stream,
      initialState: const ConnectivityOnline(),
    );
    cart = mockCartBloc(changes: cartStates.stream);
    launcher = _MockUrlLauncherService();
    when(() => launcher.openWebPage(any()))
        .thenAnswer((_) async => const ApiSuccess(null));
    when(() => launcher.openAppSettings())
        .thenAnswer((_) async => const ApiSuccess(null));
    when(() => launcher.dial(any()))
        .thenAnswer((_) async => const ApiSuccess(null));
    getOptions = _MockGetCheckoutOptions();
    when(
      () => getOptions((
        method: CheckoutMethod.pickup,
        areaId: null,
        fresh: false,
      )),
    ).thenAnswer(
      (_) async => ApiSuccess(
        CheckoutOptions(
          place: PlaceState.ok,
          asap: const AsapOk(minutes: 30, transfer: true),
          days: const [],
          transfers: const [PaymentMethod.vodafoneCash, PaymentMethod.instapay],
        ),
      ),
    );
    navigatorKey = GlobalKey<NavigatorState>();
    settled = [];
    wentHome = 0;
    wentToCart = 0;
  });

  tearDown(() {
    unawaited(transferStates.close());
    unawaited(actionStates.close());
    unawaited(connectionStates.close());
    unawaited(cartStates.close());
  });

  /// Pushes the page over a home page, with the bloc of the app in
  /// [state]. The first frames are pumped, not settled: a spinner never
  /// settles.
  Future<void> pump(
    WidgetTester tester, {
    WaitingTransferState? state,
    String? accountPhone = '01112345678',
    AppConfigState config = _withPhone,
    DateTime? now,
    Size size = const Size(360, 800),
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    transfer = _MockWaitingTransferBloc();
    whenListen(
      transfer,
      transferStates.stream,
      initialState: state ?? _waiting(),
    );
    final appConfig = mockAppConfigBloc(initial: config);
    final time = now ?? _now;

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<WaitingTransferBloc>.value(value: transfer),
          BlocProvider<TransferActionBloc>.value(value: action),
          BlocProvider<ConnectivityBloc>.value(value: connectivity),
          BlocProvider<AppConfigBloc>.value(value: appConfig),
          BlocProvider<CartBloc>.value(value: cart),
        ],
        child: MaterialApp(
          navigatorKey: navigatorKey,
          theme: HikaTheme.light(),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: Center(child: Text(_homePage))),
        ),
      ),
    );
    unawaited(
      navigatorKey.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => TransferPage(
            orderId: _orderId,
            accountPhone: accountPhone,
            launcher: launcher,
            getOptions: getOptions,
            onSettled: settled.add,
            onHome: () => wentHome++,
            onCart: () => wentToCart++,
            clock: () => time,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  /// The bloc of the app moves to [state].
  Future<void> emit(WidgetTester tester, WaitingTransferState state) async {
    transferStates.add(state);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> emitAction(
    WidgetTester tester,
    TransferActionState state,
  ) async {
    actionStates.add(state);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  /// Scrolls the page until [finder] is on the screen.
  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
  }

  Future<void> typeSender(WidgetTester tester, String text) async {
    final field = find.byType(EditableText);
    await scrollTo(tester, field);
    await tester.enterText(field, text);
    await tester.pump();
  }

  /// Taps «إرسال الإيصال».
  Future<void> tapSend(WidgetTester tester) async {
    await tester.tap(find.text(_send));
    await tester.pump();
  }

  /// [finder] is drawn whole above the footer, which sits on the keyboard.
  void expectAboveFooter(WidgetTester tester, Finder finder) {
    expect(finder.hitTestable(), findsOneWidget);
    expect(
      tester.getRect(finder).bottom,
      lessThanOrEqualTo(tester.getRect(find.byType(TransferFooter)).top),
    );
  }

  bool senderHasFocus(WidgetTester tester) =>
      tester.widget<EditableText>(find.byType(EditableText)).focusNode.hasFocus;

  /// Presses system back.
  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  group('TransferPage', () {
    group('design variants', () {
      testWidgets(
        'should show the title, the strip, both steps and the button off when the box is empty',
        (tester) async {
          // Act
          await pump(tester);

          // Assert
          expect(find.text(_vodafoneTitle), findsOneWidget);
          expect(find.text(_order), findsOneWidget);
          expect(find.text(_step1), findsOneWidget);
          expect(find.text(_wallet), findsOneWidget);
          expect(find.text(_step2), findsOneWidget);
          expect(find.text(_upload), findsOneWidget);
          expect(find.text(_gallery), findsOneWidget);
          expect(find.text(_camera), findsOneWidget);
          expect(find.text(_first), findsOneWidget);
          await scrollTo(tester, find.text(_changeMethod));
          expect(find.text(_senderNumber), findsWidgets);
          expect(find.text(_useMine), findsOneWidget);
        },
      );

      testWidgets('should show the upload with its percent when uploading', (
        tester,
      ) async {
        await pump(
          tester,
          state: _waiting(receipt: const ReceiptUploading(_picture, 0.4)),
        );

        await scrollTo(tester, find.text(_uploading));

        expect(find.text(_uploading).hitTestable(), findsOneWidget);
        expect(find.text('40%'), findsOneWidget);
      });

      testWidgets(
        'should show the uploaded picture and the button on when uploaded',
        (tester) async {
          await pump(tester, state: _waiting(receipt: _uploadedReceipt));

          await scrollTo(tester, find.text(_change));

          expect(find.text(_uploaded).hitTestable(), findsOneWidget);
          expect(find.text(_first), findsNothing);
        },
      );

      testWidgets('should show the failed upload with its retry when failed', (
        tester,
      ) async {
        await pump(
          tester,
          state: _waiting(receipt: const ReceiptFailed(_picture)),
        );

        await scrollTo(tester, find.text(_failed));

        expect(find.text(_failed).hitTestable(), findsOneWidget);
        expect(find.text(_retry), findsOneWidget);
      });

      testWidgets('should show the bad file with another choice when badfile', (
        tester,
      ) async {
        await pump(
          tester,
          state: _waiting(
            receipt: const ReceiptEmpty(problem: ReceiptProblem.badFile),
          ),
        );

        await scrollTo(tester, find.text(_other));

        expect(find.text(_bad).hitTestable(), findsOneWidget);
      });

      testWidgets('should show the settings button when the camera is denied', (
        tester,
      ) async {
        await pump(
          tester,
          state: _waiting(
            receipt: const ReceiptEmpty(problem: ReceiptProblem.cameraDenied),
          ),
        );

        await scrollTo(tester, find.text(_settings));

        expect(find.text(_denied).hitTestable(), findsOneWidget);
        expect(find.text(_gallery), findsOneWidget);
      });

      testWidgets('should show the countdown when the hold is about to end', (
        tester,
      ) async {
        await pump(
          tester,
          state: _waiting(
            payment: _payment(
              holdUntil: _now.add(const Duration(minutes: 4, seconds: 12)),
            ),
          ),
        );

        expect(find.text('04:12'), findsOneWidget);
      });

      testWidgets(
        'should show the extended line when the picture uploads in an extended hold',
        (tester) async {
          await pump(
            tester,
            state: _waiting(
              payment: _payment(isHoldExtended: true),
              receipt: const ReceiptUploading(_picture, 0.4),
            ),
          );

          expect(find.text(_extended), findsOneWidget);
          expect(find.text(_order), findsNothing);
        },
      );

      testWidgets(
        'should show the spinner and no change link when the receipt is sent',
        (tester) async {
          await pump(tester, state: _waiting(receipt: _uploadedReceipt));

          await emitAction(
            tester,
            const TransferActionWorking(TransferActionKind.submit),
          );

          expect(find.text(_sending), findsWidgets);
          expect(find.text(_changeMethod), findsNothing);
          await scrollTo(tester, find.text(_senderNumber).first);
          expect(find.text(_change), findsOneWidget);
        },
      );

      testWidgets('should show the InstaPay account with its link and name', (
        tester,
      ) async {
        await pump(
          tester,
          state: _waiting(
            payment: _payment(
              method: PaymentMethod.instapay,
              account: _instapayAccount,
            ),
          ),
        );

        expect(find.text(_instapayTitle), findsOneWidget);
        expect(find.text(_instapayAddress), findsOneWidget);
        expect(find.text(_openInstapay), findsOneWidget);
        await scrollTo(tester, find.text(_changeMethod));
        expect(find.text(_senderName), findsWidgets);
        expect(
          find.textContaining(_optional, findRichText: true),
          findsWidgets,
        );
      });

      testWidgets(
        'should have no InstaPay button when the account has no link',
        (tester) async {
          await pump(
            tester,
            state: _waiting(
              payment: _payment(
                method: PaymentMethod.instapay,
                account: const InstapayAccount(
                  address: _instapayAddress,
                  name: 'هيكا',
                ),
              ),
            ),
          );

          expect(find.text(_instapayAddress), findsOneWidget);
          expect(find.text(_openInstapay), findsNothing);
        },
      );

      testWidgets('should open the back sheet when back is pressed', (
        tester,
      ) async {
        await pump(tester);

        await back(tester);

        expect(find.text(_continue), findsOneWidget);
        expect(find.text(_home), findsOneWidget);
      });

      testWidgets('should open the method sheet when the link is tapped', (
        tester,
      ) async {
        await pump(tester);
        await scrollTo(tester, find.text(_changeMethod));

        await tester.tap(find.text(_changeMethod));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.text('تأكيد التغيير'), findsOneWidget);
      });

      testWidgets('should show the items back in the cart when expired', (
        tester,
      ) async {
        await pump(tester, state: _holdOverState(HoldOverItems.returned));

        expect(find.text(_vodafoneTitle), findsOneWidget);
        expect(find.text(_holdOver), findsOneWidget);
        expect(find.text(_returned), findsOneWidget);
        expect(find.text(_backToCart), findsOneWidget);
        expect(find.text(_call), findsOneWidget);
        expect(find.text(_send), findsNothing);
      });

      testWidgets('should show the add button when expired with a busy cart', (
        tester,
      ) async {
        await pump(tester, state: _holdOverState(HoldOverItems.cartBusy));

        expect(find.text(_cartBusy), findsOneWidget);
        expect(find.text(_add), findsOneWidget);
        expect(find.text(_home), findsOneWidget);
      });
    });

    group('loading', () {
      testWidgets('should show the spinner while the order is read', (
        tester,
      ) async {
        await pump(
          tester,
          state: const WaitingTransferState(uid: _uid, orderId: _orderId),
        );

        expect(find.byType(HikaSpinner), findsOneWidget);
        expect(find.text(_send), findsNothing);
      });

      testWidgets(
        'should show the no connection box with no retry when offline',
        (tester) async {
          await pump(
            tester,
            state: const WaitingTransferState(
              uid: _uid,
              orderId: _orderId,
              load: TransferLoad.offline,
            ),
          );

          expect(find.text(_offline), findsOneWidget);
          expect(find.text(_retry), findsNothing);
        },
      );

      testWidgets('should read the order again when failed and retried', (
        tester,
      ) async {
        await pump(
          tester,
          state: const WaitingTransferState(
            uid: _uid,
            orderId: _orderId,
            load: TransferLoad.failed,
          ),
        );

        await tester.tap(find.text(_retry));
        await tester.pump();

        expect(find.text(_loadFailed), findsOneWidget);
        verify(() => transfer.add(const TransferFollowed(_orderId))).called(1);
      });

      testWidgets('should show the order once it comes', (tester) async {
        await pump(
          tester,
          state: const WaitingTransferState(uid: _uid, orderId: _orderId),
        );

        await emit(tester, _waiting());

        expect(find.byType(HikaSpinner), findsNothing);
        expect(find.text(_order), findsOneWidget);
      });
    });

    group('following', () {
      testWidgets('should follow the order when it is not followed', (
        tester,
      ) async {
        await pump(tester, state: const WaitingTransferState(uid: _uid));

        verify(() => transfer.add(const TransferFollowed(_orderId))).called(1);
      });

      testWidgets('should not follow again when the order is followed', (
        tester,
      ) async {
        await pump(tester);

        verifyNever(() => transfer.add(const TransferFollowed(_orderId)));
      });

      testWidgets('should say the page is shown, then gone when closed', (
        tester,
      ) async {
        await pump(tester);

        navigatorKey.currentState!.pop();
        await tester.pumpAndSettle();

        verifyInOrder([
          () => transfer.add(const TransferPageShown(true)),
          () => transfer.add(const TransferPageShown(false)),
        ]);
      });

      testWidgets('should tell the action bloc the connection and its change', (
        tester,
      ) async {
        await pump(tester);

        connectionStates.add(const ConnectivityOffline());
        await tester.pump();

        verifyInOrder([
          () => action.add(const TransferActionOnlineChanged(true)),
          () => action.add(const TransferActionOnlineChanged(false)),
        ]);
      });

      testWidgets('should show the kept sender when the page opens', (
        tester,
      ) async {
        await pump(tester, state: _waiting(sender: '01112345678'));

        await scrollTo(tester, find.byType(EditableText));

        expect(find.text('01112345678'), findsOneWidget);
      });
    });

    group('account', () {
      testWidgets('should stay when the account is lost', (tester) async {
        await pump(tester);

        await emit(tester, const WaitingTransferState());

        expect(wentHome, 0);
        expect(find.byType(TransferPage), findsOneWidget);
      });

      testWidgets(
        'should follow the order again when the same account is back',
        (tester) async {
          await pump(tester);
          await emit(tester, const WaitingTransferState());

          await emit(tester, const WaitingTransferState(uid: _uid));

          verify(() => transfer.add(const TransferFollowed(_orderId)))
              .called(1);
        },
      );

      testWidgets('should go home when another account comes', (tester) async {
        await pump(tester);
        await emit(tester, const WaitingTransferState());

        await emit(tester, const WaitingTransferState(uid: 'uid-2'));

        expect(wentHome, 1);
        verifyNever(() => transfer.add(const TransferFollowed(_orderId)));
      });
    });

    group('picture', () {
      testWidgets('should ask the gallery when its button is tapped', (
        tester,
      ) async {
        await pump(tester);
        await scrollTo(tester, find.text(_gallery));

        await tester.tap(find.text(_gallery));

        verify(
          () => transfer.add(const TransferPictureAsked(ReceiptSource.gallery)),
        ).called(1);
      });

      testWidgets('should ask the camera when its button is tapped', (
        tester,
      ) async {
        await pump(tester);
        await scrollTo(tester, find.text(_camera));

        await tester.tap(find.text(_camera));

        verify(
          () => transfer.add(const TransferPictureAsked(ReceiptSource.camera)),
        ).called(1);
      });

      testWidgets('should build only the receipt part again when the upload '
          'moves on', (tester) async {
        // Arrange
        await pump(
          tester,
          state: _waiting(receipt: const ReceiptUploading(_picture, 0.4)),
        );
        final footer = tester.widget(find.byType(TransferFooter));
        final account = tester.widget(find.byType(TransferAccountPart));

        // Act
        await emit(
          tester,
          _waiting(receipt: const ReceiptUploading(_picture, 0.7)),
        );

        // Assert
        expect(
          tester.widget<ReceiptPart>(find.byType(ReceiptPart)).receipt,
          const ReceiptUploading(_picture, 0.7),
        );
        expect(
          identical(tester.widget(find.byType(TransferFooter)), footer),
          isTrue,
        );
        expect(
          identical(tester.widget(find.byType(TransferAccountPart)), account),
          isTrue,
        );
      });

      testWidgets('should try the upload again when retry is tapped', (
        tester,
      ) async {
        await pump(
          tester,
          state: _waiting(receipt: const ReceiptFailed(_picture)),
        );
        await scrollTo(tester, find.text(_retry));

        await tester.tap(find.text(_retry));

        verify(() => transfer.add(const TransferUploadRetried())).called(1);
      });

      testWidgets(
        'should offer the gallery and the camera when the picture is changed',
        (tester) async {
          await pump(tester, state: _waiting(receipt: _uploadedReceipt));
          await scrollTo(tester, find.text(_change));

          await tester.tap(find.text(_change));
          await tester.pumpAndSettle();
          await tester.tap(find.text(_gallery));
          await tester.pumpAndSettle();

          verify(
            () =>
                transfer.add(const TransferPictureAsked(ReceiptSource.gallery)),
          ).called(1);
          expect(find.text(_camera), findsNothing);
        },
      );

      testWidgets(
        'should offer the gallery and the camera when another picture is chosen',
        (tester) async {
          await pump(
            tester,
            state: _waiting(
              receipt: const ReceiptEmpty(problem: ReceiptProblem.badFile),
            ),
          );
          await scrollTo(tester, find.text(_other));

          await tester.tap(find.text(_other));
          await tester.pumpAndSettle();
          await tester.tap(find.text(_camera));
          await tester.pumpAndSettle();

          verify(
            () =>
                transfer.add(const TransferPictureAsked(ReceiptSource.camera)),
          ).called(1);
        },
      );

      testWidgets('should ask nothing when the source sheet is closed', (
        tester,
      ) async {
        await pump(tester, state: _waiting(receipt: _uploadedReceipt));
        await scrollTo(tester, find.text(_change));
        await tester.tap(find.text(_change));
        await tester.pumpAndSettle();

        await back(tester);
        await tester.pumpAndSettle();

        verifyNever(
          () => transfer.add(const TransferPictureAsked(ReceiptSource.gallery)),
        );
        verifyNever(
          () => transfer.add(const TransferPictureAsked(ReceiptSource.camera)),
        );
        expect(find.text(_change), findsOneWidget);
      });

      for (final (kind, text) in [
        (ReceiptNoticeKind.badFile, _bad),
        (ReceiptNoticeKind.cameraDenied, _denied),
        (ReceiptNoticeKind.cameraFailed, _cameraFailed),
        (ReceiptNoticeKind.galleryFailed, _galleryFailed),
      ]) {
        testWidgets(
          'should say it in a snackbar when the notice is ${kind.name}',
          (tester) async {
            await pump(tester, state: _waiting(receipt: _uploadedReceipt));

            await emit(
              tester,
              _waiting(
                receipt: _uploadedReceipt,
                notice: ReceiptNotice(1, kind),
              ),
            );

            expect(
              find.descendant(
                of: find.byType(SnackBar),
                matching: find.text(text),
              ),
              findsOneWidget,
            );
          },
        );
      }

      testWidgets('should say it when the settings do not open', (
        tester,
      ) async {
        when(() => launcher.openAppSettings())
            .thenAnswer((_) async => const ApiFailure(LaunchFailure()));
        await pump(
          tester,
          state: _waiting(
            receipt: const ReceiptEmpty(problem: ReceiptProblem.cameraDenied),
          ),
        );
        await scrollTo(tester, find.text(_settings));

        await tester.tap(find.text(_settings));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.text(_settingsFailed), findsOneWidget);
      });
    });

    group('sender', () {
      testWidgets('should tell the bloc each change of the sender', (
        tester,
      ) async {
        await pump(tester);

        await typeSender(tester, '011');

        verify(() => transfer.add(const TransferSenderChanged('011')))
            .called(1);
      });

      testWidgets('should put the account phone in when use mine is tapped', (
        tester,
      ) async {
        await pump(tester);
        await scrollTo(tester, find.text(_useMine));

        await tester.tap(find.text(_useMine));
        await tester.pump();

        verify(() => transfer.add(const TransferSenderChanged('01112345678')))
            .called(1);
      });

      testWidgets('should have no use mine when the account phone is unknown', (
        tester,
      ) async {
        await pump(tester, accountPhone: null);
        await scrollTo(tester, find.text(_changeMethod));

        expect(find.text(_useMine), findsNothing);
      });
    });

    group('sending', () {
      testWidgets('should send the receipt with the typed sender', (
        tester,
      ) async {
        await pump(tester, state: _waiting(receipt: _uploadedReceipt));
        await typeSender(tester, '01112345678');

        await tapSend(tester);

        verify(() => action.add(_submitted)).called(1);
        expect(senderHasFocus(tester), isFalse);
      });

      testWidgets(
        'should open page 19 once, after the order changed, when sent',
        (tester) async {
          await pump(tester, state: _waiting(receipt: _uploadedReceipt));

          await emitAction(
            tester,
            const TransferActionWorking(TransferActionKind.submit),
          );
          await emitAction(
            tester,
            const TransferActionDone(TransferActionKind.submit, 1),
          );

          expect(settled, isEmpty);
          verify(() => transfer.add(const TransferAnswered())).called(1);
          expect(find.text(_sending), findsWidgets);

          await emit(
            tester,
            _waiting(receipt: _uploadedReceipt)
                .copyWith(end: const TransferSettled(_orderId)),
          );
          await emit(
            tester,
            _waiting(
              receipt: _uploadedReceipt,
            ).copyWith(end: const TransferSettled(_orderId), isPageShown: true),
          );

          expect(settled, [_orderId]);
        },
      );

      testWidgets('should go home when the order is cancelled', (tester) async {
        await pump(tester);

        await emit(
          tester,
          _waiting().copyWith(end: const TransferDropped(_orderId)),
        );

        expect(wentHome, 1);
      });

      testWidgets(
        'should show the error and focus the field when the sender is missing',
        (tester) async {
          await pump(tester, state: _waiting(receipt: _uploadedReceipt));
          await tapSend(tester);

          await emitAction(
            tester,
            const TransferActionRefused(
              TransferActionKind.submit,
              TransferActionRefusal.senderMissing,
              1,
            ),
          );

          expect(find.text(_senderMissing).hitTestable(), findsOneWidget);
          expect(senderHasFocus(tester), isTrue);
        },
      );

      testWidgets('should show the error when the number is not a mobile', (
        tester,
      ) async {
        await pump(tester, state: _waiting(receipt: _uploadedReceipt));

        await emitAction(
          tester,
          const TransferActionRefused(
            TransferActionKind.submit,
            TransferActionRefusal.senderInvalid,
            1,
          ),
        );

        expect(find.text(_senderInvalid), findsOneWidget);
        expect(senderHasFocus(tester), isTrue);
      });

      testWidgets(
        'should show the error above the footer when sent with the keyboard open',
        (tester) async {
          await pump(
            tester,
            state: _waiting(receipt: _uploadedReceipt),
            size: const Size(360, 640),
          );
          await typeSender(tester, '0123');
          tester.view.viewInsets = const FakeViewPadding(bottom: 300);
          addTearDown(tester.view.resetViewInsets);
          await tester.pump();
          await tapSend(tester);
          // The field lost the focus: the keyboard starts to close.
          tester.view.viewInsets = const FakeViewPadding(bottom: 150);
          await tester.pump();

          await emitAction(tester, _senderInvalidRefusal);
          // The field took the focus back: the keyboard opens again.
          for (final inset in [200.0, 300.0]) {
            tester.view.viewInsets = FakeViewPadding(bottom: inset);
            await tester.pump();
          }

          expectAboveFooter(tester, find.text(_senderInvalid));
        },
      );

      testWidgets(
        'should keep the error above the footer when the keyboard opens with '
        'the focus',
        (tester) async {
          await pump(
            tester,
            state: _waiting(receipt: _uploadedReceipt),
            size: const Size(360, 640),
          );
          await typeSender(tester, '0123');
          await tapSend(tester);
          await emitAction(tester, _senderInvalidRefusal);

          // The keyboard opens over a few frames, as on the phone.
          addTearDown(tester.view.resetViewInsets);
          for (final inset in [100.0, 200.0, 300.0]) {
            tester.view.viewInsets = FakeViewPadding(bottom: inset);
            await tester.pump();
          }

          expectAboveFooter(tester, find.text(_senderInvalid));
        },
      );

      testWidgets('should clear the error when the customer types', (
        tester,
      ) async {
        await pump(tester, state: _waiting(receipt: _uploadedReceipt));
        await emitAction(
          tester,
          const TransferActionRefused(
            TransferActionKind.submit,
            TransferActionRefusal.senderMissing,
            1,
          ),
        );

        await tester.enterText(find.byType(EditableText), '0');
        await tester.pump();

        expect(find.text(_senderMissing), findsNothing);
      });

      testWidgets('should focus the name field when the name is too long', (
        tester,
      ) async {
        await pump(
          tester,
          state: _waiting(
            receipt: _uploadedReceipt,
            payment: _payment(
              method: PaymentMethod.instapay,
              account: _instapayAccount,
            ),
          ),
        );

        await emitAction(
          tester,
          const TransferActionRefused(
            TransferActionKind.submit,
            TransferActionRefusal.senderTooLong,
            1,
          ),
        );

        expect(senderHasFocus(tester), isTrue);
        expect(find.byType(SnackBar), findsNothing);
      });

      testWidgets('should say the picture is missing to the bloc', (
        tester,
      ) async {
        await pump(tester, state: _waiting(receipt: _uploadedReceipt));

        await emitAction(
          tester,
          const TransferActionRefused(
            TransferActionKind.submit,
            TransferActionRefusal.pictureMissing,
            1,
          ),
        );

        verify(() => transfer.add(const TransferPictureMissing())).called(1);
        expect(find.byType(SnackBar), findsNothing);
      });

      testWidgets('should say the method is off when the server says so', (
        tester,
      ) async {
        await pump(tester, state: _waiting(receipt: _uploadedReceipt));

        await emitAction(
          tester,
          const TransferActionRefused(
            TransferActionKind.submit,
            TransferActionRefusal.methodOff,
            1,
          ),
        );

        expect(find.text(_methodOff), findsOneWidget);
      });

      testWidgets('should send again when the failed snackbar is retried', (
        tester,
      ) async {
        await pump(tester, state: _waiting(receipt: _uploadedReceipt));
        await typeSender(tester, '01112345678');
        await tapSend(tester);
        await emitAction(
          tester,
          const TransferActionRefused(
            TransferActionKind.submit,
            TransferActionRefusal.failed,
            1,
          ),
        );

        expect(find.text(_sendFailed), findsOneWidget);
        await tester.tap(find.text(_retry));
        await tester.pump();

        verify(() => action.add(_submitted)).called(2);
      });

      testWidgets(
        'should do nothing when the offline retry is tapped after the page closed',
        (tester) async {
          await pump(tester, state: _waiting(receipt: _uploadedReceipt));
          await typeSender(tester, '01112345678');
          await tapSend(tester);
          await emitAction(
            tester,
            const TransferActionRefused(
              TransferActionKind.submit,
              TransferActionRefusal.offline,
              1,
            ),
          );
          expect(find.text(_offline), findsOneWidget);

          navigatorKey.currentState!.pop();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          await tester.tap(find.text(_retry));
          await tester.pump();

          expect(find.text(_homePage), findsOneWidget);
          verify(() => action.add(_submitted)).called(1);
        },
      );

      testWidgets('should not show the refusals of the method sheet', (
        tester,
      ) async {
        await pump(tester);

        await emitAction(
          tester,
          const TransferActionRefused(
            TransferActionKind.change,
            TransferActionRefusal.failed,
            1,
          ),
        );

        expect(find.byType(SnackBar), findsNothing);
      });
    });

    group('back', () {
      testWidgets('should go home when the sheet says so', (tester) async {
        await pump(tester);
        await back(tester);

        await tester.tap(find.text(_home));
        await tester.pumpAndSettle();

        expect(wentHome, 1);
      });

      testWidgets('should stay when continue is tapped', (tester) async {
        await pump(tester);
        await back(tester);

        await tester.tap(find.text(_continue));
        await tester.pumpAndSettle();

        expect(wentHome, 0);
        expect(find.text(_order), findsOneWidget);
      });

      testWidgets('should keep the keyboard closed when the sheet closes', (
        tester,
      ) async {
        // Arrange
        await pump(tester);
        await typeSender(tester, '011');
        expect(senderHasFocus(tester), isTrue);
        await back(tester);

        // Act
        await tester.tap(find.text(_continue));
        await tester.pumpAndSettle();

        // Assert
        expect(find.text(_continue), findsNothing);
        expect(senderHasFocus(tester), isFalse);
        expect(tester.testTextInput.isVisible, isFalse);
      });

      testWidgets('should do nothing while the receipt is sent', (
        tester,
      ) async {
        await pump(tester, state: _waiting(receipt: _uploadedReceipt));
        await emitAction(
          tester,
          const TransferActionWorking(TransferActionKind.submit),
        );

        await back(tester);

        expect(find.text(_continue), findsNothing);
        expect(find.byType(TransferPage), findsOneWidget);
      });

      testWidgets('should leave with no sheet when the hold is over', (
        tester,
      ) async {
        await pump(tester, state: _holdOverState(HoldOverItems.returned));

        await back(tester);
        await tester.pumpAndSettle();

        expect(find.text(_continue), findsNothing);
        expect(find.byType(TransferPage), findsNothing);
        expect(find.text(_homePage), findsOneWidget);
      });
    });

    group('hold over', () {
      testWidgets('should close the open sheet when the hold ends', (
        tester,
      ) async {
        await pump(tester);
        await back(tester);
        expect(find.text(_continue), findsOneWidget);

        await emit(tester, _holdOverState(HoldOverItems.returned));
        await tester.pumpAndSettle();

        expect(find.text(_continue), findsNothing);
        expect(find.text(_holdOver), findsOneWidget);
        expect(find.byType(TransferPage), findsOneWidget);
      });

      testWidgets('should close the keyboard when the hold ends', (
        tester,
      ) async {
        await pump(tester);
        await typeSender(tester, '011');
        expect(senderHasFocus(tester), isTrue);

        await emit(tester, _holdOverState(HoldOverItems.pending));

        expect(find.byType(EditableText), findsNothing);
        expect(
          FocusManager.instance.primaryFocus?.context?.widget,
          isNot(isA<EditableText>()),
        );
        expect(find.byType(HoldOverView), findsOneWidget);
      });

      testWidgets('should open the cart when the items are back', (
        tester,
      ) async {
        await pump(tester, state: _holdOverState(HoldOverItems.returned));

        await tester.tap(find.text(_backToCart));
        await tester.pump();

        expect(wentToCart, 1);
      });

      testWidgets('should go home from the hold over view', (tester) async {
        await pump(tester, state: _holdOverState(HoldOverItems.cartBusy));

        await tester.tap(find.text(_home));
        await tester.pump();

        expect(wentHome, 1);
      });

      testWidgets('should join the items to the cart, then open it', (
        tester,
      ) async {
        await pump(tester, state: _holdOverState(HoldOverItems.cartBusy));

        await tester.tap(find.text(_add));
        await tester.pump();
        cartStates.add(
          const CartState(
            notice: CartReturnedNotice(1, _orderId, CartReturnResult.returned),
          ),
        );
        await tester.pump();
        await tester.pump();

        verify(
          () => cart.add(
            CartOrderReturned(
              orderId: _orderId,
              lines: [_line],
              promoCode: 'HIKA10',
              onlyIfEmpty: false,
            ),
          ),
        ).called(1);
        expect(wentToCart, 1);
      });

      testWidgets('should say it when the items could not be joined', (
        tester,
      ) async {
        await pump(tester, state: _holdOverState(HoldOverItems.failed));

        await tester.tap(find.text(_add));
        await tester.pump();
        cartStates.add(
          const CartState(
            notice: CartReturnedNotice(1, _orderId, CartReturnResult.failed),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(wentToCart, 0);
        expect(find.text(_cartFailed), findsOneWidget);
      });

      testWidgets('should not open the cart for a return it did not ask', (
        tester,
      ) async {
        await pump(tester, state: _holdOverState(HoldOverItems.pending));

        cartStates.add(
          const CartState(
            notice: CartReturnedNotice(1, _orderId, CartReturnResult.returned),
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(wentToCart, 0);
      });

      testWidgets('should say it when the call does not open', (tester) async {
        when(() => launcher.dial(any()))
            .thenAnswer((_) async => const ApiFailure(LaunchFailure()));
        await pump(tester, state: _holdOverState(HoldOverItems.returned));

        await tester.tap(find.text(_call));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        verify(() => launcher.dial('01000000000')).called(1);
        expect(find.text(_callFailed), findsOneWidget);
      });
    });

    group('method', () {
      testWidgets(
        'should show the new account, keep the picture and empty the field when the method changed',
        (tester) async {
          await pump(
            tester,
            state: _waiting(receipt: _uploadedReceipt, sender: '01112345678'),
          );
          await scrollTo(tester, find.byType(EditableText));
          expect(find.text('01112345678'), findsOneWidget);

          await emit(
            tester,
            _waiting(
              receipt: _uploadedReceipt,
              payment: _payment(
                method: PaymentMethod.instapay,
                account: _instapayAccount,
              ),
            ),
          );

          expect(find.text(_instapayTitle), findsOneWidget);
          await scrollTo(tester, find.text(_change));
          expect(find.text(_uploaded), findsOneWidget);
          await scrollTo(tester, find.byType(EditableText));
          expect(
            tester
                .widget<EditableText>(find.byType(EditableText))
                .controller
                .text,
            isEmpty,
          );
          expect(find.text(_senderName), findsWidgets);
        },
      );

      testWidgets('should watch the order when the method was changed', (
        tester,
      ) async {
        await pump(tester);

        await emitAction(
          tester,
          const TransferActionDone(TransferActionKind.change, 1),
        );

        verify(() => transfer.add(const TransferAnswered())).called(1);
      });

      testWidgets('should close the method sheet when the hold ends', (
        tester,
      ) async {
        await pump(tester);
        await scrollTo(tester, find.text(_changeMethod));
        await tester.tap(find.text(_changeMethod));
        await tester.pumpAndSettle();

        await emit(tester, _holdOverState(HoldOverItems.returned));
        await tester.pumpAndSettle();

        expect(find.text('تأكيد التغيير'), findsNothing);
        expect(find.text(_returned), findsOneWidget);
      });
    });

    group('InstaPay', () {
      testWidgets('should open the link of the account', (tester) async {
        await pump(
          tester,
          state: _waiting(
            payment: _payment(
              method: PaymentMethod.instapay,
              account: _instapayAccount,
            ),
          ),
        );

        await tester.tap(find.text(_openInstapay));
        await tester.pump();

        verify(() => launcher.openWebPage('https://ipn.eg/hika')).called(1);
      });

      testWidgets(
        'should open InstaPay once when tapped again while it opens',
        (tester) async {
          // Arrange
          final opening = Completer<ApiResult<void>>();
          when(() => launcher.openWebPage(any()))
              .thenAnswer((_) => opening.future);
          await pump(
            tester,
            state: _waiting(
              payment: _payment(
                method: PaymentMethod.instapay,
                account: _instapayAccount,
              ),
            ),
          );
          await tester.tap(find.text(_openInstapay));
          await tester.pump();

          // Act
          await tester.tap(find.text(_openInstapay));
          await tester.pump();

          // Assert
          verify(() => launcher.openWebPage(any())).called(1);
          opening.complete(const ApiSuccess(null));
        },
      );

      testWidgets('should open InstaPay again when tapped after it opened', (
        tester,
      ) async {
        // Arrange
        await pump(
          tester,
          state: _waiting(
            payment: _payment(
              method: PaymentMethod.instapay,
              account: _instapayAccount,
            ),
          ),
        );
        await tester.tap(find.text(_openInstapay));
        await tester.pump();

        // Act
        await tester.tap(find.text(_openInstapay));
        await tester.pump();

        // Assert
        verify(() => launcher.openWebPage(any())).called(2);
      });

      testWidgets('should say it when InstaPay does not open', (tester) async {
        when(() => launcher.openWebPage(any()))
            .thenAnswer((_) async => const ApiFailure(LaunchFailure()));
        await pump(
          tester,
          state: _waiting(
            payment: _payment(
              method: PaymentMethod.instapay,
              account: _instapayAccount,
            ),
          ),
        );

        await tester.tap(find.text(_openInstapay));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.text(_instapayFailed), findsOneWidget);
      });
    });

    group('layout', () {
      testWidgets(
        'should keep the field and the button on the screen when the keyboard is open at 360 x 640',
        (tester) async {
          await pump(
            tester,
            state: _waiting(receipt: _uploadedReceipt),
            size: const Size(360, 640),
          );
          await typeSender(tester, '011');

          tester.view.viewInsets = const FakeViewPadding(bottom: 300);
          addTearDown(tester.view.resetViewInsets);
          await tester.pump();
          await scrollTo(tester, find.byType(EditableText));

          expect(find.byType(EditableText).hitTestable(), findsOneWidget);
          expect(find.text(_send).hitTestable(), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );

      for (final (name, state) in [
        ('empty', _waiting()),
        ('uploaded', _waiting(receipt: _uploadedReceipt)),
        (
          'denied',
          _waiting(
            receipt: const ReceiptEmpty(problem: ReceiptProblem.cameraDenied),
          ),
        ),
        (
          'instapay',
          _waiting(
            payment: _payment(
              method: PaymentMethod.instapay,
              account: _instapayAccount,
            ),
          ),
        ),
        ('expired', _holdOverState(HoldOverItems.cartBusy)),
      ]) {
        testWidgets('should not overflow at 130 % font when $name', (
          tester,
        ) async {
          await pump(
            tester,
            state: state,
            size: const Size(360, 640),
            textScale: 1.3,
          );

          expect(tester.takeException(), isNull);
        });
      }
    });
  });
}
