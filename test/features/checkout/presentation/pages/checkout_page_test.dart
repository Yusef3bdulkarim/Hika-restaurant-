import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/launcher/url_launcher_service.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/theme/hika_motion.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/core/widgets/hika_choice_chip.dart';
import 'package:hika_app/core/widgets/inline_alert.dart';
import 'package:hika_app/features/address/domain/entities/address.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/delivery_place.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:hika_app/features/address/presentation/bloc/addresses_bloc.dart';
import 'package:hika_app/features/address/presentation/bloc/delivery_place_bloc.dart';
import 'package:hika_app/features/address/presentation/widgets/address_card.dart';
import 'package:hika_app/features/app_config/domain/entities/app_config.dart';
import 'package:hika_app/features/app_config/domain/entities/branch.dart';
import 'package:hika_app/features/app_config/domain/entities/opening_hours.dart';
import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
import 'package:hika_app/features/auth/domain/entities/app_user.dart';
import 'package:hika_app/features/auth/domain/usecases/get_account_phone.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_bill.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/cart/domain/usecases/load_last_bill.dart';
import 'package:hika_app/features/cart/domain/usecases/preview_cart.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_menu_bloc.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_page_bloc.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_options.dart';
import 'package:hika_app/features/checkout/domain/entities/order_change.dart';
import 'package:hika_app/features/checkout/domain/entities/order_request.dart';
import 'package:hika_app/features/checkout/domain/entities/place_order_result.dart';
import 'package:hika_app/features/checkout/domain/entities/sent_order.dart';
import 'package:hika_app/features/checkout/presentation/bloc/checkout_bloc.dart';
import 'package:hika_app/features/checkout/presentation/bloc/order_send_bloc.dart';
import 'package:hika_app/features/checkout/presentation/pages/checkout_page.dart';
import 'package:hika_app/features/checkout/presentation/widgets/checkout_address_part.dart';
import 'package:hika_app/features/checkout/presentation/widgets/checkout_branch_part.dart';
import 'package:hika_app/features/checkout/presentation/widgets/checkout_change_alerts.dart';
import 'package:hika_app/features/checkout/presentation/widgets/checkout_footer.dart';
import 'package:hika_app/features/checkout/presentation/widgets/checkout_phone_part.dart';
import 'package:hika_app/features/checkout/presentation/widgets/checkout_time_part.dart';
import 'package:hika_app/features/checkout/presentation/widgets/checkout_time_skeleton.dart';
import 'package:hika_app/features/connectivity/presentation/bloc/connectivity_bloc.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';
import 'package:hika_app/features/orders/presentation/bloc/transfer_action_bloc.dart';
import 'package:hika_app/features/orders/presentation/bloc/waiting_transfer_bloc.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/mock_addresses_bloc.dart';
import '../../../../helpers/mock_app_config_bloc.dart';
import '../../../../helpers/mock_cart_bloc.dart';
import '../../../../helpers/mock_cart_page_bloc.dart';
import '../../../../helpers/mock_delivery_place_bloc.dart';

class _MockCheckoutBloc extends MockBloc<CheckoutEvent, CheckoutState>
    implements CheckoutBloc {}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockCartMenuBloc extends MockBloc<CartMenuEvent, CartMenuState>
    implements CartMenuBloc {}

class _MockConnectivityBloc
    extends MockBloc<ConnectivityEvent, ConnectivityState>
    implements ConnectivityBloc {}

class _MockOrderSendBloc extends MockBloc<OrderSendEvent, OrderSendState>
    implements OrderSendBloc {}

class _MockWaitingTransferBloc
    extends MockBloc<WaitingTransferEvent, WaitingTransferState>
    implements WaitingTransferBloc {}

class _MockTransferActionBloc
    extends MockBloc<TransferActionEvent, TransferActionState>
    implements TransferActionBloc {}

class _MockUrlLauncherService extends Mock implements UrlLauncherService {}

class _MockPreviewCart extends Mock implements PreviewCart {}

class _MockLoadLastBill extends Mock implements LoadLastBill {}

class _MockGetAccountPhone extends Mock implements GetAccountPhone {}

const _openText = 'open checkout';
const _formText = 'address form';
const _authText = 'auth page';
const _maintenanceText = 'maintenance page';
const _updateText = 'update page';

const _signedIn = AuthSignedIn(AppUser(uid: 'u1', hasProfile: true));
const _otherSignedIn = AuthSignedIn(AppUser(uid: 'u2', hasProfile: true));

const _title = 'إتمام الطلب';
const _method = 'طريقة الاستلام';
const _delivery = 'توصيل';
const _pickup = 'استلام من الفرع';
const _address = 'العنوان';
const _addressAdd = 'إضافة عنوان التوصيل';
const _addressChoose = 'اختيار عنوان التوصيل';
const _addressComplete = 'إكمال العنوان';
const _addressMissing = 'أضف عنوان التوصيل';
const _addressChange = 'تغيير العنوان';
const _branch = 'الفرع';
const _branchName = 'فرع هيكا الرئيسي';
const _branchMap = 'فتح في الخرائط';
const _branchCall = 'الاتصال بالفرع';
const _timeDelivery = 'وقت التوصيل';
const _timePickup = 'وقت الاستلام';
const _asap = 'في أقرب وقت';
const _slot = 'وقت محدد';
const _change = 'تغيير';
const _closed = 'مغلق الآن';
const _byPhone = 'يحدد المطعم وقت الوصول عند التواصل';
const _byPhoneClosed =
    'يمكن إرسال الطلب الآن ويتصل بك المطعم بعد الفتح '
    'لتحديد رسوم التوصيل ووقت الوصول';
const _asapEnded = 'انتهى استقبال الطلبات الفورية اليوم';
const _slotGone = 'لم يعد الوقت المختار متاحا';
const _timesFailed = 'تعذر تحميل الأوقات المتاحة';
const _retry = 'إعادة المحاولة';
const _phoneTitle = 'رقم التواصل';
const _phoneCourier = 'يتصل المندوب بهذا الرقم عند الحاجة';
const _phoneBranch = 'يتصل المطعم بهذا الرقم عند الحاجة';
const _phoneSheetTitle = 'رقم التواصل لهذا الطلب';
const _phoneSave = 'حفظ';
const _phoneAdd = 'أضف رقم التواصل';
const _phoneAddAction = 'إضافة';
const _payVodafone = 'Vodafone Cash';
const _payCashOnlyArea = 'الدفع نقدا فقط لهذه المنطقة';
const _payCashBranch = 'في الفرع عند الاستلام';
const _summary = 'ملخص الطلب';
const _feeLabel = 'رسوم التوصيل';
const _allOut = 'نفدت كل الأصناف في طلبك اليوم';
const _priceError = 'تعذر تحديث الأسعار';
const _editCart = 'تعديل السلة';
const _confirm = 'تأكيد الطلب';
const _toTransfer = 'متابعة إلى التحويل';
const _backToCart = 'العودة إلى السلة';
const _placeTitle = 'التوصيل إلى';
const _placeAddNew = 'إضافة عنوان جديد';
const _slotConfirm = 'تأكيد الوقت';
const _offline = 'لا يوجد اتصال بالإنترنت';
const _mapsFailed = 'تعذر فتح الخرائط';
const _callFailed = 'تعذر فتح الاتصال';
const _home = 'البيت';
const _description = 'بجوار المسجد';
const _sending = 'جار إرسال الطلب';
const _checking = 'جار التأكد';
const _checkingTitle = 'جار التأكد من وصول طلبك';
const _unknownMessage = 'سنتأكد من وصول طلبك عند عودة الاتصال';
const _missingTitle = 'لم يصل الطلب';
const _sendFailed = 'تعذر إرسال الطلب';
const _addressGone = 'لم يعد هذا العنوان موجودا';

const _accountPhone = '01012345678';
const _otherPhone = '01198765432';
const _restaurantPhone = '+201000000000';
const _mapsUrl = 'https://maps.google.com/?q=hika';

// Every step, as the engine sends them.
const _leaveAndReturn = [
  AppLifecycleState.inactive,
  AppLifecycleState.hidden,
  AppLifecycleState.paused,
  AppLifecycleState.hidden,
  AppLifecycleState.inactive,
  AppLifecycleState.resumed,
];

final _pizza = ItemLine(
  itemId: 'mix',
  name: 'بيتزا ميكس لحوم',
  qty: 2,
  unitPrice: 170,
  size: SizeKey.medium,
);

final _sauce = ItemLine(
  itemId: 'ranch',
  name: 'صوص رانش',
  qty: 1,
  unitPrice: 30,
);

final _cart = Cart(lines: [_pizza, _sauce]);

const _menu = Menu(
  categories: [
    MenuCategory(
      id: 'pizza',
      name: 'بيتزا',
      items: [
        MenuItem(
          id: 'mix',
          categoryId: 'pizza',
          name: 'بيتزا ميكس لحوم',
          sizes: [ItemSize(key: SizeKey.medium, price: 170, soldOut: false)],
          isBestSeller: false,
          isNew: false,
          soldOut: false,
        ),
        MenuItem(
          id: 'ranch',
          categoryId: 'pizza',
          name: 'صوص رانش',
          price: 30,
          isBestSeller: false,
          isNew: false,
          soldOut: false,
        ),
      ],
    ),
  ],
  meals: [],
);

/// Every line billed, or every line sold out.
FullBill _bill({bool allOut = false, int fee = 25, int? deliveryFee = 25}) =>
    FullBill(
      preview: CartPreview(
        lines: {
          for (final line in _cart.lines)
            line.key: allOut
                ? LineSoldOut(unitPrice: line.unitPrice)
                : LineOk(unitPrice: line.unitPrice),
        },
        subtotal: 370,
        code: null,
        codeRule: null,
        freeDelivery: null,
        balance: null,
        points: null,
        earn: null,
        deliveryFee: deliveryFee,
        delivery: deliveryFee == null
            ? null
            : DeliveryPriced(areaId: 'station', fee: fee, isFree: false),
        savings: 0,
        total: 370 + (deliveryFee ?? 0),
      ),
    );

/// 10:00 – 10:30 م of 22 October.
TimeSlot _slotAt10() => TimeSlot(
  start: DateTime.utc(2026, 10, 22, 19),
  from: 22 * 60,
  to: 22 * 60 + 30,
);

CheckoutOptions _options({
  PlaceState place = PlaceState.ok,
  AsapState asap = const AsapOk(minutes: 45),
}) => CheckoutOptions(
  place: place,
  asap: asap,
  days: [
    SlotDay(
      day: SlotDayKind.today,
      date: DateTime(2026, 10, 22),
      slots: [_slotAt10()],
    ),
  ],
);

DeliveryArea _area(
  String id,
  String name, {
  AreaFee fee = const FixedFee(amount: 25, minutes: 45),
  bool isOpen = true,
}) => DeliveryArea(
  id: id,
  name: name,
  group: AreaGroup.city,
  fee: fee,
  isOpen: isOpen,
  center: const GeoLocation(lat: 30, lng: 31),
  limitKm: 1,
);

final _station = _area('station', 'المحطة');
final _closedStation = _area('station', 'المحطة', isOpen: false);
final _market = _area(
  'market',
  'السوق',
  fee: const FixedFee(amount: 35, minutes: 45),
);

Address _savedAddress(String id, String areaId) => Address(
  id: id,
  label: const HomeLabel(),
  areaId: areaId,
  description: _description,
  location: null,
  createdAt: DateTime(2026),
);

const _addressPlace = AddressPlace(addressId: 'a1', areaId: 'station');

/// The stored place was read, and nothing is chosen.
const _noPlace = DeliveryPlaceState(uid: 'u1', isReady: true);

/// The place is [area] alone, or the saved address `a1` in it.
DeliveryPlaceState _placeIn(DeliveryArea area, {bool withAddress = true}) =>
    DeliveryPlaceState(
      uid: 'u1',
      isReady: true,
      place: withAddress
          ? AddressPlace(addressId: 'a1', areaId: area.id)
          : AreaPlace(area.id),
      address: withAddress ? _savedAddress('a1', area.id) : null,
      area: AreaFound(area),
    );

final _addressList = AddressesState(
  uid: 'u1',
  addresses: [
    SavedAddress(
      address: _savedAddress('a1', 'station'),
      area: AreaFound(_station),
    ),
    SavedAddress(
      address: _savedAddress('a2', 'market'),
      area: AreaFound(_market),
    ),
  ],
);

/// The cart with its bill, its fee in it.
CartPageState _priced({
  bool isChecking = false,
  CodeCheck codeCheck = CodeCheck.none,
  FullBill? bill,
  CartFeeChange? feeChange,
}) => CartPageState(
  cart: _cart,
  bill: (bill ?? _bill()).preview,
  isChecking: isChecking,
  codeCheck: codeCheck,
  feeChange: feeChange,
);

/// The `full` variant: an address, as soon as possible, the account phone,
/// cash. Each argument moves it to another variant.
CheckoutState _full({
  CheckoutMethod method = CheckoutMethod.delivery,
  DeliveryPlace place = _addressPlace,
  TimeChoice time = const AsapChoice(),
  String? phone = _accountPhone,
  PaymentMethod payment = PaymentMethod.cash,
  Object? options = _unset,
  CheckoutLoad times = CheckoutLoad.ready,
  Object? bill = _unset,
  CheckoutLoad pricing = CheckoutLoad.ready,
  AccountPhone accountPhone = const AccountPhoneKnown(_accountPhone),
  bool isAddressMissing = false,
  ({CheckoutOutcome kind, int seq})? outcome,
}) => CheckoutState(
  cart: _cart,
  draft: CheckoutDraft(
    method: method,
    place: place,
    time: time,
    phone: phone,
    payment: payment,
  ),
  options: identical(options, _unset)
      ? _options()
      : options as CheckoutOptions?,
  times: times,
  bill: identical(bill, _unset)
      ? _bill(deliveryFee: method == CheckoutMethod.pickup ? null : 25)
      : bill as CartBill?,
  pricing: pricing,
  accountPhone: accountPhone,
  isAddressMissing: isAddressMissing,
  outcome: outcome,
);

const Object _unset = Object();

/// What the page sent for [_full], paid with [payment].
OrderRequest _request({PaymentMethod payment = PaymentMethod.cash}) =>
    OrderRequest(
      id: 'o1',
      lines: _cart.lines,
      promoCode: null,
      useBalance: false,
      method: CheckoutMethod.delivery,
      addressId: 'a1',
      time: const AsapChoice(),
      phone: _accountPhone,
      payment: payment,
      seen: const SeenBill(discount: 0, deliveryFee: 25, balance: 0),
    );

/// `placeOrder` answered `changed` to [_request]: the bill of [_bill].
OrderSendChanged _changed({
  PaymentMethod payment = PaymentMethod.cash,
  TimeLostReason? time,
}) => OrderSendChanged(
  request: _request(payment: payment),
  answer: OrderChanged(preview: _bill().preview, time: time, transferOff: null),
  seq: 1,
);

/// The order `o1` number 1024 arrived with [cart], [_cart] by default.
/// A cash order unless [isTransfer] says; null is an order found by a
/// check, whose number is not known.
OrderSendArrived _arrived({
  Cart? cart,
  bool isWatched = true,
  bool? isTransfer = false,
}) => OrderSendArrived(
  sent: SentOrder(id: 'o1', cart: cart ?? _cart),
  number: isTransfer == null ? null : 1024,
  isWatched: isWatched,
  isTransfer: isTransfer,
);

AppConfig _config({
  bool withBranch = true,
  String? restaurantPhone = _restaurantPhone,
  bool closedNow = false,
}) => AppConfig(
  minSupportedVersion: '1.0.0',
  latestVersion: '1.0.0',
  isUnderMaintenance: false,
  restaurantPhone: restaurantPhone,
  openingHours: const OpeningHours(opens: 11 * 60, closes: 3 * 60),
  closedNow: closedNow,
  branch: withBranch
      ? const Branch(
          name: _branchName,
          address: 'شارع المحطة بجوار البنك',
          mapsUrl: _mapsUrl,
        )
      : null,
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('ar'));

  setUpAll(() {
    registerFallbackValue(const CheckoutTimesAsked());
    registerFallbackValue(const CartPageRetried());
    registerFallbackValue(const DeliveryPlaceUserChanged(null));
    registerFallbackValue(const OrderSendLeft());
    registerFallbackValue(const LoadAppConfig());
  });

  late _MockCheckoutBloc bloc;
  late _MockOrderSendBloc sendBloc;
  late MockAppConfigBloc configBloc;
  late MockDeliveryPlaceBloc placeBloc;
  late MockCartPageBloc cartPageBloc;
  late _MockWaitingTransferBloc waitingBloc;
  late _MockTransferActionBloc actionBloc;
  late _MockUrlLauncherService launcher;
  late GoRouter router;

  /// How many times the page opened the phone step.
  late int phoneSteps;

  /// The confirmation pages the page asked for: id and number.
  late List<(String, int?)> placed;

  /// The transfer pages the page asked for, and how many sheet blocs it
  /// made.
  late List<String> transfers;
  late int actionsMade;

  /// The `extra` the address form was opened with, and how many times.
  Object? addressExtra;
  late int addressOpens;

  Future<void> pump(
    WidgetTester tester, {
    required CheckoutState state,
    Stream<CheckoutState> changes = const Stream.empty(),
    CheckoutBloc? realBloc,
    DeliveryPlaceState place = const DeliveryPlaceState(),
    Stream<DeliveryPlaceState> placeChanges = const Stream.empty(),
    CartPageState? page,
    Stream<CartPageState> pageChanges = const Stream.empty(),
    ConnectivityState connection = const ConnectivityOnline(),
    Stream<ConnectivityState> connectionChanges = const Stream.empty(),
    AddressesState addresses = const AddressesState(uid: 'u1'),
    CartMenuState menu = const CartMenuState(menu: _menu),
    AppConfig? config,
    AppConfigState? configState,
    Stream<AppConfigState> configChanges = const Stream.empty(),
    Stream<AuthState> authChanges = const Stream.empty(),
    Stream<CartState> cartChanges = const Stream.empty(),
    OrderSendState send = const OrderSendIdle(),
    Stream<OrderSendState> sendChanges = const Stream.empty(),
    WaitingTransferState waiting = const WaitingTransferState(),
    Stream<TransferActionState> actionChanges = const Stream.empty(),
    Size size = const Size(360, 1600),
    double textScale = 1,
    bool reduceMotion = true,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher
      ..textScaleFactorTestValue = textScale
      // The skeleton shines for ever, so it would never settle.
      ..accessibilityFeaturesTestValue = FakeAccessibilityFeatures(
        disableAnimations: reduceMotion,
      );
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    phoneSteps = 0;
    placed = [];
    transfers = [];
    actionsMade = 0;
    addressExtra = null;
    addressOpens = 0;

    bloc = _MockCheckoutBloc();
    whenListen(bloc, changes, initialState: state);
    placeBloc = mockDeliveryPlaceBloc(
      initial: place == const DeliveryPlaceState() ? _placeIn(_station) : place,
      changes: placeChanges,
    );
    cartPageBloc = mockCartPageBloc(
      initial: page ?? _priced(),
      changes: pageChanges,
    );
    final menuBloc = _MockCartMenuBloc();
    whenListen(
      menuBloc,
      const Stream<CartMenuState>.empty(),
      initialState: menu,
    );
    final connectivityBloc = _MockConnectivityBloc();
    whenListen(connectivityBloc, connectionChanges, initialState: connection);
    final authBloc = _MockAuthBloc();
    whenListen(authBloc, authChanges, initialState: _signedIn);
    sendBloc = _MockOrderSendBloc();
    whenListen(sendBloc, sendChanges, initialState: send);
    waitingBloc = _MockWaitingTransferBloc();
    whenListen(
      waitingBloc,
      const Stream<WaitingTransferState>.empty(),
      initialState: waiting,
    );
    actionBloc = _MockTransferActionBloc();
    whenListen(
      actionBloc,
      actionChanges,
      initialState: const TransferActionIdle(),
    );
    configBloc = mockAppConfigBloc(
      initial: configState ?? AppConfigLoaded(config ?? _config()),
      changes: configChanges,
    );
    launcher = _MockUrlLauncherService();

    router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          name: AppRoutes.homeName,
          builder: (context, _) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => context.push(AppRoutes.checkout),
                child: const Text(_openText),
              ),
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.checkout,
          name: AppRoutes.checkoutName,
          pageBuilder: (context, state) => MaterialPage(
            key: state.pageKey,
            child: MultiBlocProvider(
              providers: [
                BlocProvider<CheckoutBloc>.value(value: realBloc ?? bloc),
                BlocProvider<CartMenuBloc>.value(value: menuBloc),
              ],
              child: CheckoutPage(
                uid: 'u1',
                launcher: launcher,
                onPlaced: (id, number) => placed.add((id, number)),
                onPhoneStep: () async => phoneSteps++,
                transfer: (
                  onTransfer: transfers.add,
                  newTransferAction: () {
                    actionsMade++;
                    return actionBloc;
                  },
                ),
              ),
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.auth,
          name: AppRoutes.authName,
          builder: (_, _) => const Scaffold(body: Text(_authText)),
        ),
        GoRoute(
          path: AppRoutes.maintenance,
          name: AppRoutes.maintenanceName,
          builder: (_, _) => const Scaffold(body: Text(_maintenanceText)),
        ),
        GoRoute(
          path: AppRoutes.forceUpdate,
          name: AppRoutes.forceUpdateName,
          builder: (_, _) => const Scaffold(body: Text(_updateText)),
        ),
        GoRoute(
          path: AppRoutes.address,
          name: AppRoutes.addressName,
          builder: (_, state) {
            addressExtra = state.extra;
            addressOpens++;
            return const Scaffold(body: Text(_formText));
          },
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: authBloc),
          BlocProvider<CartBloc>.value(
            value: mockCartBloc(
              initial: CartState(uid: 'u1', cart: _cart),
              changes: cartChanges,
            ),
          ),
          BlocProvider<DeliveryPlaceBloc>.value(value: placeBloc),
          BlocProvider<CartPageBloc>.value(value: cartPageBloc),
          BlocProvider<ConnectivityBloc>.value(value: connectivityBloc),
          BlocProvider<AddressesBloc>.value(
            value: mockAddressesBloc(initial: addresses),
          ),
          BlocProvider<AppConfigBloc>.value(value: configBloc),
          BlocProvider<OrderSendBloc>.value(value: sendBloc),
          BlocProvider<WaitingTransferBloc>.value(value: waitingBloc),
        ],
        child: MaterialApp.router(
          theme: HikaTheme.light(),
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text(_openText));
    // Not settled: the spinner of the main button never ends.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  /// Lets a sheet or a snackbar move in or out.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  /// Taps [finder] after scrolling to it.
  Future<void> tapShown(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await settle(tester);
  }

  Finder inPart<T>(Finder matching) =>
      find.descendant(of: find.byType(T), matching: matching);

  /// Nothing was sent to the bloc but what the test looked at.
  void verifyNoMoreAdded() => verifyNever(() => bloc.add(any()));

  /// The one read of the config that the page asked for.
  AppConfigRefreshed refreshOf(MockAppConfigBloc configBloc) =>
      verify(() => configBloc.add(captureAny(that: isA<AppConfigRefreshed>())))
              .captured
              .single
          as AppConfigRefreshed;

  CheckoutFooter footerOf(WidgetTester tester) =>
      tester.widget<CheckoutFooter>(find.byType(CheckoutFooter));

  group('CheckoutPage', () {
    group('variants', () {
      testWidgets('should show the title, the switch and every part in order '
          'when the page is full', (tester) async {
        // Arrange + Act
        await pump(tester, state: _full());

        // Assert
        expect(find.text(_title), findsOneWidget);
        expect(find.text(_method), findsOneWidget);
        expect(find.text(_delivery), findsOneWidget);
        expect(find.text(_pickup), findsOneWidget);
        expect(find.text(_home), findsOneWidget);
        expect(find.text(_asap), findsOneWidget);
        expect(find.text(phoneGroups(_accountPhone)), findsOneWidget);
        expect(find.text(_phoneCourier), findsOneWidget);
        expect(find.text(_payVodafone), findsOneWidget);
        expect(find.text(_feeLabel), findsOneWidget);
        expect(find.text(_confirm), findsOneWidget);
        final titles = [
          _method,
          _address,
          _timeDelivery,
          _phoneTitle,
          _summary,
        ];
        final tops = [
          for (final title in titles) tester.getTopLeft(find.text(title)).dy,
        ];
        expect(tops, orderedEquals(tops.toList()..sort()));
      });

      testWidgets('should show the add card when there is no place and no '
          'saved address (firsttime)', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          state: _full(place: const NoPlace()),
          place: _noPlace,
        );

        // Assert
        expect(find.text(_addressAdd), findsOneWidget);
        expect(find.text(_addressMissing), findsNothing);
      });

      testWidgets('should show the area with its complete button when only '
          'an area is chosen (areaonly)', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          state: _full(place: const AreaPlace('station')),
          place: _placeIn(_station, withAddress: false),
        );

        // Assert
        expect(find.text(_station.name), findsOneWidget);
        expect(find.text(_addressComplete), findsOneWidget);
      });

      testWidgets('should mark the add card when the address is missing '
          '(missing)', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          state: _full(place: const NoPlace(), isAddressMissing: true),
          place: _noPlace,
        );

        // Assert
        expect(find.text(_addressAdd), findsOneWidget);
        expect(find.text(_addressMissing), findsOneWidget);
      });

      testWidgets('should open the phone sheet when the phone change is '
          'tapped (phonesheet)', (tester) async {
        // Arrange
        await pump(tester, state: _full());

        // Act
        await tapShown(tester, inPart<CheckoutPhonePart>(find.text(_change)));

        // Assert
        expect(find.text(_phoneSheetTitle), findsOneWidget);
        expect(find.text(_phoneSave), findsOneWidget);
      });

      testWidgets('should show the branch and the pickup texts when the '
          'method is pickup (pickup)', (tester) async {
        // Arrange + Act
        await pump(tester, state: _full(method: CheckoutMethod.pickup));

        // Assert
        expect(find.text(_branch), findsOneWidget);
        expect(find.text(_branchName), findsOneWidget);
        expect(find.text(_branchMap), findsOneWidget);
        expect(find.text(_branchCall), findsOneWidget);
        expect(find.text(_address), findsNothing);
        expect(find.text(_timePickup), findsOneWidget);
        expect(find.text(_phoneBranch), findsOneWidget);
        expect(find.text(_payCashBranch), findsOneWidget);
        expect(find.text(_feeLabel), findsNothing);
      });

      testWidgets('should say continue to the transfer when a transfer is '
          'chosen (transfer)', (tester) async {
        // Arrange + Act
        await pump(tester, state: _full(payment: PaymentMethod.vodafoneCash));

        // Assert
        expect(find.text(_toTransfer), findsOneWidget);
        expect(find.text(_confirm), findsNothing);
      });

      testWidgets('should show the by phone line and cash only for the area '
          'when the area is by phone (outrange, outrangepay)', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          state: _full(
            time: const NoTime(lost: null),
            options: _options(
              place: PlaceState.byPhone,
              asap: const AsapOk(minutes: null),
            ),
          ),
        );

        // Assert
        expect(find.text(_byPhone), findsOneWidget);
        expect(find.text(_payCashOnlyArea), findsOneWidget);
      });

      testWidgets('should show the closed line when a by phone area is closed '
          '(outrangeclosed)', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          state: _full(
            time: const NoTime(lost: null),
            options: _options(
              place: PlaceState.byPhone,
              asap: const AsapClosed(opensAt: 11 * 60),
            ),
          ),
        );

        // Assert
        expect(find.text(_byPhoneClosed), findsOneWidget);
      });

      testWidgets('should offer pickup in the method switch only when a by '
          'phone area is closed', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          state: _full(
            time: const NoTime(lost: null),
            options: _options(
              place: PlaceState.byPhone,
              asap: const AsapClosed(opensAt: 11 * 60),
            ),
          ),
        );

        // Assert
        expect(find.text(_pickup), findsOneWidget);
        expect(inPart<CheckoutTimePart>(find.text(_pickup)), findsNothing);
      });

      for (final (name, opensAt) in [
        ('until 11', 11 * 60),
        ('by hand', null),
      ]) {
        testWidgets('should not overflow at 360 by 640 with 130 percent font '
            'when a by phone area is closed $name', (tester) async {
          // Arrange
          await pump(
            tester,
            state: _full(
              time: const NoTime(lost: null),
              options: _options(
                place: PlaceState.byPhone,
                asap: AsapClosed(opensAt: opensAt),
              ),
            ),
            size: const Size(360, 640),
            textScale: 1.3,
          );

          // Act
          await tester.ensureVisible(find.text(_byPhoneClosed));
          await settle(tester);

          // Assert
          expect(tester.takeException(), isNull);
          expect(find.text(_byPhoneClosed).hitTestable(), findsOneWidget);
        });
      }

      testWidgets('should say closed until the opening when the restaurant '
          'is closed (closed)', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          state: _full(
            time: SlotChoice(_slotAt10()),
            options: _options(asap: const AsapClosed(opensAt: 11 * 60)),
          ),
        );

        // Assert
        expect(find.textContaining(_closed), findsOneWidget);
      });

      testWidgets('should show the closed area alert over the card when the '
          'area is closed (carea)', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          state: _full(options: _options(place: PlaceState.closed)),
          place: _placeIn(_closedStation),
        );

        // Assert
        expect(find.text(l10n.cartAreaClosed(_station.name)), findsOneWidget);
        expect(find.text(_addressChange), findsOneWidget);
        expect(find.text(_home), findsOneWidget);
      });

      testWidgets('should say as soon as possible ended when that choice '
          'was lost (cinstant)', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          state: _full(time: const NoTime(lost: TimeLostReason.asapEnded)),
        );

        // Assert
        expect(find.text(_asapEnded), findsOneWidget);
      });

      testWidgets('should say the slot is gone when that choice was lost '
          '(cslot)', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          state: _full(time: const NoTime(lost: TimeLostReason.slotGone)),
        );

        // Assert
        expect(find.text(_slotGone), findsOneWidget);
      });

      testWidgets('should show the all out alert and the back button when '
          'every item is sold out (callout)', (tester) async {
        // Arrange + Act
        await pump(tester, state: _full(bill: _bill(allOut: true)));

        // Assert
        expect(find.text(_allOut), findsOneWidget);
        expect(find.text(_backToCart), findsOneWidget);
        expect(find.text(_editCart), findsNothing);
      });

      testWidgets('should go back to the cart when the back button is tapped '
          'with every item sold out', (tester) async {
        // Arrange
        await pump(tester, state: _full(bill: _bill(allOut: true)));

        // Act
        await tester.tap(find.text(_backToCart));
        await settle(tester);

        // Assert
        expect(find.text(_openText), findsOneWidget);
        expect(find.text(_title), findsNothing);
        verifyNever(() => bloc.add(const CheckoutConfirmTapped()));
      });

      for (final (name, state) in [
        ('full', _full()),
        ('pickup', _full(method: CheckoutMethod.pickup)),
        ('callout', _full(bill: _bill(allOut: true))),
        (
          'carea',
          _full(
            options: _options(place: PlaceState.closed),
            isAddressMissing: true,
          ),
        ),
      ]) {
        testWidgets('should not overflow at 360 by 640 with 130 percent '
            'font when the variant is $name', (tester) async {
          // Arrange + Act
          await pump(
            tester,
            state: state,
            place: name == 'carea'
                ? _placeIn(_closedStation)
                : _placeIn(_station),
            size: const Size(360, 640),
            textScale: 1.3,
          );

          // Assert
          expect(tester.takeException(), isNull);
          expect(find.text(_title), findsOneWidget);
          expect(find.byType(CheckoutFooter), findsOneWidget);
        });
      }
    });

    group('method switch', () {
      testWidgets('should choose pickup when its segment is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester, state: _full());

        // Act
        await tester.tap(find.text(_pickup));

        // Assert
        verify(
          () => bloc.add(const CheckoutMethodChosen(CheckoutMethod.pickup)),
        ).called(1);
      });

      testWidgets('should show the address again when the method goes to '
          'pickup and back', (tester) async {
        // Arrange
        final changes = StreamController<CheckoutState>();
        addTearDown(changes.close);
        await pump(tester, state: _full(), changes: changes.stream);

        // Act
        changes.add(_full(method: CheckoutMethod.pickup));
        await settle(tester);
        final onPickup = find.byType(CheckoutBranchPart).evaluate().length;
        changes.add(_full());
        await settle(tester);

        // Assert
        expect(onPickup, 1);
        expect(find.byType(CheckoutBranchPart), findsNothing);
        expect(find.byType(CheckoutAddressPart), findsOneWidget);
        expect(find.text(_home), findsOneWidget);
      });

      testWidgets('should choose pickup when the alert of a closed area '
          'offers it', (tester) async {
        // Arrange
        await pump(
          tester,
          state: _full(options: _options(place: PlaceState.closed)),
          place: _placeIn(_closedStation),
        );

        // Act
        await tapShown(tester, inPart<CheckoutAddressPart>(find.text(_pickup)));

        // Assert
        verify(
          () => bloc.add(const CheckoutMethodChosen(CheckoutMethod.pickup)),
        ).called(1);
      });
    });

    group('address', () {
      testWidgets('should open the place sheet when the address change is '
          'tapped with saved addresses', (tester) async {
        // Arrange
        await pump(tester, state: _full(), addresses: _addressList);

        // Act
        await tapShown(tester, inPart<CheckoutAddressPart>(find.text(_change)));

        // Assert
        expect(find.text(_placeTitle), findsOneWidget);
        expect(find.byType(AddressCard), findsNWidgets(2));
        expect(find.text(l10n.placeAreaOnly), findsNothing);
      });

      testWidgets('should choose the picked address when one is picked in '
          'the sheet', (tester) async {
        // Arrange
        await pump(tester, state: _full(), addresses: _addressList);
        await tapShown(tester, inPart<CheckoutAddressPart>(find.text(_change)));

        // Act
        await tester.tap(find.byType(AddressCard).last);
        await settle(tester);

        // Assert
        verify(
          () => placeBloc.add(
            const DeliveryPlaceChosen(
              AddressPlace(addressId: 'a2', areaId: 'market'),
            ),
          ),
        ).called(1);
        expect(find.text(_placeTitle), findsNothing);
      });

      testWidgets('should open the form when add new is tapped in the sheet', (
        tester,
      ) async {
        // Arrange
        await pump(tester, state: _full(), addresses: _addressList);
        await tapShown(tester, inPart<CheckoutAddressPart>(find.text(_change)));

        // Act
        await tester.tap(find.text(_placeAddNew));
        await settle(tester);

        // Assert
        expect(find.text(_formText), findsOneWidget);
        expect(addressExtra, isNull);
      });

      testWidgets('should open the sheet with the choose title when there '
          'are saved addresses and no place', (tester) async {
        // Arrange
        await pump(
          tester,
          state: _full(place: const NoPlace()),
          place: _noPlace,
          addresses: _addressList,
        );

        // Act
        await tapShown(tester, find.text(_addressChoose));

        // Assert
        expect(find.text(_placeTitle), findsOneWidget);
      });

      testWidgets('should open the form when the add card is tapped with no '
          'saved address', (tester) async {
        // Arrange
        await pump(
          tester,
          state: _full(place: const NoPlace()),
          place: _noPlace,
        );

        // Act
        await tapShown(tester, find.text(_addressAdd));

        // Assert
        expect(find.text(_formText), findsOneWidget);
        expect(addressExtra, isNull);
      });

      testWidgets('should open the form with the area when complete is '
          'tapped with only an area', (tester) async {
        // Arrange
        await pump(
          tester,
          state: _full(place: const AreaPlace('station')),
          place: _placeIn(_station, withAddress: false),
        );

        // Act
        await tapShown(tester, find.text(_addressComplete));

        // Assert
        expect(find.text(_formText), findsOneWidget);
        expect(addressExtra, const AreaPlace('station'));
      });

      testWidgets('should open the form once when the add card is tapped '
          'twice at once', (tester) async {
        // Arrange
        await pump(
          tester,
          state: _full(place: const NoPlace()),
          place: _noPlace,
        );

        // Act
        await tester.ensureVisible(find.text(_addressAdd));
        await tester.pump();
        await tester.tap(find.text(_addressAdd));
        await tester.tap(find.text(_addressAdd));
        await settle(tester);

        // Assert
        expect(addressOpens, 1);
      });

      testWidgets('should forward the place and show the card when an '
          'address is saved in the form', (tester) async {
        // Arrange
        final placeChanges = StreamController<DeliveryPlaceState>();
        addTearDown(placeChanges.close);
        await pump(
          tester,
          state: _full(place: const NoPlace()),
          place: _noPlace,
          placeChanges: placeChanges.stream,
        );

        // Act
        placeChanges.add(_placeIn(_station));
        await settle(tester);

        // Assert
        verify(
          () => bloc.add(
            CheckoutPlaceChanged(
              place: _addressPlace,
              area: (area: _station, isPending: false),
            ),
          ),
        ).called(1);
        expect(find.text(_home), findsOneWidget);
        expect(find.text(_description), findsOneWidget);
      });

      for (final (name, area, isPending) in [
        ('was removed', const AreaMissing(), false),
        ('is not here yet', const AreaPending(), true),
      ]) {
        testWidgets('should forward no live area when the area $name', (
          tester,
        ) async {
          // Arrange
          final placeChanges = StreamController<DeliveryPlaceState>();
          addTearDown(placeChanges.close);
          await pump(tester, state: _full(), placeChanges: placeChanges.stream);

          // Act
          placeChanges.add(
            DeliveryPlaceState(
              uid: 'u1',
              isReady: true,
              place: const AreaPlace('station'),
              area: area,
            ),
          );
          await settle(tester);

          // Assert
          verify(
            () => bloc.add(
              CheckoutPlaceChanged(
                place: const AreaPlace('station'),
                area: (area: null, isPending: isPending),
              ),
            ),
          ).called(1);
        });
      }

      testWidgets('should forward another area once when the place moves '
          'to it', (tester) async {
        // Arrange
        final placeChanges = StreamController<DeliveryPlaceState>();
        addTearDown(placeChanges.close);
        await pump(tester, state: _full(), placeChanges: placeChanges.stream);

        // Act
        placeChanges.add(_placeIn(_market));
        await settle(tester);

        // Assert
        verify(
          () => bloc.add(
            CheckoutPlaceChanged(
              place: const AddressPlace(addressId: 'a1', areaId: 'market'),
              area: (area: _market, isPending: false),
            ),
          ),
        ).called(1);
        verifyNever(() => bloc.add(any(that: isA<CheckoutCartBillChanged>())));
      });
    });

    group('cart bill', () {
      testWidgets('should forward the bill of the cart when it changes', (
        tester,
      ) async {
        // Arrange
        final pageChanges = StreamController<CartPageState>();
        addTearDown(pageChanges.close);
        await pump(tester, state: _full(), pageChanges: pageChanges.stream);
        final newBill = _bill(fee: 35);

        // Act
        pageChanges.add(_priced(isChecking: true, bill: _bill()));
        pageChanges.add(_priced(bill: newBill));
        await settle(tester);

        // Assert
        verify(
          () => bloc.add(
            CheckoutCartBillChanged((
              cart: _cart,
              useBalance: false,
              bill: _bill(),
              load: CheckoutLoad.loading,
            )),
          ),
        ).called(1);
        verify(
          () => bloc.add(
            CheckoutCartBillChanged((
              cart: _cart,
              useBalance: false,
              bill: newBill,
              load: CheckoutLoad.ready,
            )),
          ),
        ).called(1);
      });

      testWidgets('should forward a code that was not checked, and no bill, as '
          'failed', (tester) async {
        // Arrange
        final pageChanges = StreamController<CartPageState>();
        addTearDown(pageChanges.close);
        await pump(tester, state: _full(), pageChanges: pageChanges.stream);

        // Act
        pageChanges.add(_priced(codeCheck: CodeCheck.failed));
        pageChanges.add(CartPageState(cart: _cart));
        await settle(tester);

        // Assert
        final views = verify(
          () => bloc.add(captureAny(that: isA<CheckoutCartBillChanged>())),
        ).captured.cast<CheckoutCartBillChanged>().map((e) => e.cartBill);
        expect(views, [
          (
            cart: _cart,
            useBalance: false,
            bill: _bill(),
            load: CheckoutLoad.failed,
          ),
          (
            cart: _cart,
            useBalance: false,
            bill: null,
            load: CheckoutLoad.failed,
          ),
        ]);
      });

      testWidgets('should show the fee snackbar once and say it was seen '
          'when the fee changed', (tester) async {
        // Arrange
        final pageChanges = StreamController<CartPageState>();
        addTearDown(pageChanges.close);
        await pump(tester, state: _full(), pageChanges: pageChanges.stream);

        // Act
        pageChanges.add(
          _priced(bill: _bill(fee: 35), feeChange: (from: 25, to: 35)),
        );
        await settle(tester);
        pageChanges.add(
          _priced(bill: _bill(fee: 35), feeChange: (from: 25, to: 35)),
        );
        await settle(tester);

        // Assert
        expect(find.text(l10n.cartFeeChanged(l10n.money(35))), findsOneWidget);
        verify(() => cartPageBloc.add(const CartFeeChangeSeen())).called(1);
      });

      testWidgets('should wait for the check to end before saying the fee '
          'changed', (tester) async {
        // Arrange
        final pageChanges = StreamController<CartPageState>();
        addTearDown(pageChanges.close);
        await pump(tester, state: _full(), pageChanges: pageChanges.stream);

        // Act
        pageChanges.add(
          _priced(isChecking: true, feeChange: (from: 25, to: 35)),
        );
        await settle(tester);

        // Assert
        expect(find.text(l10n.cartFeeChanged(l10n.money(35))), findsNothing);
        verifyNever(() => cartPageBloc.add(const CartFeeChangeSeen()));
      });

      testWidgets('should say the fee changed once the page is on delivery '
          'again when it changed on pickup', (tester) async {
        // Arrange
        final changes = StreamController<CheckoutState>();
        addTearDown(changes.close);
        await pump(
          tester,
          state: _full(method: CheckoutMethod.pickup),
          changes: changes.stream,
          page: _priced(bill: _bill(fee: 35), feeChange: (from: 25, to: 35)),
        );
        final onPickup = find.text(l10n.cartFeeChanged(l10n.money(35)));
        expect(onPickup, findsNothing);

        // Act
        changes.add(_full());
        await settle(tester);

        // Assert
        expect(find.text(l10n.cartFeeChanged(l10n.money(35))), findsOneWidget);
        verify(() => cartPageBloc.add(const CartFeeChangeSeen())).called(1);
      });

      testWidgets('should ask the cart to price again when the summary retry '
          'is tapped on delivery', (tester) async {
        // Arrange
        await pump(tester, state: _full(pricing: CheckoutLoad.failed));

        // Act
        await tapShown(tester, find.text(_retry));

        // Assert
        verify(() => cartPageBloc.add(const CartPageRetried())).called(1);
        verifyNever(() => bloc.add(const CheckoutRetried()));
      });

      testWidgets('should ask the bloc again when the summary retry is '
          'tapped on pickup', (tester) async {
        // Arrange
        await pump(
          tester,
          state: _full(
            method: CheckoutMethod.pickup,
            pricing: CheckoutLoad.failed,
          ),
        );

        // Act
        await tapShown(tester, find.text(_retry));

        // Assert
        verify(() => bloc.add(const CheckoutRetried())).called(1);
        verifyNever(() => cartPageBloc.add(const CartPageRetried()));
      });
    });

    group('time', () {
      testWidgets('should choose as soon as possible when its row is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester, state: _full(time: SlotChoice(_slotAt10())));

        // Act
        await tapShown(tester, find.text(_asap));

        // Assert
        verify(() => bloc.add(const CheckoutTimeChosen(AsapChoice())))
            .called(1);
      });

      testWidgets('should ask for the times once and open the sheet when the '
          'slot row is tapped', (tester) async {
        // Arrange
        await pump(tester, state: _full());

        // Act
        await tapShown(tester, find.text(_slot));

        // Assert
        verify(() => bloc.add(const CheckoutTimesAsked())).called(1);
        expect(find.text(_slotConfirm), findsOneWidget);
      });

      testWidgets('should choose the slot when it is confirmed in the sheet', (
        tester,
      ) async {
        // Arrange
        await pump(tester, state: _full());
        await tapShown(tester, find.text(_slot));

        // Act
        await tester.tap(find.byType(HikaChoiceChip).first);
        await settle(tester);
        await tester.tap(find.text(_slotConfirm));
        await settle(tester);

        // Assert
        verify(() => bloc.add(CheckoutTimeChosen(SlotChoice(_slotAt10()))))
            .called(1);
        expect(find.text(_slotConfirm), findsNothing);
      });

      testWidgets('should change nothing when the sheet is closed without '
          'a choice', (tester) async {
        // Arrange
        await pump(tester, state: _full());
        await tapShown(tester, find.text(_slot));

        // Act
        await tester.tapAt(const Offset(180, 10));
        await settle(tester);

        // Assert
        expect(find.text(_slotConfirm), findsNothing);
        verifyNever(() => bloc.add(any(that: isA<CheckoutTimeChosen>())));
      });

      testWidgets('should mark the address and show it when the slot row is '
          'tapped with no area', (tester) async {
        // Arrange
        final changes = StreamController<CheckoutState>();
        addTearDown(changes.close);
        await pump(
          tester,
          state: _full(place: const NoPlace()),
          place: _noPlace,
          changes: changes.stream,
          size: const Size(360, 640),
        );
        await tester.scrollUntilVisible(find.text(_slot), 200);
        await tester.pump();

        // Act
        await tester.tap(find.text(_slot));
        changes.add(_full(place: const NoPlace(), isAddressMissing: true));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        // Assert
        verify(() => bloc.add(const CheckoutSlotWithoutPlace())).called(1);
        verifyNever(() => bloc.add(const CheckoutTimesAsked()));
        expect(find.text(_slotConfirm), findsNothing);
        final mark = find.text(_addressMissing);
        expect(mark, findsOneWidget);
        expect(tester.getRect(mark).bottom, lessThanOrEqualTo(640));
        expect(tester.getRect(mark).top, greaterThanOrEqualTo(0));
      });

      testWidgets('should read the config again when the times retry is '
          'tapped', (tester) async {
        // Arrange
        await pump(
          tester,
          state: _full(options: null, times: CheckoutLoad.failed),
        );
        clearInteractions(bloc);

        // Act
        await tapShown(tester, inPart<CheckoutTimePart>(find.text(_retry)));
        verify(() => bloc.add(const CheckoutConfigAsked())).called(1);
        verifyNoMoreAdded();
        refreshOf(configBloc).done!.complete();
        await settle(tester);

        // Assert
        verify(() => bloc.add(CheckoutConfigChanged(_config()))).called(1);
      });

      for (final (name, state, event) in [
        (
          'is here',
          AppConfigLoaded(_config()),
          CheckoutConfigChanged(_config()),
        ),
        (
          'is on its way',
          const AppConfigLoading(),
          const CheckoutConfigAsked(),
        ),
        (
          'could not be read',
          const AppConfigError(NetworkFailure()),
          const CheckoutConfigChanged(null),
        ),
      ]) {
        testWidgets('should say what it knows of the config when it opens and '
            'the config $name', (tester) async {
          // Arrange + Act
          await pump(tester, state: _full(), configState: state);

          // Assert
          verify(() => bloc.add(event)).called(1);
        });
      }

      testWidgets('should forward the config when it changes', (tester) async {
        // Arrange
        final configs = StreamController<AppConfigState>();
        addTearDown(configs.close);
        await pump(tester, state: _full(), configChanges: configs.stream);

        // Act
        configs.add(AppConfigLoaded(_config(closedNow: true)));
        await settle(tester);

        // Assert
        verify(() => bloc.add(CheckoutConfigChanged(_config(closedNow: true))))
            .called(1);
      });

      testWidgets('should ask for the times when the app comes back', (
        tester,
      ) async {
        // Arrange
        await pump(tester, state: _full());

        // Act
        _leaveAndReturn.forEach(tester.binding.handleAppLifecycleStateChanged);
        await tester.pump();

        // Assert
        verify(() => bloc.add(const CheckoutTimesAsked())).called(1);
      });
    });

    // The page over the real bloc: 12:00 م in Cairo, open.
    group('times of the phone', () {
      late StreamController<OrderSendState> sends;
      late StreamController<AppConfigState> configs;

      setUp(() {
        sends = StreamController<OrderSendState>.broadcast();
        configs = StreamController<AppConfigState>.broadcast();
        addTearDown(() {
          unawaited(sends.close());
          unawaited(configs.close());
        });
      });

      // The bloc is made here and not in `setUp`, so its events run on the
      // test clock.
      Future<void> pumpReal(WidgetTester tester) {
        final getPhone = _MockGetAccountPhone();
        when(() => getPhone('u1'))
            .thenAnswer((_) async => const ApiSuccess(_accountPhone));
        final real =
            CheckoutBloc(
              _MockPreviewCart(),
              _MockLoadLastBill(),
              getPhone,
              clock: () => DateTime.utc(2026, 10, 22, 9),
            )..add(
              CheckoutStarted(
                uid: 'u1',
                place: _addressPlace,
                area: (area: _station, isPending: false),
                method: CheckoutMethod.delivery,
                cartBill: cartBillViewOf(_priced()),
                online: false,
              ),
            );
        addTearDown(() => unawaited(real.close()));
        return pump(
          tester,
          state: _full(),
          realBloc: real,
          sendChanges: sends.stream,
          configChanges: configs.stream,
        );
      }

      testWidgets('should show the times with no bars and no call when it '
          'opens offline', (tester) async {
        // Arrange + Act
        await pumpReal(tester);

        // Assert
        expect(find.byType(CheckoutTimeSkeleton), findsNothing);
        expect(
          inPart<CheckoutTimePart>(find.text(l10n.addressMinutes(45))),
          findsOneWidget,
        );
      });

      testWidgets('should show closed by hand after a refused time, and bars '
          'until the config is read', (tester) async {
        // Arrange
        await pumpReal(tester);

        // Act
        sends.add(_changed(time: TimeLostReason.closed));
        await settle(tester);
        expect(find.byType(CheckoutTimeSkeleton), findsOneWidget);
        configs.add(AppConfigLoaded(_config(closedNow: true)));
        await tester.pump();
        refreshOf(configBloc).done!.complete();
        await settle(tester);

        // Assert
        expect(find.byType(CheckoutTimeSkeleton), findsNothing);
        expect(find.text(_closed), findsOneWidget);
        expect(find.text(_asapEnded), findsOneWidget);
      });
    });

    group('phone', () {
      testWidgets('should choose the phone saved in the sheet', (tester) async {
        // Arrange
        await pump(tester, state: _full());
        await tapShown(tester, inPart<CheckoutPhonePart>(find.text(_change)));

        // Act
        await tester.enterText(find.byType(TextField), _otherPhone);
        await tester.tap(find.text(_phoneSave));
        await settle(tester);

        // Assert
        verify(() => bloc.add(const CheckoutPhoneChosen(_otherPhone)))
            .called(1);
        expect(find.text(_phoneSheetTitle), findsNothing);
      });

      testWidgets('should open the sheet when add is tapped and the account '
          'phone could not be read', (tester) async {
        // Arrange
        await pump(
          tester,
          state: _full(phone: null, accountPhone: const AccountPhoneUnknown()),
        );
        expect(find.text(_phoneAdd), findsOneWidget);

        // Act
        await tapShown(tester, find.text(_phoneAddAction));

        // Assert
        expect(find.text(_phoneSheetTitle), findsOneWidget);
        expect(phoneSteps, 0);
      });

      testWidgets('should open the phone step and ask again when add is '
          'tapped and the account has no phone', (tester) async {
        // Arrange
        await pump(
          tester,
          state: _full(phone: null, accountPhone: const AccountPhoneNone()),
        );

        // Act
        await tapShown(tester, find.text(_phoneAddAction));

        // Assert
        expect(phoneSteps, 1);
        expect(find.text(_phoneSheetTitle), findsNothing);
        verify(() => bloc.add(const CheckoutPhoneAsked())).called(1);
      });
    });

    group('payment', () {
      testWidgets('should choose the tapped payment method', (tester) async {
        // Arrange
        await pump(tester, state: _full());

        // Act
        await tapShown(tester, find.text(_payVodafone));

        // Assert
        verify(
          () =>
              bloc.add(const CheckoutPaymentChosen(PaymentMethod.vodafoneCash)),
        ).called(1);
      });
    });

    group('footer', () {
      testWidgets('should tell the bloc when the confirm button is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester, state: _full());

        // Act
        await tester.tap(find.text(_confirm));

        // Assert
        verify(() => bloc.add(const CheckoutConfirmTapped())).called(1);
      });

      testWidgets('should tell the bloc once when the confirm button is '
          'tapped while a by phone area is closed', (tester) async {
        // Arrange
        await pump(
          tester,
          state: _full(
            time: const NoTime(lost: null),
            options: _options(
              place: PlaceState.byPhone,
              asap: const AsapClosed(opensAt: 11 * 60),
            ),
          ),
        );

        // Act
        await tester.tap(find.text(_confirm));

        // Assert
        verify(() => bloc.add(const CheckoutConfirmTapped())).called(1);
      });

      testWidgets('should show the total of the bill on the button', (
        tester,
      ) async {
        // Arrange + Act
        await pump(tester, state: _full());

        // Assert
        expect(footerOf(tester).total, 395);
        expect(footerOf(tester).isBusy, isFalse);
      });

      testWidgets('should show the items total when the bill is local', (
        tester,
      ) async {
        // Arrange + Act
        await pump(
          tester,
          state: _full(
            bill: LocalBill(subtotal: 370, unavailable: const {}),
            pricing: CheckoutLoad.offline,
          ),
        );

        // Assert
        expect(footerOf(tester).total, 370);
      });

      testWidgets('should be busy with no total while the bill is on its '
          'way', (tester) async {
        // Arrange + Act
        await pump(
          tester,
          state: _full(bill: null, pricing: CheckoutLoad.loading),
        );

        // Assert
        expect(footerOf(tester).isBusy, isTrue);
        expect(footerOf(tester).total, isNull);
      });
    });

    group('outcomes', () {
      Future<void> emitOutcome(
        WidgetTester tester,
        StreamController<CheckoutState> changes,
        CheckoutOutcome kind, {
        CheckoutState? base,
      }) async {
        changes.add(
          (base ?? _full()).copyWith(
            outcome: (kind: kind, seq: 1),
            isAddressMissing: kind == CheckoutOutcome.addressMissing,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }

      testWidgets('should scroll to the marked address card when the address '
          'is missing', (tester) async {
        // Arrange
        final changes = StreamController<CheckoutState>();
        addTearDown(changes.close);
        await pump(
          tester,
          state: _full(place: const NoPlace()),
          place: _noPlace,
          changes: changes.stream,
          size: const Size(360, 640),
        );
        await tester.scrollUntilVisible(find.text(_summary), 300);
        await tester.pump();
        expect(tester.getRect(find.text(_addressAdd)).bottom, lessThan(0));

        // Act
        await emitOutcome(
          tester,
          changes,
          CheckoutOutcome.addressMissing,
          base: _full(place: const NoPlace()),
        );

        // Assert
        final mark = find.text(_addressMissing);
        expect(mark, findsOneWidget);
        expect(tester.getRect(mark).top, greaterThanOrEqualTo(0));
        expect(tester.getRect(mark).bottom, lessThanOrEqualTo(640));
      });

      testWidgets('should open the place sheet when the place must be '
          'chosen', (tester) async {
        // Arrange
        final changes = StreamController<CheckoutState>();
        addTearDown(changes.close);
        await pump(
          tester,
          state: _full(),
          changes: changes.stream,
          addresses: _addressList,
        );

        // Act
        await emitOutcome(tester, changes, CheckoutOutcome.choosePlace);

        // Assert
        expect(find.text(_placeTitle), findsOneWidget);
      });

      testWidgets('should open the form when the place must be chosen and '
          'there is no saved address', (tester) async {
        // Arrange
        final changes = StreamController<CheckoutState>();
        addTearDown(changes.close);
        await pump(tester, state: _full(), changes: changes.stream);

        // Act
        await emitOutcome(tester, changes, CheckoutOutcome.choosePlace);

        // Assert
        expect(find.text(_formText), findsOneWidget);
      });

      testWidgets('should open the time sheet when the time must be chosen', (
        tester,
      ) async {
        // Arrange
        final changes = StreamController<CheckoutState>();
        addTearDown(changes.close);
        await pump(tester, state: _full(), changes: changes.stream);

        // Act
        await emitOutcome(
          tester,
          changes,
          CheckoutOutcome.chooseTime,
          base: _full(time: const NoTime(lost: null)),
        );

        // Assert
        expect(find.text(_slotConfirm), findsOneWidget);
        verify(() => bloc.add(const CheckoutTimesAsked())).called(1);
      });

      testWidgets('should scroll to the alert and open no sheet when the time '
          'was lost at the tap', (tester) async {
        // Arrange
        final changes = StreamController<CheckoutState>();
        addTearDown(changes.close);
        await pump(
          tester,
          state: _full(),
          changes: changes.stream,
          size: const Size(360, 640),
        );
        await tester.drag(
          find.byType(SingleChildScrollView).first,
          const Offset(0, -4000),
        );
        await settle(tester);

        // Act
        await emitOutcome(
          tester,
          changes,
          CheckoutOutcome.timeLost,
          base: _full(time: const NoTime(lost: TimeLostReason.slotGone)),
        );

        // Assert
        final alert = tester.getRect(find.text(_slotGone));
        expect(alert.top, greaterThanOrEqualTo(0));
        expect(alert.bottom, lessThanOrEqualTo(640));
        expect(find.text(_slotConfirm), findsNothing);
        verifyNever(() => sendBloc.add(any(that: isA<OrderSendRequested>())));
      });

      testWidgets('should read the config once when a tap found no times', (
        tester,
      ) async {
        // Arrange
        final changes = StreamController<CheckoutState>();
        addTearDown(changes.close);
        await pump(tester, state: _full(), changes: changes.stream);

        // Act
        await emitOutcome(
          tester,
          changes,
          CheckoutOutcome.retryTimes,
          base: _full(options: null, times: CheckoutLoad.loading),
        );
        refreshOf(configBloc).done!.complete();
        clearInteractions(bloc);
        await settle(tester);

        // Assert
        verify(() => bloc.add(CheckoutConfigChanged(_config()))).called(1);
      });

      testWidgets('should open the phone sheet when the phone must be '
          'added', (tester) async {
        // Arrange
        final changes = StreamController<CheckoutState>();
        addTearDown(changes.close);
        await pump(
          tester,
          state: _full(phone: null, accountPhone: const AccountPhoneUnknown()),
          changes: changes.stream,
        );

        // Act
        await emitOutcome(
          tester,
          changes,
          CheckoutOutcome.addPhone,
          base: _full(phone: null, accountPhone: const AccountPhoneUnknown()),
        );

        // Assert
        expect(find.text(_phoneSheetTitle), findsOneWidget);
      });

      testWidgets('should open the phone step when the phone must be added '
          'and the account has none', (tester) async {
        // Arrange
        final changes = StreamController<CheckoutState>();
        addTearDown(changes.close);
        await pump(
          tester,
          state: _full(phone: null, accountPhone: const AccountPhoneNone()),
          changes: changes.stream,
        );

        // Act
        await emitOutcome(
          tester,
          changes,
          CheckoutOutcome.addPhone,
          base: _full(phone: null, accountPhone: const AccountPhoneNone()),
        );

        // Assert
        expect(phoneSteps, 1);
        verify(() => bloc.add(const CheckoutPhoneAsked())).called(1);
      });

      testWidgets('should ask the cart to price again when the delivery bill '
          'must be retried', (tester) async {
        // Arrange
        final changes = StreamController<CheckoutState>();
        addTearDown(changes.close);
        await pump(tester, state: _full(), changes: changes.stream);

        // Act
        await emitOutcome(tester, changes, CheckoutOutcome.retryCartBill);

        // Assert
        verify(() => cartPageBloc.add(const CartPageRetried())).called(1);
      });

      group('cart bill priced again', () {
        late StreamController<CartPageState> pages;

        setUp(() {
          pages = StreamController<CartPageState>.broadcast();
          addTearDown(pages.close);
        });

        /// The tap found that the code of the delivery bill was not checked.
        Future<void> tapFailed(
          WidgetTester tester, {
          ConnectivityState connection = const ConnectivityOnline(),
        }) async {
          final changes = StreamController<CheckoutState>();
          addTearDown(changes.close);
          final failed = _full(pricing: CheckoutLoad.failed);
          await pump(
            tester,
            state: failed,
            changes: changes.stream,
            page: _priced(codeCheck: CodeCheck.failed),
            pageChanges: pages.stream,
            connection: connection,
          );
          await emitOutcome(
            tester,
            changes,
            CheckoutOutcome.retryCartBill,
            base: failed,
          );
        }

        /// The cart checks it again into [result].
        Future<void> retryInto(WidgetTester tester, CodeCheck result) async {
          await tapFailed(tester);
          pages
            ..add(_priced(isChecking: true, codeCheck: CodeCheck.checking))
            ..add(_priced(codeCheck: result));
          await settle(tester);
        }

        Finder snackbarText(String text) => find.descendant(
          of: find.byType(SnackBar),
          matching: find.text(text),
        );

        testWidgets(
          'should show the offline snackbar with its retry when there '
          'is no connection',
          (tester) async {
            // Act
            await tapFailed(tester, connection: const ConnectivityOffline());

            // Assert
            expect(snackbarText(_offline), findsOneWidget);
            expect(snackbarText(_retry), findsOneWidget);
            verify(() => cartPageBloc.add(const CartPageRetried())).called(1);
          },
        );

        testWidgets('should say the prices could not update when the bill '
            'failed', (tester) async {
          // Act
          await retryInto(tester, CodeCheck.failed);

          // Assert
          expect(snackbarText(_priceError), findsOneWidget);
        });

        testWidgets('should say nothing and not confirm when the bill '
            'arrived', (tester) async {
          // Act
          await retryInto(tester, CodeCheck.none);

          // Assert
          expect(find.byType(SnackBar), findsNothing);
          verifyNever(() => sendBloc.add(any(that: isA<OrderSendRequested>())));
        });
      });

      testWidgets('should show the offline snackbar whose retry taps '
          'again', (tester) async {
        // Arrange
        final changes = StreamController<CheckoutState>();
        addTearDown(changes.close);
        await pump(tester, state: _full(), changes: changes.stream);

        // Act
        await emitOutcome(tester, changes, CheckoutOutcome.offline);
        expect(find.text(_offline), findsOneWidget);
        await tester.tap(find.text(_retry));
        await settle(tester);

        // Assert
        verify(() => bloc.add(const CheckoutConfirmTapped())).called(1);
      });

      testWidgets('should do nothing when the offline retry is tapped after '
          'the page was closed', (tester) async {
        // Arrange
        final changes = StreamController<CheckoutState>();
        addTearDown(changes.close);
        await pump(tester, state: _full(), changes: changes.stream);
        await emitOutcome(tester, changes, CheckoutOutcome.offline);

        // Act
        router.pop();
        await settle(tester);
        expect(find.text(_title), findsNothing);
        await tester.tap(find.text(_retry));
        await settle(tester);

        // Assert
        verifyNever(() => bloc.add(const CheckoutConfirmTapped()));
        expect(tester.takeException(), isNull);
      });

      testWidgets('should say the times could not load when the ask failed '
          'on the times', (tester) async {
        // Arrange
        final changes = StreamController<CheckoutState>();
        addTearDown(changes.close);
        await pump(tester, state: _full(), changes: changes.stream);

        // Act
        await emitOutcome(
          tester,
          changes,
          CheckoutOutcome.failed,
          base: _full(options: null, times: CheckoutLoad.failed),
        );

        // Assert
        expect(find.text(_timesFailed), findsWidgets);
      });

      testWidgets('should say the prices could not update when the ask '
          'failed on the bill', (tester) async {
        // Arrange
        final changes = StreamController<CheckoutState>();
        addTearDown(changes.close);
        await pump(tester, state: _full(), changes: changes.stream);

        // Act
        await emitOutcome(
          tester,
          changes,
          CheckoutOutcome.failed,
          base: _full(
            method: CheckoutMethod.pickup,
            pricing: CheckoutLoad.failed,
          ),
        );

        // Assert
        expect(find.text(_priceError), findsWidgets);
      });

      testWidgets('should send the order when a cash order is confirmed', (
        tester,
      ) async {
        // Arrange
        final changes = StreamController<CheckoutState>();
        addTearDown(changes.close);
        await pump(tester, state: _full(), changes: changes.stream);

        // Act
        await emitOutcome(tester, changes, CheckoutOutcome.confirmed);

        // Assert
        verify(
          () => sendBloc.add(
            OrderSendRequested(
              uid: 'u1',
              cart: _cart,
              preview: _bill().preview,
              draft: _full().draft,
              options: _options(),
            ),
          ),
        ).called(1);
      });
    });

    group('sending', () {
      late StreamController<OrderSendState> sends;
      late StreamController<CheckoutState> changes;
      late StreamController<CartState> carts;
      late StreamController<AuthState> auth;

      setUp(() {
        sends = StreamController<OrderSendState>.broadcast();
        changes = StreamController<CheckoutState>.broadcast();
        carts = StreamController<CartState>.broadcast();
        auth = StreamController<AuthState>.broadcast();
        addTearDown(() {
          unawaited(sends.close());
          unawaited(changes.close());
          unawaited(carts.close());
          unawaited(auth.close());
        });
      });

      /// The page at 360 × 640 on [state], following [sends] and [changes].
      Future<void> pumpSending(
        WidgetTester tester, {
        CheckoutState? state,
        OrderSendState send = const OrderSendIdle(),
        DeliveryPlaceState place = const DeliveryPlaceState(),
        AddressesState addresses = const AddressesState(uid: 'u1'),
        bool reduceMotion = true,
      }) => pump(
        tester,
        state: state ?? _full(),
        changes: changes.stream,
        place: place,
        addresses: addresses,
        cartChanges: carts.stream,
        authChanges: auth.stream,
        send: send,
        sendChanges: sends.stream,
        size: const Size(360, 640),
        reduceMotion: reduceMotion,
      );

      /// Frames with no time between them: a scroll with no motion is done.
      Future<void> frames(WidgetTester tester) async {
        for (var i = 0; i < 4; i++) {
          await tester.pump();
        }
      }

      /// Whether all of [finder] is inside the scroll of the page.
      bool isShown(WidgetTester tester, Finder finder) {
        final view = tester.getRect(find.byType(SingleChildScrollView).first);
        final rect = tester.getRect(finder);
        return rect.top >= view.top && rect.bottom <= view.bottom;
      }

      Future<void> scrollToBottom(WidgetTester tester) async {
        await tester.drag(
          find.byType(SingleChildScrollView).first,
          const Offset(0, -4000),
        );
        await settle(tester);
      }

      Finder inFooter(String text) => find.descendant(
        of: find.byType(CheckoutFooter),
        matching: find.text(text),
      );

      Finder inSnackbar(String text) =>
          find.descendant(of: find.byType(SnackBar), matching: find.text(text));

      final changeAlert = find.descendant(
        of: find.byType(CheckoutChangeAlerts),
        matching: find.byType(InlineAlert),
      );

      Future<void> tapFooter(WidgetTester tester) async {
        await tester.tap(
          find.descendant(
            of: find.byType(CheckoutFooter),
            matching: find.byType(HikaButton),
          ),
        );
        await settle(tester);
      }

      group('variants', () {
        testWidgets('should show the spinner with its text and take no tap on '
            'a part while the order is on its way (sending)', (tester) async {
          // Arrange
          await pumpSending(tester, send: const OrderSending());

          // Act
          await tester.tap(find.text(_pickup), warnIfMissed: false);
          await settle(tester);

          // Assert
          expect(inFooter(_sending), findsWidgets);
          verifyNever(() => bloc.add(any(that: isA<CheckoutMethodChosen>())));
        });

        testWidgets('should send no second tap when the button is tapped '
            'while the order is on its way', (tester) async {
          // Arrange
          await pumpSending(tester, send: const OrderSending());

          // Act
          await tapFooter(tester);

          // Assert
          verifyNever(() => bloc.add(const CheckoutConfirmTapped()));
        });

        testWidgets('should take no tap on a part while the app checks the '
            'order', (tester) async {
          // Arrange
          await pumpSending(tester, send: const OrderSendChecking());

          // Act
          await tester.ensureVisible(find.text(_payVodafone));
          await tester.pump();
          await tester.tap(find.text(_payVodafone), warnIfMissed: false);
          await settle(tester);

          // Assert
          expect(inFooter(_checking), findsWidgets);
          verifyNever(() => bloc.add(any(that: isA<CheckoutPaymentChosen>())));
        });

        testWidgets('should show the checking alert on the screen when the '
            'answer is late (cnetcheck)', (tester) async {
          // Arrange
          await pumpSending(tester);
          expect(find.text(_checkingTitle), findsNothing);

          // Act
          sends.add(const OrderSendChecking());
          await frames(tester);

          // Assert
          expect(isShown(tester, find.text(_checkingTitle)), isTrue);
          expect(inFooter(_checking), findsWidgets);
        });

        testWidgets('should show the missing alert on the screen with the '
            'retry when the order is not there (cnetfail)', (tester) async {
          // Arrange
          await pumpSending(tester);

          // Act
          sends.add(const OrderSendMissing(isWatched: true));
          await frames(tester);

          // Assert
          expect(isShown(tester, find.text(_missingTitle)), isTrue);
          expect(inFooter(_retry), findsOneWidget);
        });

        testWidgets('should show the gray alert on the screen when the '
            'connection went after the order was sent', (tester) async {
          // Arrange
          await pumpSending(tester);

          // Act
          sends.add(const OrderSendUnknown());
          await frames(tester);

          // Assert
          expect(isShown(tester, find.text(_unknownMessage)), isTrue);
          expect(inFooter(_retry), findsOneWidget);
        });

        for (final (name, send) in [
          ('unknown', const OrderSendUnknown()),
          ('missing', const OrderSendMissing(isWatched: true)),
        ]) {
          testWidgets('should tap the button again when the retry is tapped '
              'in $name', (tester) async {
            // Arrange
            await pumpSending(tester, send: send);

            // Act
            await tapFooter(tester);

            // Assert
            verify(() => bloc.add(const CheckoutConfirmTapped())).called(1);
          });
        }

        testWidgets('should show the offline snackbar whose retry sends when '
            'the tap was offline (offline)', (tester) async {
          // Arrange
          await pumpSending(tester);
          sends.add(
            const OrderSendRejected(reason: OrderRejection.offline, seq: 1),
          );
          await settle(tester);
          expect(inSnackbar(_offline), findsOneWidget);

          // Act
          await tester.tap(inSnackbar(_retry));
          await settle(tester);
          changes.add(
            _full().copyWith(
              outcome: (kind: CheckoutOutcome.confirmed, seq: 1),
            ),
          );
          await settle(tester);

          // Assert
          verify(() => bloc.add(const CheckoutConfirmTapped())).called(1);
          verify(() => sendBloc.add(any(that: isA<OrderSendRequested>())))
              .called(1);
        });

        testWidgets('should do nothing when the offline retry is tapped after '
            'the page was closed', (tester) async {
          // Arrange
          await pumpSending(tester);
          sends.add(
            const OrderSendRejected(reason: OrderRejection.offline, seq: 1),
          );
          await settle(tester);

          // Act
          router.pop();
          await settle(tester);
          await tester.tap(inSnackbar(_retry));
          await settle(tester);

          // Assert
          verifyNever(() => bloc.add(const CheckoutConfirmTapped()));
          expect(tester.takeException(), isNull);
        });

        testWidgets('should say the order could not be sent with its retry '
            'when it surely failed (senderror)', (tester) async {
          // Arrange
          await pumpSending(tester);
          sends.add(
            const OrderSendRejected(reason: OrderRejection.failed, seq: 1),
          );
          await settle(tester);
          expect(inSnackbar(_sendFailed), findsOneWidget);

          // Act
          await tester.tap(inSnackbar(_retry));
          await settle(tester);

          // Assert
          verify(() => bloc.add(const CheckoutConfirmTapped())).called(1);
        });

        for (final (name, send) in [
          ('sending', const OrderSending()),
          ('cnetfail', const OrderSendMissing(isWatched: true)),
        ]) {
          testWidgets('should not overflow at 360 by 640 with 130 percent '
              'font when the variant is $name', (tester) async {
            // Arrange
            await pump(
              tester,
              state: _full().copyWith(
                changes: [
                  PriceChanged(key: _pizza.key, oldPrice: 160, newPrice: 170),
                  const FeeChanged(oldFee: 20, newFee: 25),
                ],
              ),
              send: send,
              size: const Size(360, 640),
              textScale: 1.3,
            );

            // Act
            await scrollToBottom(tester);

            // Assert
            expect(tester.takeException(), isNull);
            expect(find.byType(CheckoutFooter), findsOneWidget);
          });
        }
      });

      group('back', () {
        Future<void> pressBack(WidgetTester tester) async {
          await Navigator.of(tester.element(find.text(_title))).maybePop();
          await settle(tester);
        }

        testWidgets('should stay when back is pressed while the order is on '
            'its way', (tester) async {
          // Arrange
          await pumpSending(tester, send: const OrderSending());

          // Act
          await pressBack(tester);

          // Assert
          expect(find.text(_title), findsOneWidget);
        });

        for (final (name, send) in [
          ('checking', const OrderSendChecking()),
          ('idle', const OrderSendIdle()),
          ('unknown', const OrderSendUnknown()),
          ('missing', const OrderSendMissing(isWatched: true)),
          (
            'rejected',
            const OrderSendRejected(reason: OrderRejection.failed, seq: 1),
          ),
          ('changed', _changed()),
          (
            'refused',
            const OrderSendRefused(refusal: ProfileMissing(), seq: 1),
          ),
          ('arrived and not watched', _arrived(isWatched: false)),
        ]) {
          testWidgets('should go back when back is pressed in $name', (
            tester,
          ) async {
            // Arrange
            await pumpSending(tester, send: send);

            // Act
            await pressBack(tester);

            // Assert
            expect(find.text(_openText), findsOneWidget);
            expect(find.text(_title), findsNothing);
          });
        }

        testWidgets('should tell the app the page was left when it closes', (
          tester,
        ) async {
          // Arrange
          await pumpSending(tester, send: const OrderSendChecking());

          // Act
          await pressBack(tester);

          // Assert
          verify(() => sendBloc.add(const OrderSendLeft())).called(1);
        });

        testWidgets('should tell the app a page opened when it opens', (
          tester,
        ) async {
          // Arrange + Act
          await pumpSending(tester);

          // Assert
          verify(() => sendBloc.add(const OrderSendOpened())).called(1);
        });
      });

      group('changed', () {
        testWidgets('should give the answer to the page and outdate the cart '
            'bill and its fee when the order changed', (tester) async {
          // Arrange
          await pumpSending(tester);

          // Act
          sends.add(_changed());
          await settle(tester);

          // Assert
          verify(
            () => bloc.add(
              CheckoutAnswerReceived(
                request: _request(),
                answer: _changed().answer,
              ),
            ),
          ).called(1);
          verify(() => cartPageBloc.add(const CartBillOutdated())).called(1);
          verify(() => cartPageBloc.add(const CartFeeChangeSeen())).called(1);
        });

        testWidgets('should read the config once, after the answer, when the '
            'server refused the time', (tester) async {
          // Arrange
          await pumpSending(tester);
          clearInteractions(bloc);
          final answer = _changed(time: TimeLostReason.closed);

          // Act
          sends.add(answer);
          await settle(tester);

          // Assert
          verifyInOrder([
            () => bloc.add(
              CheckoutAnswerReceived(
                request: answer.request,
                answer: answer.answer,
              ),
            ),
            () => bloc.add(const CheckoutConfigAsked()),
          ]);
          verifyNoMoreAdded();
          refreshOf(configBloc).done!.complete();
          await settle(tester);
          verify(() => bloc.add(CheckoutConfigChanged(_config()))).called(1);
        });

        testWidgets('should go on with the config it knows when the read takes '
            'over 10 seconds', (tester) async {
          // Arrange
          await pumpSending(tester);
          clearInteractions(bloc);

          // Act
          sends.add(_changed(time: TimeLostReason.closed));
          await settle(tester);
          await tester.pump(const Duration(seconds: 10));

          // Assert
          verify(() => bloc.add(CheckoutConfigChanged(_config()))).called(1);
        });

        testWidgets('should not read the config when the time is still '
            'there', (tester) async {
          // Arrange
          await pumpSending(tester);

          // Act
          sends.add(_changed());
          await settle(tester);

          // Assert
          verifyNever(
            () => configBloc.add(any(that: isA<AppConfigRefreshed>())),
          );
        });

        for (final (name, change, state, shown, fromBottom) in [
          (
            'cprice',
            PriceChanged(key: _pizza.key, oldPrice: 160, newPrice: 170),
            _full(),
            changeAlert,
            false,
          ),
          ('cout', LineOut(key: _sauce.key), _full(), changeAlert, false),
          (
            'cfee',
            const FeeChanged(oldFee: 20, newFee: 25),
            _full(),
            changeAlert,
            false,
          ),
          (
            'ccode',
            const DiscountChanged(discount: 40),
            _full(),
            changeAlert,
            false,
          ),
          (
            'cbalance',
            const BalanceChanged(state: null),
            _full(),
            changeAlert,
            false,
          ),
          (
            'cinstant',
            const TimeLost(TimeLostReason.asapEnded),
            _full(time: const NoTime(lost: TimeLostReason.asapEnded)),
            find.text(_asapEnded),
            true,
          ),
          (
            'cslot',
            const TimeLost(TimeLostReason.slotGone),
            _full(time: const NoTime(lost: TimeLostReason.slotGone)),
            find.text(_slotGone),
            true,
          ),
          (
            'carea',
            const AreaClosedNow(),
            _full(options: _options(place: PlaceState.closed)),
            find.text(l10n.cartAreaClosed(_station.name)),
            true,
          ),
          (
            'callout',
            LineOut(key: _pizza.key),
            _full(bill: _bill(allOut: true)),
            find.text(_allOut),
            false,
          ),
        ]) {
          testWidgets('should jump to its alert once the times are there when '
              'the answer is $name', (tester) async {
            // Arrange
            await pumpSending(
              tester,
              place: name == 'carea'
                  ? _placeIn(_closedStation)
                  : _placeIn(_station),
            );
            if (fromBottom) await scrollToBottom(tester);

            // Act
            sends.add(_changed());
            changes.add(state.copyWith(changes: [change]));
            await frames(tester);

            // Assert
            expect(shown, findsOneWidget);
            expect(isShown(tester, shown), isTrue);
          });
        }

        testWidgets('should wait for the times before it shows the first '
            'alert', (tester) async {
          // Arrange
          const change = FeeChanged(oldFee: 20, newFee: 25);
          await pumpSending(tester);
          sends.add(_changed());

          // Act
          changes.add(
            _full(
              options: null,
              times: CheckoutLoad.loading,
            ).copyWith(changes: const [change]),
          );
          await frames(tester);
          expect(isShown(tester, changeAlert), isFalse);
          changes.add(_full().copyWith(changes: const [change]));
          await frames(tester);

          // Assert
          expect(isShown(tester, changeAlert), isTrue);
        });

        testWidgets('should show the first alert on the screen when two '
            'parts changed', (tester) async {
          // Arrange
          await pumpSending(tester);
          await scrollToBottom(tester);

          // Act
          sends.add(_changed());
          changes.add(
            _full(time: const NoTime(lost: TimeLostReason.asapEnded)).copyWith(
              changes: [
                const TimeLost(TimeLostReason.asapEnded),
                PriceChanged(key: _pizza.key, oldPrice: 160, newPrice: 170),
              ],
            ),
          );
          await frames(tester);

          // Assert
          expect(isShown(tester, find.text(_asapEnded)), isTrue);
        });

        testWidgets('should move to the alert over the slow motion when '
            'motion is on', (tester) async {
          // Arrange
          await pumpSending(tester, reduceMotion: false);
          sends.add(_changed());

          // Act
          changes.add(
            _full().copyWith(
              changes: const [FeeChanged(oldFee: 20, newFee: 25)],
            ),
          );
          await frames(tester);
          final isShownAtOnce = isShown(tester, changeAlert);
          await tester.pump(HikaMotion.slowIn);
          await tester.pump();

          // Assert
          expect(isShownAtOnce, isFalse);
          expect(isShown(tester, changeAlert), isTrue);
        });

        testWidgets('should show the alert of a lost transfer with the method '
            'that was sent', (tester) async {
          // Arrange
          await pumpSending(tester);

          // Act
          sends.add(_changed(payment: PaymentMethod.vodafoneCash));
          changes.add(
            _full().copyWith(
              changes: const [TransferLost(TransferLostReason.methodOff)],
              sentPayment: PaymentMethod.vodafoneCash,
            ),
          );
          await frames(tester);

          // Assert
          expect(
            find.text(l10n.changeTransferOff(l10n.payVodafone)),
            findsOneWidget,
          );
        });

        testWidgets('should keep the alert of a lost transfer when the last '
            'answer is dropped by a choice', (tester) async {
          // Arrange
          await pumpSending(
            tester,
            state: _full().copyWith(
              changes: const [TransferLost(TransferLostReason.methodOff)],
              sentPayment: PaymentMethod.vodafoneCash,
            ),
            send: _changed(payment: PaymentMethod.vodafoneCash),
          );

          // Act: a time chosen sends `OrderSendDismissed`, which goes idle.
          sends.add(const OrderSendIdle());
          await frames(tester);

          // Assert
          expect(
            find.text(l10n.changeTransferOff(l10n.payVodafone)),
            findsOneWidget,
          );
        });
      });

      group('choices', () {
        testWidgets('should drop the last answer when the method is chosen', (
          tester,
        ) async {
          // Arrange
          await pumpSending(tester);

          // Act
          await tester.tap(find.text(_pickup));
          await settle(tester);

          // Assert
          verify(() => sendBloc.add(const OrderSendDismissed())).called(1);
        });

        testWidgets('should drop the last answer when the payment is chosen', (
          tester,
        ) async {
          // Arrange
          await pumpSending(tester);

          // Act
          await tapShown(tester, find.text(_payVodafone));

          // Assert
          verify(() => sendBloc.add(const OrderSendDismissed())).called(1);
        });

        testWidgets('should drop the last answer when another address is '
            'chosen', (tester) async {
          // Arrange
          final places = StreamController<DeliveryPlaceState>();
          addTearDown(places.close);
          await pump(
            tester,
            state: _full(),
            placeChanges: places.stream,
            sendChanges: sends.stream,
          );

          // Act
          places.add(_placeIn(_market));
          await settle(tester);

          // Assert
          verify(() => sendBloc.add(const OrderSendDismissed())).called(1);
        });
      });

      group('arrived', () {
        testWidgets('should open the confirmation in place of the page when '
            'the order arrived with the same cart', (tester) async {
          // Arrange
          await pumpSending(tester, send: const OrderSending());

          // Act
          sends.add(_arrived());
          await settle(tester);

          // Assert
          expect(placed, [('o1', 1024)]);
        });

        testWidgets('should not open the confirmation when the order arrived '
            'with another cart', (tester) async {
          // Arrange
          await pumpSending(tester, send: const OrderSending());

          // Act
          sends.add(_arrived(cart: Cart(lines: [_sauce])));
          await settle(tester);

          // Assert
          expect(placed, isEmpty);
          expect(find.text(_title), findsOneWidget);
        });

        testWidgets('should not open the confirmation when the page did not '
            'watch the order', (tester) async {
          // Arrange
          await pumpSending(tester);

          // Act
          sends.add(_arrived(isWatched: false));
          await settle(tester);

          // Assert
          expect(placed, isEmpty);
        });

        testWidgets('should open the confirmation once and not go home when '
            'the cart is emptied after the order arrived', (tester) async {
          // Arrange
          await pumpSending(tester, send: const OrderSending());

          // Act
          sends.add(_arrived());
          carts.add(const CartState(uid: 'u1'));
          // Not settled: the spinner of the button stays while the order
          // replaces the page.
          await settle(tester);
          await settle(tester);

          // Assert
          expect(placed, [('o1', 1024)]);
          expect(find.text(_title), findsOneWidget);
        });

        testWidgets('should go home when the cart is emptied in another way', (
          tester,
        ) async {
          // Arrange
          await pumpSending(tester);

          // Act
          carts.add(const CartState(uid: 'u1'));
          await tester.pumpAndSettle();

          // Assert
          expect(find.text(_openText), findsOneWidget);
          expect(find.text(_title), findsNothing);
        });

        testWidgets('should stay when the cart of the account could not be '
            'read', (tester) async {
          // Arrange
          await pumpSending(tester);

          // Act
          carts.add(const CartState(uid: 'u1', loadFailed: true));
          await tester.pumpAndSettle();

          // Assert
          expect(find.text(_title), findsOneWidget);
        });

        testWidgets('should open the confirmation only after the sheet over '
            'the page closes', (tester) async {
          // Arrange
          await pumpSending(tester);
          await tapShown(tester, inPart<CheckoutPhonePart>(find.text(_change)));

          // Act
          sends.add(_arrived());
          await settle(tester);
          expect(placed, isEmpty);
          Navigator.of(tester.element(find.text(_phoneSheetTitle))).pop();
          await settle(tester);

          // Assert
          expect(placed, [('o1', 1024)]);
        });

        testWidgets('should raise no error and leave the found order to the '
            'shell when the session is lost while sending', (tester) async {
          // Arrange
          await pumpSending(tester, send: const OrderSending());

          // Act
          auth
            ..add(const AuthGuest(sessionLost: true))
            ..add(const AuthGuest());
          carts.add(const CartState());
          sends.add(const OrderSendIdle());
          await settle(tester);
          auth.add(_signedIn);
          carts.add(CartState(uid: 'u1', cart: _cart));
          sends.add(_arrived(isWatched: false));
          await settle(tester);
          carts.add(const CartState(uid: 'u1'));
          await tester.pumpAndSettle();

          // Assert
          expect(tester.takeException(), isNull);
          expect(placed, isEmpty);
          expect(find.text(_openText), findsOneWidget);
        });
      });

      group('refused', () {
        testWidgets('should open the phone step and send nothing again when '
            'the account has no profile', (tester) async {
          // Arrange
          await pumpSending(tester);

          // Act
          sends.add(const OrderSendRefused(refusal: ProfileMissing(), seq: 1));
          await settle(tester);

          // Assert
          expect(phoneSteps, 1);
          verify(() => bloc.add(const CheckoutPhoneAsked())).called(1);
          verifyNever(() => sendBloc.add(any(that: isA<OrderSendRequested>())));
        });

        for (final (name, refusal, text) in [
          ('under maintenance', const UnderMaintenance(), _maintenanceText),
          ('too old', const UpdateNeeded(), _updateText),
        ]) {
          testWidgets('should read the config first and then open its page '
              'when the app is $name', (tester) async {
            // Arrange
            await pumpSending(tester);
            sends.add(OrderSendRefused(refusal: refusal, seq: 1));
            await settle(tester);
            final refresh = refreshOf(configBloc);
            expect(find.text(text), findsNothing);

            // Act
            refresh.done!.complete();
            await settle(tester);
            await settle(tester);

            // Assert
            expect(find.text(text), findsOneWidget);
          });
        }

        testWidgets('should say the address is gone and open the place sheet '
            'when the address was deleted', (tester) async {
          // Arrange
          await pumpSending(tester, addresses: _addressList);

          // Act
          sends.add(const OrderSendRefused(refusal: AddressGone(), seq: 1));
          await settle(tester);

          // Assert
          expect(inSnackbar(_addressGone), findsOneWidget);
          expect(find.text(_placeTitle), findsOneWidget);
        });
      });
    });

    group('connection', () {
      testWidgets('should forward the connection when it changes', (
        tester,
      ) async {
        // Arrange
        final connectionChanges = StreamController<ConnectivityState>();
        addTearDown(connectionChanges.close);
        await pump(
          tester,
          state: _full(),
          connectionChanges: connectionChanges.stream,
        );

        // Act
        connectionChanges.add(const ConnectivityOffline());
        await tester.pump();
        connectionChanges.add(const ConnectivityOnline());
        await tester.pump();

        // Assert
        verify(() => bloc.add(const CheckoutOnlineChanged(false))).called(1);
        verify(() => bloc.add(const CheckoutOnlineChanged(true))).called(1);
      });
    });

    group('branch', () {
      testWidgets('should open the maps link when the map button is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester, state: _full(method: CheckoutMethod.pickup));
        when(() => launcher.openWebPage(any()))
            .thenAnswer((_) async => const ApiSuccess(null));

        // Act
        await tapShown(tester, find.text(_branchMap));

        // Assert
        verify(() => launcher.openWebPage(_mapsUrl)).called(1);
        expect(find.text(_mapsFailed), findsNothing);
      });

      testWidgets('should say the maps could not open when the launch fails', (
        tester,
      ) async {
        // Arrange
        await pump(tester, state: _full(method: CheckoutMethod.pickup));
        when(() => launcher.openWebPage(any()))
            .thenAnswer((_) async => const ApiFailure(LaunchFailure()));

        // Act
        await tapShown(tester, find.text(_branchMap));

        // Assert
        expect(find.text(_mapsFailed), findsOneWidget);
      });

      testWidgets('should say the call could not open when the dial fails', (
        tester,
      ) async {
        // Arrange
        await pump(tester, state: _full(method: CheckoutMethod.pickup));
        when(() => launcher.dial(any()))
            .thenAnswer((_) async => const ApiFailure(LaunchFailure()));

        // Act
        await tapShown(tester, find.text(_branchCall));

        // Assert
        verify(() => launcher.dial(_restaurantPhone)).called(1);
        expect(find.text(_callFailed), findsOneWidget);
      });
    });

    group('leaving', () {
      testWidgets('should go back to the cart when edit cart is tapped', (
        tester,
      ) async {
        // Arrange
        await pump(tester, state: _full());

        // Act
        await tapShown(tester, find.text(_editCart));

        // Assert
        expect(find.text(_openText), findsOneWidget);
        expect(find.text(_title), findsNothing);
      });

      testWidgets('should raise no error when the page is closed with a '
          'sheet open', (tester) async {
        // Arrange
        await pump(tester, state: _full());
        await tapShown(tester, inPart<CheckoutPhonePart>(find.text(_change)));
        expect(find.text(_phoneSheetTitle), findsOneWidget);

        // Act
        router.go('/');
        await settle(tester);

        // Assert
        expect(tester.takeException(), isNull);
        expect(find.text(_title), findsNothing);
        expect(find.text(_openText), findsOneWidget);
        verifyNever(() => bloc.add(any(that: isA<CheckoutPhoneChosen>())));
      });
    });

    group('account', () {
      late StreamController<AuthState> auth;
      late StreamController<CartState> carts;
      late StreamController<DeliveryPlaceState> places;
      late StreamController<CartPageState> pages;

      setUp(() {
        auth = StreamController<AuthState>.broadcast();
        carts = StreamController<CartState>.broadcast();
        places = StreamController<DeliveryPlaceState>.broadcast();
        pages = StreamController<CartPageState>.broadcast();
        addTearDown(() {
          unawaited(auth.close());
          unawaited(carts.close());
          unawaited(places.close());
          unawaited(pages.close());
        });
      });

      Future<void> pumpAccount(WidgetTester tester) => pump(
        tester,
        state: _full(),
        authChanges: auth.stream,
        cartChanges: carts.stream,
        placeChanges: places.stream,
        pageChanges: pages.stream,
      );

      /// Firebase drops the session: the account goes, then the shell marks
      /// it as seen, and the cart is a guest's.
      Future<void> loseSession(WidgetTester tester) async {
        auth
          ..add(const AuthGuest(sessionLost: true))
          ..add(const AuthGuest());
        carts.add(const CartState());
        await settle(tester);
      }

      /// The same account signs in again, and its cart is loaded again.
      Future<void> signInAgain(WidgetTester tester) async {
        auth.add(_signedIn);
        carts.add(CartState(uid: 'u1', cart: _cart));
        await settle(tester);
      }

      testWidgets('should keep the page when the session is lost', (
        tester,
      ) async {
        // Arrange
        await pumpAccount(tester);

        // Act
        await loseSession(tester);

        // Assert
        expect(find.text(_title), findsOneWidget);
        expect(find.text(_asap), findsOneWidget);
        expect(find.text(_openText), findsNothing);
      });

      testWidgets('should forward nothing to the bloc while the session is '
          'lost', (tester) async {
        // Arrange
        await pumpAccount(tester);
        await loseSession(tester);
        clearInteractions(bloc);

        // Act
        places.add(_placeIn(_market));
        pages.add(_priced(isChecking: true));
        _leaveAndReturn.forEach(tester.binding.handleAppLifecycleStateChanged);
        await settle(tester);

        // Assert
        verifyNever(() => bloc.add(any()));
      });

      testWidgets('should ask the times again when the same account comes '
          'back', (tester) async {
        // Arrange
        await pumpAccount(tester);
        await loseSession(tester);

        // Act
        await signInAgain(tester);

        // Assert
        verify(() => bloc.add(const CheckoutTimesAsked())).called(1);
      });

      testWidgets('should open the cart for its bill when the cart of the '
          'same account is back', (tester) async {
        // Arrange
        await pumpAccount(tester);
        await loseSession(tester);

        // Act
        await signInAgain(tester);

        // Assert
        verify(
          () => cartPageBloc.add(
            CartPageOpened(uid: 'u1', cart: _cart, online: true),
          ),
        ).called(1);
      });

      testWidgets('should not open the cart when its account is back before '
          'the session is', (tester) async {
        // Arrange
        await pumpAccount(tester);
        await loseSession(tester);

        // Act
        carts.add(CartState(uid: 'u1', cart: _cart));
        await settle(tester);

        // Assert
        verifyNever(() => cartPageBloc.add(any(that: isA<CartPageOpened>())));
      });

      testWidgets('should forward the place again when the same account is '
          'back', (tester) async {
        // Arrange
        await pumpAccount(tester);
        await loseSession(tester);
        await signInAgain(tester);

        // Act
        places.add(_placeIn(_market));
        await settle(tester);

        // Assert
        verify(() => bloc.add(any(that: isA<CheckoutPlaceChanged>())))
            .called(1);
      });

      testWidgets('should ask for the account instead of the tap while the '
          'session is lost', (tester) async {
        // Arrange
        await pumpAccount(tester);
        await loseSession(tester);

        // Act
        await tester.tap(find.text(_confirm));
        await settle(tester);

        // Assert
        expect(find.text(_authText), findsOneWidget);
        verifyNever(() => bloc.add(const CheckoutConfirmTapped()));
      });

      testWidgets('should ask for the account instead of the offline retry '
          'when the session is lost after the snackbar', (tester) async {
        // Arrange
        final changes = StreamController<CheckoutState>();
        addTearDown(changes.close);
        await pump(
          tester,
          state: _full(),
          changes: changes.stream,
          authChanges: auth.stream,
          cartChanges: carts.stream,
          placeChanges: places.stream,
          pageChanges: pages.stream,
        );
        changes.add(
          _full().copyWith(outcome: (kind: CheckoutOutcome.offline, seq: 1)),
        );
        await settle(tester);
        await loseSession(tester);

        // Act
        await tester.tap(find.text(_retry));
        await settle(tester);

        // Assert
        expect(find.text(_authText), findsOneWidget);
        verifyNever(() => bloc.add(const CheckoutConfirmTapped()));
      });

      testWidgets('should send the tap when the same account signs in from '
          'the button', (tester) async {
        // Arrange
        await pumpAccount(tester);
        await loseSession(tester);
        await tester.tap(find.text(_confirm));
        await settle(tester);

        // Act
        await signInAgain(tester);
        router.pop(true);
        await settle(tester);

        // Assert
        expect(find.text(_title), findsOneWidget);
        verify(() => bloc.add(const CheckoutConfirmTapped())).called(1);
      });

      testWidgets('should go home when another account signs in', (
        tester,
      ) async {
        // Arrange
        await pumpAccount(tester);
        await loseSession(tester);

        // Act
        auth.add(_otherSignedIn);
        // The page moves out.
        await tester.pumpAndSettle();

        // Assert
        expect(find.text(_openText), findsOneWidget);
        expect(find.text(_title), findsNothing);
      });

      testWidgets('should go home when the customer signs out', (tester) async {
        // Arrange
        await pumpAccount(tester);

        // Act
        auth.add(const AuthGuest());
        carts.add(const CartState());
        // The page moves out.
        await tester.pumpAndSettle();

        // Assert
        expect(find.text(_openText), findsOneWidget);
        expect(find.text(_title), findsNothing);
      });

      testWidgets('should go home only after the page over it closes when '
          'another account signs in there', (tester) async {
        // Arrange
        await pumpAccount(tester);
        await loseSession(tester);
        await tester.tap(find.text(_confirm));
        await settle(tester);

        // Act
        auth.add(_otherSignedIn);
        await settle(tester);
        expect(find.text(_authText), findsOneWidget);
        expect(find.text(_openText), findsNothing);
        router.pop(true);
        // Auth moves out, then the page.
        await tester.pumpAndSettle();

        // Assert
        expect(find.text(_openText), findsOneWidget);
        expect(find.text(_title), findsNothing);
        verifyNever(() => bloc.add(const CheckoutConfirmTapped()));
      });
    });

    group('transfer', () {
      const waitingTitle = 'يوجد طلب في انتظار التحويل';
      const continuePayment = 'متابعة الدفع';
      const cancelOld = 'إلغاء الطلب السابق';
      const cancelledOld = 'ألغي الطلب السابق';

      /// The earlier order `o0` of the account, waiting for its transfer.
      const waitingOrder = WaitingTransferState(
        uid: 'u1',
        orderId: 'o0',
        load: TransferLoad.ready,
      );

      late StreamController<OrderSendState> sends;
      late StreamController<CheckoutState> changes;
      late StreamController<TransferActionState> actions;
      late StreamController<ConnectivityState> connections;

      setUp(() {
        sends = StreamController<OrderSendState>.broadcast();
        changes = StreamController<CheckoutState>.broadcast();
        actions = StreamController<TransferActionState>.broadcast();
        connections = StreamController<ConnectivityState>.broadcast();
        addTearDown(() {
          unawaited(sends.close());
          unawaited(changes.close());
          unawaited(actions.close());
          unawaited(connections.close());
        });
      });

      /// A Vodafone Cash order on [method].
      CheckoutState transferOn([
        CheckoutMethod method = CheckoutMethod.delivery,
      ]) => _full(method: method, payment: PaymentMethod.vodafoneCash);

      /// The page with its transfer way, on [state].
      Future<void> pumpTransfer(
        WidgetTester tester, {
        CheckoutState? state,
        WaitingTransferState waiting = const WaitingTransferState(),
      }) => pump(
        tester,
        state: state ?? transferOn(),
        changes: changes.stream,
        sendChanges: sends.stream,
        connectionChanges: connections.stream,
        waiting: waiting,
        actionChanges: actions.stream,
      );

      /// The bloc confirms the tap number [seq] on [state].
      Future<void> confirm(
        WidgetTester tester, {
        CheckoutState? state,
        int seq = 1,
      }) async {
        changes.add(
          (state ?? transferOn()).copyWith(
            outcome: (kind: CheckoutOutcome.confirmed, seq: seq),
          ),
        );
        await settle(tester);
      }

      /// Opens the sheet of `o0` by a tap that finds it waiting.
      Future<void> openSheet(
        WidgetTester tester, {
        CheckoutState? state,
      }) async {
        await pumpTransfer(tester, state: state, waiting: waitingOrder);
        await confirm(tester, state: state);
        expect(find.text(waitingTitle), findsOneWidget);
      }

      /// «إلغاء الطلب السابق», and the server cancels the order.
      Future<void> cancelEarlier(WidgetTester tester) async {
        await tester.tap(find.text(cancelOld));
        await tester.pump();
        actions.add(const TransferActionDone(TransferActionKind.cancel, 1));
        await settle(tester);
      }

      void verifyNothingSent() =>
          verifyNever(() => sendBloc.add(any(that: isA<OrderSendRequested>())));

      testWidgets('should send the transfer order when it is confirmed and no '
          'order waits', (tester) async {
        // Arrange
        await pumpTransfer(tester);

        // Act
        await confirm(tester);

        // Assert
        verify(
          () => sendBloc.add(
            OrderSendRequested(
              uid: 'u1',
              cart: _cart,
              preview: _bill().preview,
              draft: transferOn().draft,
              options: _options(),
            ),
          ),
        ).called(1);
        expect(find.text(waitingTitle), findsNothing);
      });

      testWidgets('should open the sheet of the waiting order and send '
          'nothing when an order of the account is known to wait', (
        tester,
      ) async {
        // Arrange
        await pumpTransfer(tester, waiting: waitingOrder);

        // Act
        await confirm(tester);

        // Assert
        expect(find.text(waitingTitle), findsOneWidget);
        expect(find.text(continuePayment), findsOneWidget);
        verifyNothingSent();
      });

      testWidgets('should send the order when the read of the waiting order '
          'failed', (tester) async {
        // Arrange
        await pumpTransfer(
          tester,
          waiting: const WaitingTransferState(
            uid: 'u1',
            orderId: 'o0',
            load: TransferLoad.failed,
          ),
        );

        // Act
        await confirm(tester);

        // Assert
        verify(() => sendBloc.add(any(that: isA<OrderSendRequested>())))
            .called(1);
        expect(find.text(waitingTitle), findsNothing);
      });

      testWidgets('should send the order when the followed order does not '
          'wait any more', (tester) async {
        // Arrange
        await pumpTransfer(
          tester,
          waiting: const WaitingTransferState(
            uid: 'u1',
            orderId: 'o0',
            load: TransferLoad.ready,
            end: TransferDropped('o0'),
          ),
        );

        // Act
        await confirm(tester);

        // Assert
        verify(() => sendBloc.add(any(that: isA<OrderSendRequested>())))
            .called(1);
        expect(find.text(waitingTitle), findsNothing);
      });

      testWidgets('should send the order when the waiting order is of another '
          'account', (tester) async {
        // Arrange
        await pumpTransfer(
          tester,
          waiting: const WaitingTransferState(
            uid: 'u2',
            orderId: 'o0',
            load: TransferLoad.ready,
          ),
        );

        // Act
        await confirm(tester);

        // Assert
        verify(() => sendBloc.add(any(that: isA<OrderSendRequested>())))
            .called(1);
      });

      testWidgets('should send a cash order when an order waits for its '
          'transfer', (tester) async {
        // Arrange
        await pumpTransfer(tester, state: _full(), waiting: waitingOrder);

        // Act
        await confirm(tester, state: _full());

        // Assert
        verify(() => sendBloc.add(any(that: isA<OrderSendRequested>())))
            .called(1);
        expect(find.text(waitingTitle), findsNothing);
      });

      testWidgets('should follow the waiting order and open its sheet when '
          'the server says one waits', (tester) async {
        // Arrange
        await pumpTransfer(tester);

        // Act
        sends.add(
          const OrderSendRefused(
            refusal: TransferWaiting(orderId: 'o0'),
            seq: 1,
          ),
        );
        await settle(tester);

        // Assert
        verify(() => waitingBloc.add(const TransferFollowed('o0'))).called(1);
        expect(find.text(waitingTitle), findsOneWidget);
      });

      testWidgets('should open one sheet when the tap is confirmed twice '
          'while an order waits', (tester) async {
        // Arrange
        await openSheet(tester);

        // Act
        await confirm(tester, seq: 2);

        // Assert
        expect(find.text(waitingTitle), findsOneWidget);
        expect(actionsMade, 1);
        verifyNothingSent();
      });

      testWidgets('should tell the bloc of the sheet the connection when it '
          'opens and when it changes', (tester) async {
        // Arrange
        await openSheet(tester);

        // Act
        connections.add(const ConnectivityOffline());
        await settle(tester);

        // Assert
        verifyInOrder([
          () => actionBloc.add(const TransferActionOnlineChanged(true)),
          () => actionBloc.add(const TransferActionOnlineChanged(false)),
        ]);
      });

      testWidgets('should open the waiting order in place of the page when '
          'continue is tapped', (tester) async {
        // Arrange
        await openSheet(tester);

        // Act
        await tester.tap(find.text(continuePayment));
        await settle(tester);

        // Assert
        expect(transfers, ['o0']);
        expect(find.text(waitingTitle), findsNothing);
        verifyNothingSent();
        verify(() => actionBloc.close()).called(1);
      });

      testWidgets('should send nothing and price nothing when the sheet is '
          'closed', (tester) async {
        // Arrange
        await openSheet(tester);

        // Act
        await tester.tapAt(const Offset(180, 20));
        await settle(tester);

        // Assert
        expect(find.text(waitingTitle), findsNothing);
        expect(transfers, isEmpty);
        expect(find.text(cancelledOld), findsNothing);
        verifyNothingSent();
        verifyNever(() => cartPageBloc.add(const CartPageRetried()));
        verifyNever(() => cartPageBloc.add(const CartBillOutdated()));
        verify(() => actionBloc.close()).called(1);
      });

      testWidgets('should cancel the waiting order when its button is tapped', (
        tester,
      ) async {
        // Arrange
        await openSheet(tester);

        // Act
        await tester.tap(find.text(cancelOld));
        await tester.pump();

        // Assert
        verify(() => actionBloc.add(const TransferCancelled('o0'))).called(1);
      });

      testWidgets('should price the delivery bill again, say it, and send '
          'nothing when the earlier order was cancelled', (tester) async {
        // Arrange
        await openSheet(tester);

        // Act
        await cancelEarlier(tester);

        // Assert
        expect(find.text(waitingTitle), findsNothing);
        expect(find.text(cancelledOld), findsOneWidget);
        verifyInOrder([
          () => cartPageBloc.add(const CartBillOutdated()),
          () => cartPageBloc.add(const CartPageRetried()),
        ]);
        verifyNever(() => bloc.add(const CheckoutBillOutdated()));
        verifyNothingSent();
        expect(transfers, isEmpty);
      });

      testWidgets('should price the pickup bill again and send nothing when '
          'the earlier order was cancelled on pickup', (tester) async {
        // Arrange
        final pickup = transferOn(CheckoutMethod.pickup);
        await openSheet(tester, state: pickup);

        // Act
        await cancelEarlier(tester);

        // Assert
        expect(find.text(cancelledOld), findsOneWidget);
        verify(() => bloc.add(const CheckoutBillOutdated())).called(1);
        verify(() => cartPageBloc.add(const CartBillOutdated())).called(1);
        verifyNever(() => cartPageBloc.add(const CartPageRetried()));
        verifyNothingSent();
      });

      testWidgets('should show the new total on the button before the next '
          'tap when the balance came back', (tester) async {
        // Arrange
        await openSheet(tester);
        await cancelEarlier(tester);
        final back = CartPreview(
          lines: _bill().preview.lines,
          subtotal: 370,
          code: null,
          codeRule: null,
          freeDelivery: null,
          // The balance is back: 50 off.
          balance: null,
          points: null,
          earn: null,
          deliveryFee: 25,
          delivery: const DeliveryPriced(
            areaId: 'station',
            fee: 25,
            isFree: false,
          ),
          savings: 0,
          total: 345,
        );

        // Act
        changes.add(
          transferOn().copyWith(
            bill: FullBill(preview: back),
            outcome: (kind: CheckoutOutcome.confirmed, seq: 1),
          ),
        );
        await settle(tester);

        // Assert
        expect(footerOf(tester).total, 345);
        verifyNothingSent();
      });

      testWidgets('should send the transfer with a real answer when it is '
          'lost at confirm', (tester) async {
        // Arrange
        await pumpTransfer(tester);
        await confirm(tester);
        final answer = OrderChanged(
          preview: _bill().preview,
          time: null,
          transferOff: TransferLostReason.methodOff,
        );

        // Act
        sends.add(
          OrderSendChanged(
            request: _request(payment: PaymentMethod.vodafoneCash),
            answer: answer,
            seq: 1,
          ),
        );
        await settle(tester);

        // Assert
        verify(() => sendBloc.add(any(that: isA<OrderSendRequested>())))
            .called(1);
        verify(
          () => bloc.add(
            CheckoutAnswerReceived(
              request: _request(payment: PaymentMethod.vodafoneCash),
              answer: answer,
            ),
          ),
        ).called(1);
        verify(() => cartPageBloc.add(const CartBillOutdated())).called(1);
      });

      testWidgets('should open the transfer page in place of the page when a '
          'transfer arrived', (tester) async {
        // Arrange
        await pumpTransfer(tester);

        // Act
        sends.add(_arrived(isTransfer: true));
        await settle(tester);

        // Assert
        expect(transfers, ['o1']);
        expect(placed, isEmpty);
      });

      testWidgets('should open the transfer page when the order was found by '
          'a check', (tester) async {
        // Arrange
        await pumpTransfer(tester);

        // Act
        sends.add(_arrived(isTransfer: null));
        await settle(tester);

        // Assert
        expect(transfers, ['o1']);
        expect(placed, isEmpty);
      });

      testWidgets('should open the confirmation page when a cash order '
          'arrived', (tester) async {
        // Arrange
        await pumpTransfer(tester, state: _full());

        // Act
        sends.add(_arrived());
        await settle(tester);

        // Assert
        expect(placed, [('o1', 1024)]);
        expect(transfers, isEmpty);
      });

      testWidgets('should open nothing when a transfer arrived with another '
          'cart', (tester) async {
        // Arrange
        await pumpTransfer(tester);

        // Act
        sends.add(_arrived(cart: Cart(lines: [_sauce]), isTransfer: true));
        await settle(tester);

        // Assert
        expect(transfers, isEmpty);
        expect(placed, isEmpty);
      });
    });
  });
}
