import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hika_app/core/config/flavor.dart';
import 'package:hika_app/core/dev/design_gallery/design_gallery_page.dart';
import 'package:hika_app/core/di/injection.dart';
import 'package:hika_app/core/error/failure.dart';
import 'package:hika_app/core/l10n/generated/app_localizations.dart';
import 'package:hika_app/core/launcher/url_launcher_service.dart';
import 'package:hika_app/core/presentation/view_status.dart';
import 'package:hika_app/core/result/api_result.dart';
import 'package:hika_app/core/router/account_tab_page.dart';
import 'package:hika_app/core/router/app_router.dart';
import 'package:hika_app/core/router/app_routes.dart';
import 'package:hika_app/core/router/not_found_page.dart';
import 'package:hika_app/core/router/placeholder_tab_page.dart';
import 'package:hika_app/core/router/shell_page.dart';
import 'package:hika_app/core/theme/hika_motion.dart';
import 'package:hika_app/core/theme/hika_theme.dart';
import 'package:hika_app/core/utils/formatters.dart';
import 'package:hika_app/core/widgets/category_circle.dart';
import 'package:hika_app/core/widgets/hika_badge.dart';
import 'package:hika_app/core/widgets/hika_bottom_nav.dart';
import 'package:hika_app/core/widgets/hika_button.dart';
import 'package:hika_app/core/widgets/hika_dropdown_field.dart';
import 'package:hika_app/core/widgets/hika_multiline_field.dart';
import 'package:hika_app/features/address/domain/entities/address.dart';
import 'package:hika_app/features/address/domain/entities/delivery_area.dart';
import 'package:hika_app/features/address/domain/entities/delivery_place.dart';
import 'package:hika_app/features/address/domain/entities/geo_location.dart';
import 'package:hika_app/features/address/domain/repositories/addresses_repository.dart';
import 'package:hika_app/features/address/domain/repositories/delivery_place_repository.dart';
import 'package:hika_app/features/address/domain/usecases/delete_address.dart';
import 'package:hika_app/features/address/domain/usecases/load_delivery_place.dart';
import 'package:hika_app/features/address/domain/usecases/new_address_id.dart';
import 'package:hika_app/features/address/domain/usecases/open_location_settings.dart';
import 'package:hika_app/features/address/domain/usecases/read_location.dart';
import 'package:hika_app/features/address/domain/usecases/save_address.dart';
import 'package:hika_app/features/address/domain/usecases/save_delivery_place.dart';
import 'package:hika_app/features/address/domain/usecases/start_areas_sync.dart';
import 'package:hika_app/features/address/domain/usecases/watch_addresses.dart';
import 'package:hika_app/features/address/domain/usecases/watch_delivery_areas.dart';
import 'package:hika_app/features/address/presentation/bloc/address_form_bloc.dart';
import 'package:hika_app/features/address/presentation/bloc/addresses_bloc.dart';
import 'package:hika_app/features/address/presentation/bloc/areas_bloc.dart';
import 'package:hika_app/features/address/presentation/bloc/delivery_place_bloc.dart';
import 'package:hika_app/features/address/presentation/pages/address_form_page.dart';
import 'package:hika_app/features/address/presentation/pages/addresses_page.dart';
import 'package:hika_app/features/address/presentation/widgets/address_card.dart';
import 'package:hika_app/features/address/presentation/widgets/address_menu_button.dart';
import 'package:hika_app/features/address/presentation/widgets/area_row.dart';
import 'package:hika_app/features/app_config/presentation/bloc/app_config_bloc.dart';
import 'package:hika_app/features/app_config/presentation/bloc/splash_bloc.dart';
import 'package:hika_app/features/app_config/presentation/bloc/welcome_bloc.dart';
import 'package:hika_app/features/app_config/presentation/pages/force_update_page.dart';
import 'package:hika_app/features/app_config/presentation/pages/maintenance_page.dart';
import 'package:hika_app/features/app_config/presentation/pages/splash_page.dart';
import 'package:hika_app/features/app_config/presentation/pages/welcome_page.dart';
import 'package:hika_app/features/auth/domain/entities/app_user.dart';
import 'package:hika_app/features/auth/domain/usecases/get_account_phone.dart';
import 'package:hika_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:hika_app/features/auth/presentation/bloc/phone_bloc.dart';
import 'package:hika_app/features/auth/presentation/bloc/sign_in_bloc.dart';
import 'package:hika_app/features/auth/presentation/pages/auth_page.dart';
import 'package:hika_app/features/auth/presentation/pages/phone_page.dart';
import 'package:hika_app/features/cart/domain/entities/cart.dart';
import 'package:hika_app/features/cart/domain/entities/cart_bill.dart';
import 'package:hika_app/features/cart/domain/entities/cart_line.dart';
import 'package:hika_app/features/cart/domain/entities/cart_preview.dart';
import 'package:hika_app/features/cart/domain/repositories/cart_repository.dart';
import 'package:hika_app/features/cart/domain/usecases/accept_line_prices.dart';
import 'package:hika_app/features/cart/domain/usecases/add_to_cart.dart';
import 'package:hika_app/features/cart/domain/usecases/change_line_qty.dart';
import 'package:hika_app/features/cart/domain/usecases/clear_cart.dart';
import 'package:hika_app/features/cart/domain/usecases/empty_cart.dart';
import 'package:hika_app/features/cart/domain/usecases/load_cart.dart';
import 'package:hika_app/features/cart/domain/usecases/load_last_bill.dart';
import 'package:hika_app/features/cart/domain/usecases/preview_cart.dart';
import 'package:hika_app/features/cart/domain/usecases/replace_line.dart';
import 'package:hika_app/features/cart/domain/usecases/restore_cart.dart';
import 'package:hika_app/features/cart/domain/usecases/return_lines.dart';
import 'package:hika_app/features/cart/domain/usecases/set_promo_code.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_menu_bloc.dart';
import 'package:hika_app/features/cart/presentation/bloc/cart_page_bloc.dart';
import 'package:hika_app/features/cart/presentation/cart_area_listener.dart';
import 'package:hika_app/features/cart/presentation/pages/cart_page.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_bill_card.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_bill_skeleton.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_line_row.dart';
import 'package:hika_app/features/cart/presentation/widgets/cart_place_row.dart';
import 'package:hika_app/features/cart/presentation/widgets/cross_sell_card.dart';
import 'package:hika_app/features/checkout/data/data_sources/checkout_remote_data_source.dart';
import 'package:hika_app/features/checkout/data/repositories/checkout_repository_impl.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_draft.dart';
import 'package:hika_app/features/checkout/domain/entities/checkout_options.dart';
import 'package:hika_app/features/checkout/domain/entities/order_request.dart';
import 'package:hika_app/features/checkout/domain/entities/place_order_result.dart';
import 'package:hika_app/features/checkout/domain/entities/sent_order.dart';
import 'package:hika_app/features/checkout/domain/repositories/checkout_repository.dart';
import 'package:hika_app/features/checkout/domain/repositories/sent_order_repository.dart';
import 'package:hika_app/features/checkout/domain/usecases/check_sent_order.dart';
import 'package:hika_app/features/checkout/domain/usecases/forget_sent_order.dart';
import 'package:hika_app/features/checkout/domain/usecases/get_checkout_options.dart';
import 'package:hika_app/features/checkout/domain/usecases/order_id_for.dart';
import 'package:hika_app/features/checkout/domain/usecases/place_order.dart';
import 'package:hika_app/features/checkout/presentation/bloc/checkout_bloc.dart';
import 'package:hika_app/features/checkout/presentation/bloc/order_send_bloc.dart';
import 'package:hika_app/features/checkout/presentation/pages/checkout_page.dart';
import 'package:hika_app/features/checkout/presentation/sent_order_listener.dart';
import 'package:hika_app/features/checkout/presentation/widgets/checkout_footer.dart';
import 'package:hika_app/features/connectivity/presentation/bloc/connectivity_bloc.dart';
import 'package:hika_app/features/favorites/domain/usecases/set_favorite.dart';
import 'package:hika_app/features/favorites/domain/usecases/watch_is_favorite.dart';
import 'package:hika_app/features/home/domain/entities/home_content.dart';
import 'package:hika_app/features/home/presentation/bloc/home_bloc.dart';
import 'package:hika_app/features/home/presentation/pages/home_page.dart';
import 'package:hika_app/features/menu/domain/entities/meal.dart';
import 'package:hika_app/features/menu/domain/entities/menu.dart';
import 'package:hika_app/features/menu/domain/entities/menu_item.dart';
import 'package:hika_app/features/menu/domain/entities/menu_tile.dart';
import 'package:hika_app/features/menu/domain/usecases/start_menu_sync.dart';
import 'package:hika_app/features/menu/domain/usecases/watch_menu.dart';
import 'package:hika_app/features/menu/domain/utils/menu_sections.dart';
import 'package:hika_app/features/menu/presentation/bloc/item_details_bloc.dart';
import 'package:hika_app/features/menu/presentation/bloc/meal_details_bloc.dart';
import 'package:hika_app/features/menu/presentation/bloc/menu_bloc.dart';
import 'package:hika_app/features/menu/presentation/bloc/search_bloc.dart';
import 'package:hika_app/features/menu/presentation/pages/item_details_page.dart';
import 'package:hika_app/features/menu/presentation/pages/meal_details_page.dart';
import 'package:hika_app/features/menu/presentation/pages/menu_page.dart';
import 'package:hika_app/features/menu/presentation/pages/search_page.dart';
import 'package:hika_app/features/notifications/domain/entities/push_prompt.dart';
import 'package:hika_app/features/notifications/presentation/bloc/push_prompt_bloc.dart';
import 'package:hika_app/features/offers/domain/entities/offers.dart';
import 'package:hika_app/features/offers/domain/entities/promo_code.dart';
import 'package:hika_app/features/offers/domain/usecases/watch_promo_codes.dart';
import 'package:hika_app/features/offers/presentation/bloc/offers_bloc.dart';
import 'package:hika_app/features/offers/presentation/pages/offers_page.dart';
import 'package:hika_app/features/orders/domain/entities/kept_transfer.dart';
import 'package:hika_app/features/orders/domain/entities/order.dart';
import 'package:hika_app/features/orders/domain/entities/order_payment.dart';
import 'package:hika_app/features/orders/domain/entities/receipt.dart';
import 'package:hika_app/features/orders/domain/repositories/kept_transfer_repository.dart';
import 'package:hika_app/features/orders/domain/repositories/orders_repository.dart';
import 'package:hika_app/features/orders/domain/repositories/receipt_repository.dart';
import 'package:hika_app/features/orders/domain/repositories/transfer_repository.dart';
import 'package:hika_app/features/orders/domain/usecases/cancel_waiting_order.dart';
import 'package:hika_app/features/orders/domain/usecases/change_payment.dart';
import 'package:hika_app/features/orders/domain/usecases/forget_kept_transfer.dart';
import 'package:hika_app/features/orders/domain/usecases/load_kept_transfer.dart';
import 'package:hika_app/features/orders/domain/usecases/pick_receipt.dart';
import 'package:hika_app/features/orders/domain/usecases/recover_receipt.dart';
import 'package:hika_app/features/orders/domain/usecases/save_kept_transfer.dart';
import 'package:hika_app/features/orders/domain/usecases/submit_receipt.dart';
import 'package:hika_app/features/orders/domain/usecases/upload_receipt.dart';
import 'package:hika_app/features/orders/domain/usecases/watch_order.dart';
import 'package:hika_app/features/orders/presentation/bloc/order_placed_bloc.dart';
import 'package:hika_app/features/orders/presentation/bloc/transfer_action_bloc.dart';
import 'package:hika_app/features/orders/presentation/bloc/waiting_transfer_bloc.dart';
import 'package:hika_app/features/orders/presentation/pages/order_placed_page.dart';
import 'package:hika_app/features/orders/presentation/pages/transfer_page.dart';
import 'package:hika_app/features/orders/presentation/waiting_transfer_listener.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fake_push_prompt.dart';
import '../../helpers/mock_addresses_bloc.dart';
import '../../helpers/mock_cart_bloc.dart';
import '../../helpers/mock_cart_page_bloc.dart';
import '../../helpers/mock_delivery_place_bloc.dart';
import '../../helpers/mock_home_bloc.dart';
import '../../helpers/mock_item_details_bloc.dart';
import '../../helpers/mock_meal_details_bloc.dart';
import '../../helpers/mock_menu_bloc.dart';
import '../../helpers/mock_offers_bloc.dart';
import '../../helpers/mock_search_bloc.dart';
import '../../helpers/mock_waiting_transfer_bloc.dart';

class _MockConnectivityBloc extends Mock implements ConnectivityBloc {
  @override
  ConnectivityState get state => const ConnectivityInitial();

  @override
  Stream<ConnectivityState> get stream => const Stream.empty();

  @override
  Future<void> close() async {}
}

class _MockSignInBloc extends MockBloc<SignInEvent, SignInState>
    implements SignInBloc {}

class _MockPhoneBloc extends MockBloc<PhoneEvent, PhoneState>
    implements PhoneBloc {}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockOrderSendBloc extends MockBloc<OrderSendEvent, OrderSendState>
    implements OrderSendBloc {}

class _MockPushPromptBloc extends MockBloc<PushPromptEvent, PushPromptState>
    implements PushPromptBloc {}

/// Never opens the notifications sheet of the order page.
_MockPushPromptBloc _idlePushPromptBloc() {
  final bloc = _MockPushPromptBloc();
  whenListen(
    bloc,
    const Stream<PushPromptState>.empty(),
    initialState: const PushPromptIdle(),
  );
  return bloc;
}

/// App-wide in the app; the checkout page sends its order to it.
_MockOrderSendBloc _orderSendBloc() {
  final bloc = _MockOrderSendBloc();
  whenListen(
    bloc,
    const Stream<OrderSendState>.empty(),
    initialState: const OrderSendIdle(),
  );
  return bloc;
}

/// App-wide in the app (`App`); the auth and phone pages need it above them.
_MockAuthBloc _authBloc(
  AuthState state, {
  Stream<AuthState> changes = const Stream.empty(),
}) {
  final bloc = _MockAuthBloc();
  whenListen(bloc, changes, initialState: state);
  return bloc;
}

class _MockPreviewCart extends Mock implements PreviewCart {}

class _MockLoadLastBill extends Mock implements LoadLastBill {}

class _MockCheckoutRemoteDataSource extends Mock
    implements CheckoutRemoteDataSource {}

class _MockGetAccountPhone extends Mock implements GetAccountPhone {}

const _signedIn = AuthSignedIn(AppUser(uid: 'u1', hasProfile: true));

const _accountPhone = '01012345678';

/// What `checkoutOptions` answers for any method and area: open, as soon as
/// possible in 45 minutes, one slot.
final _optionsAnswer = <Object?, Object?>{
  'place': 'ok',
  'asap': <Object?, Object?>{'state': 'ok', 'minutes': 45, 'transfer': true},
  'days': <Object?>[
    <Object?, Object?>{
      'day': 'today',
      'date': '2026-12-22',
      'slots': <Object?>[
        <Object?, Object?>{
          'start': '2026-12-22T21:30:00.000Z',
          'from': 1410,
          'to': 0,
          'transfer': true,
        },
      ],
    },
  ],
};

/// Registers the [CheckoutBloc] of the checkout route in `sl`, on the real
/// repository (it keeps the times 30 minutes) over a server that answers
/// [_optionsAnswer] at once, the account phone known, and the cart priced by
/// [previewCart] like the cart's own bloc. Returns the server, to count the
/// `checkoutOptions` calls.
_MockCheckoutRemoteDataSource _registerCheckout({
  required PreviewCart previewCart,
  required LoadLastBill loadLastBill,
  GetAccountPhone? getAccountPhone,
}) {
  final remote = _MockCheckoutRemoteDataSource();
  when(() => remote.options(any())).thenAnswer((_) async => _optionsAnswer);
  final phone = getAccountPhone ?? _MockGetAccountPhone();
  if (getAccountPhone == null) {
    when(() => phone('u1'))
        .thenAnswer((_) async => const ApiSuccess(_accountPhone));
  }
  final getOptions = GetCheckoutOptions(CheckoutRepositoryImpl(remote));
  sl.registerFactory<CheckoutBloc>(
    () => CheckoutBloc(getOptions, previewCart, loadLastBill, phone),
  );
  return remote;
}

/// The [CheckoutBloc] of the open checkout page.
CheckoutBloc _checkoutBlocOf(WidgetTester tester) =>
    tester.element(find.byType(CheckoutPage, skipOffstage: false)).read();

class _MockCartRepository extends Mock implements CartRepository {}

/// The order kept on the phone, in memory (U1).
class _FakeSentOrderRepository implements SentOrderRepository {
  final kept = <String, SentOrder>{};

  @override
  Future<ApiResult<SentOrder?>> load(String uid) async => ApiSuccess(kept[uid]);

  @override
  Future<ApiResult<void>> save(String uid, SentOrder sent) async {
    kept[uid] = sent;
    return const ApiSuccess(null);
  }

  @override
  Future<ApiResult<void>> remove(String uid) async {
    kept.remove(uid);
    return const ApiSuccess(null);
  }
}

/// `placeOrder`: [answer] for each order, the id `o1` for a new one.
class _FakePlaceRepository implements CheckoutRepository {
  Future<ApiResult<PlaceOrderResult>> Function() answer = () async =>
      const ApiSuccess(OrderPlaced(number: 1024, status: OrderStatus.received));

  int places = 0;

  @override
  String newOrderId() => 'o1';

  @override
  Future<ApiResult<PlaceOrderResult>> place(OrderRequest request) {
    places++;
    return answer();
  }

  @override
  Future<ApiResult<CheckoutOptions>> options({
    required CheckoutMethod method,
    String? areaId,
    bool fresh = false,
  }) => throw UnimplementedError('the page asks the remote of the checkout');
}

/// The orders on the server: [exists] answers whether one is there, and
/// [watchOrder] gives the latest order at once ([_placedOrder] until it
/// [change]s), then every change, as Firestore does. Counts the reads.
class _FakeOrdersRepository implements OrdersRepository {
  Future<ApiResult<bool>> Function() isThere = () async =>
      const ApiSuccess(true);

  int checks = 0;
  int reads = 0;

  Order _latest = _placedOrder;
  final _changes = StreamController<Order>.broadcast();

  /// The server changes the order.
  void change(Order order) {
    _latest = order;
    _changes.add(order);
  }

  @override
  Future<ApiResult<bool>> exists(String id) {
    checks++;
    return isThere();
  }

  @override
  Stream<ApiResult<Order>> watchOrder(String id) {
    reads++;
    return Stream.multi((listener) {
      listener.add(ApiSuccess(_latest));
      final subscription = _changes.stream.listen(
        (order) => listener.add(ApiSuccess(order)),
      );
      listener.onCancel = subscription.cancel;
    });
  }
}

/// The waiting transfer kept on the phone, in memory (X4). Counts the reads.
class _FakeKeptTransferRepository implements KeptTransferRepository {
  final kept = <String, KeptTransfer>{};
  int loads = 0;

  @override
  Future<ApiResult<KeptTransfer?>> load(String uid) async {
    loads++;
    return ApiSuccess(kept[uid]);
  }

  @override
  Future<ApiResult<void>> save(String uid, KeptTransfer transfer) async {
    kept[uid] = transfer;
    return const ApiSuccess(null);
  }

  @override
  Future<ApiResult<void>> remove(String uid) async {
    kept.remove(uid);
    return const ApiSuccess(null);
  }
}

const _receipt = ReceiptPicture(
  path: 'missing/receipt.png',
  type: ReceiptType.png,
);

/// The gallery gives [_receipt], which stays on the phone, and an upload
/// ends at once. Counts the uploads.
class _FakeReceiptRepository implements ReceiptRepository {
  int uploads = 0;

  @override
  Future<ApiResult<ReceiptPicture?>> pick(ReceiptSource source) async =>
      const ApiSuccess(_receipt);

  @override
  Future<ApiResult<ReceiptPicture?>> recoverLost() async =>
      const ApiSuccess(null);

  @override
  Future<bool> isStillThere(ReceiptPicture picture) async => true;

  @override
  Stream<ApiResult<double>> upload({
    required String uid,
    required String orderId,
    required String file,
    required ReceiptPicture picture,
  }) {
    uploads++;
    return Stream.value(const ApiSuccess(1));
  }
}

/// The four transfer calls, each a success. Keeps what was sent.
class _FakeTransferRepository implements TransferRepository {
  final submitted = <String>[];
  final changes = <PaymentMethod>[];

  @override
  Future<ApiResult<String>> startUpload(String orderId) async =>
      const ApiSuccess('receipt-1.png');

  @override
  Future<ApiResult<void>> submitReceipt({
    required String orderId,
    required String file,
    String? sender,
  }) async {
    submitted.add(orderId);
    return const ApiSuccess(null);
  }

  @override
  Future<ApiResult<void>> changePayment({
    required String orderId,
    required PaymentMethod method,
  }) async {
    changes.add(method);
    return const ApiSuccess(null);
  }

  @override
  Future<ApiResult<void>> cancelWaiting(String orderId) async =>
      const ApiSuccess(null);
}

/// The order `o1` as the server stored it, a pickup of two sauces paid by
/// Vodafone Cash: [status] waiting for its receipt by default, held for an
/// hour.
Order _transferOrder({
  OrderStatus status = OrderStatus.awaitingReceipt,
  CancelledBy? cancelledBy,
  OrderPayment? payment,
}) => Order(
  id: 'o1',
  number: 1024,
  status: status,
  createdAt: DateTime(2026, 12, 22, 21),
  place: const PickedUp(),
  time: ExpectedAt(at: DateTime(2026, 12, 22, 21, 20)),
  lines: [ItemLine(itemId: 'ranch', name: 'صوص رانش', qty: 2, unitPrice: 30)],
  promoCode: null,
  total: 60,
  deliveryFee: null,
  points: null,
  payment:
      payment ??
      TransferPayment(
        method: PaymentMethod.vodafoneCash,
        account: const VodafoneCashAccount(number: '01098765432', name: 'هيكا'),
        holdUntil: DateTime.now().add(const Duration(hours: 1)),
        reviewMinutes: 10,
        isHoldExtended: false,
        uploadFile: null,
        isReceiptSent: false,
      ),
  cancelledBy: cancelledBy,
);

/// The order `o1` as the server stored it: a cash pickup of two sauces.
final _placedOrder = _placedOrderOf('o1');

/// [_placedOrder] with the id [id].
Order _placedOrderOf(String id) => Order(
  id: id,
  number: 1024,
  status: OrderStatus.received,
  createdAt: DateTime(2026, 12, 22, 21),
  place: const PickedUp(),
  time: ExpectedAt(at: DateTime(2026, 12, 22, 21, 20)),
  lines: [ItemLine(itemId: 'ranch', name: 'صوص رانش', qty: 2, unitPrice: 30)],
  promoCode: null,
  total: 60,
  deliveryFee: null,
  points: null,
  payment: const CashPayment(),
  cancelledBy: null,
);

class _MockWatchMenu extends Mock implements WatchMenu {}

class _MockWatchPromoCodes extends Mock implements WatchPromoCodes {}

class _MockStartMenuSync extends Mock implements StartMenuSync {}

class _MockWatchIsFavorite extends Mock implements WatchIsFavorite {}

class _MockSetFavorite extends Mock implements SetFavorite {}

class _MockCartMenuBloc extends MockBloc<CartMenuEvent, CartMenuState>
    implements CartMenuBloc {}

class _MockLoadDeliveryPlace extends Mock implements LoadDeliveryPlace {}

class _MockSaveDeliveryPlace extends Mock implements SaveDeliveryPlace {}

class _MockWatchAddresses extends Mock implements WatchAddresses {}

class _MockWatchDeliveryAreas extends Mock implements WatchDeliveryAreas {}

class _MockStartAreasSync extends Mock implements StartAreasSync {}

class _MockNewAddressId extends Mock implements NewAddressId {}

class _MockReadLocation extends Mock implements ReadLocation {}

class _MockOpenLocationSettings extends Mock implements OpenLocationSettings {}

class _MockSaveAddress extends Mock implements SaveAddress {}

/// Keeps the addresses as the server does, and tells every listener about each
/// change.
class _FakeAddressesRepository implements AddressesRepository {
  _FakeAddressesRepository(this._addresses);

  List<Address> _addresses;
  final _changes = StreamController<void>.broadcast();

  ApiResult<AddressList> get _latest =>
      ApiSuccess(AddressList(addresses: _addresses, isFromServer: true));

  void _set(Iterable<Address> addresses) {
    _addresses = addresses.toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    _changes.add(null);
  }

  @override
  Stream<ApiResult<AddressList>> watchAddresses(String uid) => Stream.multi((
    listener,
  ) {
    listener.add(_latest);
    final subscription = _changes.stream.listen((_) => listener.add(_latest));
    listener.onCancel = subscription.cancel;
  });

  @override
  String newId(String uid) => 'new1';

  @override
  Future<ApiResult<void>> save(
    AddressDraft draft, {
    DateTime? restoreCreatedAt,
  }) async {
    final old = _addresses.where((address) => address.id == draft.id);
    _set([
      ..._addresses.where((address) => address.id != draft.id),
      Address(
        id: draft.id,
        label: draft.label,
        areaId: draft.areaId,
        description: draft.description,
        location: draft.location,
        createdAt:
            restoreCreatedAt ??
            old.firstOrNull?.createdAt ??
            DateTime.utc(2026, 12, 20),
      ),
    ]);
    return const ApiSuccess(null);
  }

  @override
  Future<ApiResult<void>> delete(String id) async {
    _set(_addresses.where((address) => address.id != id));
    return const ApiSuccess(null);
  }
}

class _FakeDeliveryPlaceRepository implements DeliveryPlaceRepository {
  _FakeDeliveryPlaceRepository(this._place);

  DeliveryPlace _place;

  @override
  Future<ApiResult<DeliveryPlace>> load(String uid) async => ApiSuccess(_place);

  @override
  Future<ApiResult<void>> save(String uid, DeliveryPlace place) async {
    _place = place;
    return const ApiSuccess(null);
  }
}

/// Gives the areas of [latest] to each listener, then [changes], as the
/// repository does.
WatchDeliveryAreas _watchAreas(
  List<DeliveryArea> Function() latest,
  Stream<ApiResult<List<DeliveryArea>>> changes,
) {
  final watch = _MockWatchDeliveryAreas();
  when(watch.call).thenAnswer(
    (_) => Stream.multi((listener) {
      listener.add(ApiSuccess(latest()));
      final subscription = changes.listen(listener.add);
      listener.onCancel = subscription.cancel;
    }),
  );
  return watch;
}

/// A server answer with nothing but a [total].
ApiResult<CartPreview> _previewOf(int total) => ApiSuccess(
  CartPreview(
    lines: const {},
    subtotal: total,
    code: null,
    codeRule: null,
    freeDelivery: null,
    balance: null,
    points: null,
    earn: null,
    deliveryFee: null,
    delivery: null,
    savings: 0,
    total: total,
  ),
);

/// The cart of [uid] with two sauces.
CartState _cartOf(String uid) => CartState(
  uid: uid,
  cart: Cart(
    lines: [ItemLine(itemId: 'ranch', name: 'صوص رانش', qty: 2, unitPrice: 30)],
  ),
);

class _MockUrlLauncherService extends Mock implements UrlLauncherService {}

class _MockSplashBloc extends MockBloc<SplashEvent, SplashState>
    implements SplashBloc {}

class _MockWelcomeBloc extends MockBloc<WelcomeEvent, WelcomeState>
    implements WelcomeBloc {}

class _MockAppConfigBloc extends MockBloc<AppConfigEvent, AppConfigState>
    implements AppConfigBloc {}

/// App-wide in the app (`App`); the maintenance page reads it.
_MockAppConfigBloc _initialAppConfigBloc() {
  final bloc = _MockAppConfigBloc();
  whenListen(
    bloc,
    const Stream<AppConfigState>.empty(),
    initialState: const AppConfigInitial(),
  );
  return bloc;
}

/// Pumps halfway through the route transition started by the last navigation.
Future<void> _pumpToMiddle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(HikaMotion.slowIn ~/ 2);
}

/// True when some `FadeTransition` above [finder] is partly faded in.
bool _isFading(WidgetTester tester, Finder finder) => tester
    .widgetList<FadeTransition>(
      find.ancestor(of: finder, matching: find.byType(FadeTransition)),
    )
    .any((fade) => fade.opacity.value > 0 && fade.opacity.value < 1);

/// A menu state that draws no animation: the loading shimmer never settles.
const _settledMenu = MenuState(status: ViewStatus.empty);

/// A home state that draws no animation, like [_settledMenu].
const _settledHome = HomeState(status: ViewStatus.empty);

/// A home with its blocks and nothing in them, so the card of a waiting
/// transfer shows.
final _homeWithContent = HomeState(
  status: ViewStatus.success,
  content: const HomeContent(
    banners: [],
    tiles: [],
    bestSellers: [],
    meals: [],
    newItems: [],
    offers: [],
  ),
  builtAt: DateTime(2026, 12, 22, 21),
);

/// A category that fills more than the screen.
CategorySection _longCategory(String id) {
  final items = [
    for (var i = 0; i < 20; i++)
      MenuItem(
        id: '$id-$i',
        categoryId: id,
        name: 'صنف $id $i',
        price: 100,
        isBestSeller: false,
        isNew: false,
        soldOut: false,
      ),
  ];
  return CategorySection(
    category: MenuCategory(id: id, name: 'قسم $id', items: items),
    items: items,
  );
}

/// Two long categories, c1 then c2.
final _longMenu = MenuState(
  status: ViewStatus.success,
  sections: [_longCategory('c1'), _longCategory('c2')],
);

/// An item state that draws no animation (removed): the loading shimmer never
/// settles. It keeps the round back button.
const _settledItem = ItemDetailsState(status: ViewStatus.empty);

/// A meal state that draws no animation (removed), like [_settledItem].
const _settledMeal = MealDetailsState(status: ViewStatus.empty);

/// A search state that draws no animation, like [_settledMenu].
const _settledSearch = SearchState(status: ViewStatus.success);

/// An offers state that draws no animation, like [_settledMenu].
const _settledOffers = OffersState(status: ViewStatus.empty);

void main() {
  // The request of `checkoutOptions`.
  setUpAll(() => registerFallbackValue(<String, dynamic>{}));

  // The home and menu tabs and the item, meal, search and offers pages get
  // their blocs from sl, and the cart the launcher.
  setUp(
    () => sl
      ..registerLazySingleton<UrlLauncherService>(_MockUrlLauncherService.new)
      ..registerFactory<HomeBloc>(() => mockHomeBloc(initial: _settledHome))
      ..registerFactory<MenuBloc>(() => mockMenuBloc(initial: _settledMenu))
      ..registerFactory<ItemDetailsBloc>(
        () => mockItemDetailsBloc(initial: _settledItem),
      )
      ..registerFactory<MealDetailsBloc>(
        () => mockMealDetailsBloc(initial: _settledMeal),
      )
      ..registerFactory<SearchBloc>(
        () => mockSearchBloc(initial: _settledSearch),
      )
      ..registerFactory<OffersBloc>(
        () => mockOffersBloc(initial: _settledOffers),
      ),
  );
  tearDown(() => sl.reset());

  Future<GoRouter> pumpRouter(
    WidgetTester tester,
    Flavor flavor, {
    String initialLocation = AppRoutes.home,
    CartState cart = const CartState(),
    Stream<CartState> cartChanges = const Stream.empty(),
    CartPageBloc? cartPageBloc,
    CartBloc? realCart,
    DeliveryPlaceBloc? realPlace,
    Stream<DeliveryPlaceState> placeChanges = const Stream.empty(),
    AddressesBloc? realAddresses,
    AuthState auth = const AuthGuest(),
    Stream<AuthState> authChanges = const Stream.empty(),
    OrderSendBloc? sendBloc,
    WaitingTransferBloc? transferBloc,
  }) async {
    final router = createRouter(
      flavor: flavor,
      overrideInitialLocation: initialLocation,
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<ConnectivityBloc>(
            create: (_) => _MockConnectivityBloc(),
          ),
          BlocProvider<AuthBloc>.value(
            value: _authBloc(auth, changes: authChanges),
          ),
          BlocProvider<AppConfigBloc>.value(value: _initialAppConfigBloc()),
          BlocProvider<CartBloc>.value(
            value:
                realCart ?? mockCartBloc(initial: cart, changes: cartChanges),
          ),
          BlocProvider<CartPageBloc>.value(
            value: cartPageBloc ?? mockCartPageBloc(),
          ),
          BlocProvider<DeliveryPlaceBloc>.value(
            value:
                realPlace ??
                mockDeliveryPlaceBloc(
                  // Ready, as the skeleton of the cart row never settles.
                  initial: const DeliveryPlaceState(uid: 'u1', isReady: true),
                  changes: placeChanges,
                ),
          ),
          BlocProvider<AddressesBloc>.value(
            value: realAddresses ?? mockAddressesBloc(),
          ),
          BlocProvider<OrderSendBloc>.value(
            value: sendBloc ?? _orderSendBloc(),
          ),
          BlocProvider<WaitingTransferBloc>.value(
            value: transferBloc ?? mockWaitingTransferBloc(),
          ),
        ],
        child: SentOrderListener(
          child: WaitingTransferListener(
            child: CartAreaListener(
              child: MaterialApp.router(
                locale: const Locale('ar'),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                theme: HikaTheme.light(),
                routerConfig: router,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  /// Made in the test and not in `setUp`, so its events run on the test clock.
  CartPageBloc realPageBloc(PreviewCart previewCart, LoadLastBill lastBill) {
    final bloc = CartPageBloc(previewCart, lastBill)
      ..add(const CartPageAreaChanged(uid: 'u1', areaId: null));
    // Not awaited: the pumped clock is gone by then.
    addTearDown(() => unawaited(bloc.close()));
    return bloc;
  }

  group('createRouter', () {
    testWidgets('should show the started home page when navigating to /', (
      tester,
    ) async {
      final homeBloc = mockHomeBloc(initial: _settledHome);
      sl
        ..unregister<HomeBloc>()
        ..registerFactory<HomeBloc>(() => homeBloc);

      await pumpRouter(tester, Flavor.prod);

      expect(find.byType(ShellPage), findsOneWidget);
      expect(find.byType(HomePage), findsOneWidget);
      verify(() => homeBloc.add(const HomeStarted())).called(1);
    });

    testWidgets('should show the started menu page when navigating to /menu', (
      tester,
    ) async {
      final menuBloc = mockMenuBloc(initial: _settledMenu);
      sl
        ..unregister<MenuBloc>()
        ..registerFactory<MenuBloc>(() => menuBloc);
      final router = await pumpRouter(tester, Flavor.prod);

      router.go(AppRoutes.menu);
      await tester.pumpAndSettle();

      expect(find.byType(MenuPage), findsOneWidget);
      verify(() => menuBloc.add(const MenuStarted())).called(1);
    });

    testWidgets('should keep home state when switching to menu and back', (
      tester,
    ) async {
      final router = await pumpRouter(tester, Flavor.prod);

      router.go(AppRoutes.menu);
      await tester.pumpAndSettle();
      router.go(AppRoutes.home);
      await tester.pumpAndSettle();

      expect(find.text('الرئيسية'), findsWidgets);
    });

    testWidgets('should show dev gallery in dev flavor', (tester) async {
      final router = await pumpRouter(tester, Flavor.dev);

      router.go(AppRoutes.devGallery);
      await tester.pumpAndSettle();

      expect(find.byType(DesignGalleryPage), findsOneWidget);
    });

    testWidgets('should show not-found page when path is invalid', (
      tester,
    ) async {
      final router = await pumpRouter(tester, Flavor.prod);

      router.go('/nope');
      await tester.pumpAndSettle();

      expect(find.byType(NotFoundPage), findsOneWidget);
    });

    testWidgets(
      'should show not-found page when gallery path is opened in prod',
      (tester) async {
        final router = await pumpRouter(tester, Flavor.prod);

        router.go(AppRoutes.devGallery);
        await tester.pumpAndSettle();

        expect(find.byType(NotFoundPage), findsOneWidget);
        expect(find.byType(DesignGalleryPage), findsNothing);
      },
    );

    testWidgets('should show back button when page is pushed', (tester) async {
      final router = await pumpRouter(tester, Flavor.prod);

      unawaited(router.push('/detail'));
      await tester.pumpAndSettle();

      // HikaAppBar shows the back button when ModalRoute.canPop is true.
      expect(find.bySemanticsLabel('رجوع'), findsOneWidget);
    });

    testWidgets('should pop pushed page when back is tapped', (tester) async {
      final router = await pumpRouter(tester, Flavor.prod);

      unawaited(router.push('/detail'));
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel('رجوع'));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path, AppRoutes.home);
      expect(find.bySemanticsLabel('رجوع'), findsNothing);
    });

    testWidgets('should show the item page started with the path id', (
      tester,
    ) async {
      // Arrange
      final itemBloc = mockItemDetailsBloc(initial: _settledItem);
      sl
        ..unregister<ItemDetailsBloc>()
        ..registerFactory<ItemDetailsBloc>(() => itemBloc);
      final router = await pumpRouter(tester, Flavor.prod);

      // Act
      unawaited(
        router.pushNamed(AppRoutes.itemName, pathParameters: {'id': 'x1'}),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(ItemDetailsPage), findsOneWidget);
      verify(() => itemBloc.add(const ItemDetailsStarted('x1'))).called(1);
    });

    testWidgets('should show the meal page started with the path id', (
      tester,
    ) async {
      // Arrange
      final mealBloc = mockMealDetailsBloc(initial: _settledMeal);
      sl
        ..unregister<MealDetailsBloc>()
        ..registerFactory<MealDetailsBloc>(() => mealBloc);
      final router = await pumpRouter(tester, Flavor.prod);

      // Act
      unawaited(
        router.pushNamed(AppRoutes.mealName, pathParameters: {'id': 'm1'}),
      );
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(MealDetailsPage), findsOneWidget);
      verify(() => mealBloc.add(const MealDetailsStarted('m1'))).called(1);
    });

    testWidgets('should give the line to the item bloc and page when it is the '
        'extra', (tester) async {
      // Arrange
      final line = ItemLine(itemId: 'x1', name: 'x', qty: 2, unitPrice: 30);
      final itemBloc = mockItemDetailsBloc(initial: _settledItem);
      sl
        ..unregister<ItemDetailsBloc>()
        ..registerFactory<ItemDetailsBloc>(() => itemBloc);
      final router = await pumpRouter(tester, Flavor.prod);

      // Act
      unawaited(
        router.pushNamed(
          AppRoutes.itemName,
          pathParameters: {'id': 'x1'},
          extra: line,
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      final page = tester.widget<ItemDetailsPage>(find.byType(ItemDetailsPage));
      expect(page.editing, line);
      verify(() => itemBloc.add(ItemDetailsStarted('x1', line: line)))
          .called(1);
    });

    testWidgets('should give the line to the meal bloc and page, and the part '
        'to the bloc, when they are the extra', (tester) async {
      // Arrange
      final line = MealLine(
        mealId: 'm1',
        name: 'm',
        picks: const [MealPick(itemId: 'out')],
        qty: 2,
        unitPrice: 30,
      );
      final mealBloc = mockMealDetailsBloc(initial: _settledMeal);
      sl
        ..unregister<MealDetailsBloc>()
        ..registerFactory<MealDetailsBloc>(() => mealBloc);
      final router = await pumpRouter(tester, Flavor.prod);

      // Act
      unawaited(
        router.pushNamed(
          AppRoutes.mealName,
          pathParameters: {'id': 'm1'},
          extra: (line: line, outItemId: 'out'),
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      final page = tester.widget<MealDetailsPage>(find.byType(MealDetailsPage));
      expect(page.editing, line);
      verify(
        () => mealBloc.add(
          MealDetailsStarted('m1', line: line, outItemId: 'out'),
        ),
      ).called(1);
    });

    testWidgets(
      'should open the item page to add when the extra is not an item '
      'line',
      (tester) async {
        // Arrange
        final itemBloc = mockItemDetailsBloc(initial: _settledItem);
        sl
          ..unregister<ItemDetailsBloc>()
          ..registerFactory<ItemDetailsBloc>(() => itemBloc);
        final router = await pumpRouter(tester, Flavor.prod);

        // Act
        unawaited(
          router.pushNamed(
            AppRoutes.itemName,
            pathParameters: {'id': 'x1'},
            extra: 'other',
          ),
        );
        await tester.pumpAndSettle();

        // Assert
        final page = tester.widget<ItemDetailsPage>(
          find.byType(ItemDetailsPage),
        );
        expect(page.editing, isNull);
        verify(() => itemBloc.add(const ItemDetailsStarted('x1'))).called(1);
      },
    );

    testWidgets('should open the meal page to add when the extra is not a meal '
        'edit', (tester) async {
      // Arrange
      final mealBloc = mockMealDetailsBloc(initial: _settledMeal);
      sl
        ..unregister<MealDetailsBloc>()
        ..registerFactory<MealDetailsBloc>(() => mealBloc);
      final router = await pumpRouter(tester, Flavor.prod);

      // Act
      unawaited(
        router.pushNamed(
          AppRoutes.mealName,
          pathParameters: {'id': 'm1'},
          extra: 'other',
        ),
      );
      await tester.pumpAndSettle();

      // Assert
      final page = tester.widget<MealDetailsPage>(find.byType(MealDetailsPage));
      expect(page.editing, isNull);
      verify(() => mealBloc.add(const MealDetailsStarted('m1'))).called(1);
    });

    for (final name in [AppRoutes.itemName, AppRoutes.mealName]) {
      testWidgets(
        'should cover the bottom nav when $name is pushed from menu',
        (tester) async {
          // Arrange
          final router = await pumpRouter(tester, Flavor.prod);
          router.go(AppRoutes.menu);
          await tester.pumpAndSettle();

          // Act
          unawaited(router.pushNamed(name, pathParameters: {'id': 'x1'}));
          await tester.pumpAndSettle();

          // Assert
          expect(router.state.uri.path, '/$name/x1');
          expect(find.byType(HikaBottomNav), findsNothing);
          expect(find.byType(MenuPage), findsNothing);
        },
      );

      testWidgets('should return to menu when back is tapped on $name', (
        tester,
      ) async {
        // Arrange
        final router = await pumpRouter(tester, Flavor.prod);
        router.go(AppRoutes.menu);
        await tester.pumpAndSettle();
        unawaited(router.pushNamed(name, pathParameters: {'id': 'x1'}));
        await tester.pumpAndSettle();

        // Act
        await tester.tap(find.bySemanticsLabel('رجوع'));
        await tester.pumpAndSettle();

        // Assert
        expect(router.state.uri.path, AppRoutes.menu);
        expect(find.byType(MenuPage), findsOneWidget);
        expect(find.byType(HikaBottomNav), findsOneWidget);
      });
    }

    testWidgets('should show the started search page when search is pushed', (
      tester,
    ) async {
      // Arrange
      final searchBloc = mockSearchBloc(initial: _settledSearch);
      sl
        ..unregister<SearchBloc>()
        ..registerFactory<SearchBloc>(() => searchBloc);
      final router = await pumpRouter(tester, Flavor.prod);

      // Act
      unawaited(router.pushNamed(AppRoutes.searchName));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(SearchPage), findsOneWidget);
      verify(() => searchBloc.add(const SearchStarted())).called(1);
    });

    testWidgets('should cover the bottom nav with the search page when the '
        'menu search button is tapped', (tester) async {
      // Arrange
      final router = await pumpRouter(tester, Flavor.prod);
      router.go(AppRoutes.menu);
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.bySemanticsLabel('البحث في القائمة'));
      await tester.pumpAndSettle();

      // Assert
      expect(router.state.uri.path, AppRoutes.search);
      expect(find.byType(SearchPage), findsOneWidget);
      expect(find.byType(HikaBottomNav), findsNothing);
      expect(find.byType(MenuPage), findsNothing);
    });

    testWidgets('should return to menu when back is tapped on search', (
      tester,
    ) async {
      // Arrange
      final router = await pumpRouter(tester, Flavor.prod);
      router.go(AppRoutes.menu);
      await tester.pumpAndSettle();
      unawaited(router.pushNamed(AppRoutes.searchName));
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.bySemanticsLabel('رجوع'));
      await tester.pumpAndSettle();

      // Assert
      expect(router.state.uri.path, AppRoutes.menu);
      expect(find.byType(SearchPage), findsNothing);
      expect(find.byType(MenuPage), findsOneWidget);
      expect(find.byType(HikaBottomNav), findsOneWidget);
    });

    testWidgets('should show the started offers page over the bottom nav when '
        'offers is pushed', (tester) async {
      // Arrange
      final offersBloc = mockOffersBloc(initial: _settledOffers);
      sl
        ..unregister<OffersBloc>()
        ..registerFactory<OffersBloc>(() => offersBloc);
      final router = await pumpRouter(tester, Flavor.prod);

      // Act
      unawaited(router.pushNamed(AppRoutes.offersName));
      await tester.pumpAndSettle();

      // Assert
      expect(router.state.uri.path, AppRoutes.offers);
      expect(find.byType(OffersPage), findsOneWidget);
      expect(find.byType(HikaBottomNav), findsNothing);
      verify(() => offersBloc.add(const OffersStarted())).called(1);
    });

    testWidgets('should have no offers button on home when the flavor is dev', (
      tester,
    ) async {
      // Arrange + Act
      await pumpRouter(tester, Flavor.dev);

      // Assert
      expect(find.byType(HomePage), findsOneWidget);
      expect(find.text('العروض'), findsNothing);
    });
  });

  group('createRouter menu category', () {
    setUp(
      () => sl
        ..unregister<MenuBloc>()
        ..registerFactory<MenuBloc>(() => mockMenuBloc(initial: _longMenu)),
    );

    Finder navTab(String label) => find.descendant(
      of: find.byType(HikaBottomNav),
      matching: find.text(label),
    );

    TabController tabsOf(WidgetTester tester) =>
        tester.widget<TabBar>(find.byType(TabBar)).controller!;

    ScrollController listOf(WidgetTester tester) => tester
        .widget<CustomScrollView>(find.byType(CustomScrollView))
        .controller!;

    testWidgets('should open the menu at the category when /menu has a '
        'category', (tester) async {
      // Arrange
      final router = await pumpRouter(tester, Flavor.prod);

      // Act
      router.go('/menu?category=c2');
      await tester.pumpAndSettle();

      // Assert
      expect(tabsOf(tester).index, 1);
      expect(listOf(tester).offset, greaterThan(0));
      expect(router.state.uri.toString(), AppRoutes.menu);
    });

    testWidgets('should show the open menu at the category when a category '
        'is tapped on search', (tester) async {
      // Arrange
      sl
        ..unregister<SearchBloc>()
        ..registerFactory<SearchBloc>(
          () => mockSearchBloc(
            initial: SearchState(
              status: ViewStatus.success,
              categories: [_longCategory('c2').category],
            ),
          ),
        );
      final router = await pumpRouter(tester, Flavor.prod);
      router.go(AppRoutes.menu);
      await tester.pumpAndSettle();
      final menu = tester.state(find.byType(MenuPage));
      unawaited(router.pushNamed(AppRoutes.searchName));
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.byType(CategoryCircle));
      await tester.pumpAndSettle();

      // Assert: the same menu page, not a new one.
      expect(find.byType(SearchPage), findsNothing);
      expect(tester.state(find.byType(MenuPage)), same(menu));
      expect(tabsOf(tester).index, 1);
    });

    for (final (tile, name, atTop) in [
      (const MealsTile(soldOut: false), 'الوجبات', true),
      (const AllMenuTile(), 'كل القائمة', false),
    ]) {
      testWidgets(
        'should ${atTop ? 'scroll the menu to its top' : 'keep the '
                  'menu where it was left'} when «$name» is tapped on home',
        (tester) async {
          // Arrange
          sl
            ..unregister<HomeBloc>()
            ..registerFactory<HomeBloc>(
              () => mockHomeBloc(
                initial: HomeState(
                  status: ViewStatus.success,
                  content: HomeContent(
                    banners: const [],
                    tiles: [tile],
                    bestSellers: const [],
                    meals: const [],
                    newItems: const [],
                    offers: const [],
                  ),
                  builtAt: DateTime(2026, 12, 17),
                ),
              ),
            );
          final router = await pumpRouter(tester, Flavor.prod);
          router.go('/menu?category=c2');
          await tester.pumpAndSettle();
          final left = listOf(tester).offset;
          await tester.tap(navTab('الرئيسية'));
          await tester.pumpAndSettle();

          // Act
          await tester.tap(find.text(name).last);
          await tester.pumpAndSettle();

          // Assert
          expect(router.state.uri.toString(), AppRoutes.menu);
          expect(listOf(tester).offset, atTop ? 0 : left);
        },
      );
    }

    testWidgets('should keep the menu offset when switching to home and '
        'back after a category was opened', (tester) async {
      // Arrange
      final router = await pumpRouter(tester, Flavor.prod);
      router.go('/menu?category=c2');
      await tester.pumpAndSettle();
      listOf(tester).jumpTo(listOf(tester).offset + 100);
      await tester.pumpAndSettle();
      final offset = listOf(tester).offset;

      // Act
      await tester.tap(navTab('الرئيسية'));
      await tester.pumpAndSettle();
      await tester.tap(navTab('القائمة'));
      await tester.pumpAndSettle();

      // Assert
      expect(listOf(tester).offset, offset);
    });
  });

  group('createRouter cart', () {
    final cart = _cartOf('u1');
    final request = (
      uid: 'u1',
      cart: cart.cart,
      useBalance: false,
      areaId: null,
    );

    late _MockPreviewCart previewCart;
    late _MockCartMenuBloc menuBloc;
    late _MockLoadLastBill loadLastBill;

    // The real page bloc: the calls it makes follow go_router's tabs.
    setUp(() {
      previewCart = _MockPreviewCart();
      when(() => previewCart(request)).thenAnswer((_) async => _previewOf(60));
      loadLastBill = _MockLoadLastBill();
      when(() => loadLastBill(request)).thenAnswer(
        (_) async => ApiSuccess(LocalBill(subtotal: 60, unavailable: const {})),
      );
      menuBloc = _MockCartMenuBloc();
      whenListen(
        menuBloc,
        const Stream<CartMenuState>.empty(),
        initialState: const CartMenuState(),
      );
      sl.registerFactory<CartMenuBloc>(() => menuBloc);
      _registerCheckout(previewCart: previewCart, loadLastBill: loadLastBill);
    });

    Future<GoRouter> pumpCart(WidgetTester tester) async {
      final router = await pumpRouter(
        tester,
        Flavor.prod,
        cart: cart,
        cartPageBloc: realPageBloc(previewCart, loadLastBill),
        auth: _signedIn,
      );
      router.go(AppRoutes.cart);
      await tester.pumpAndSettle();
      return router;
    }

    testWidgets('should show the cart page in the shell when navigating to '
        '/cart', (tester) async {
      // Arrange + Act
      await pumpCart(tester);

      // Assert
      expect(find.byType(CartPage), findsOneWidget);
      expect(find.byType(HikaBottomNav), findsOneWidget);
    });

    testWidgets('should start the cart menu once when navigating to /cart', (
      tester,
    ) async {
      // Arrange + Act
      await pumpCart(tester);

      // Assert
      verify(() => menuBloc.add(const CartMenuStarted())).called(1);
    });

    testWidgets('should price the cart once when navigating to /cart', (
      tester,
    ) async {
      // Arrange + Act
      await pumpCart(tester);

      // Assert
      verify(() => previewCart(request)).called(1);
    });

    testWidgets('should not price the cart again when switching to another '
        'tab and back', (tester) async {
      // Arrange
      final router = await pumpCart(tester);
      clearInteractions(previewCart);

      // Act
      router.go(AppRoutes.menu);
      await tester.pumpAndSettle();
      router.go(AppRoutes.cart);
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(CartPage), findsOneWidget);
      verifyNever(() => previewCart(request));
    });

    testWidgets('should not price the cart again when a page pushed over it '
        'is popped', (tester) async {
      // Arrange
      final router = await pumpCart(tester);
      clearInteractions(previewCart);

      // Act
      unawaited(router.pushNamed(AppRoutes.offersName));
      await tester.pumpAndSettle();
      router.pop();
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(CartPage), findsOneWidget);
      verifyNever(() => previewCart(request));
    });

    testWidgets('should open checkout over the bottom nav with a back button '
        'when «إتمام الطلب» is tapped', (tester) async {
      // Arrange
      final router = await pumpCart(tester);

      // Act
      await tester.tap(find.text('إتمام الطلب'));
      await tester.pumpAndSettle();

      // Assert
      expect(router.state.uri.path, AppRoutes.checkout);
      expect(
        find.descendant(
          of: find.byType(CheckoutPage),
          matching: find.bySemanticsLabel('رجوع'),
        ),
        findsOneWidget,
      );
      expect(find.byType(HikaBottomNav), findsNothing);
    });

    testWidgets('should open one checkout when «إتمام الطلب» is tapped twice '
        'in one frame', (tester) async {
      // Arrange
      final router = await pumpCart(tester);

      // Act
      await tester.tap(find.text('إتمام الطلب'));
      await tester.tap(find.text('إتمام الطلب'));
      await tester.pumpAndSettle();
      router.pop();
      await tester.pumpAndSettle();

      // Assert
      expect(router.state.uri.path, AppRoutes.cart);
      expect(find.byType(CheckoutPage, skipOffstage: false), findsNothing);
    });

    testWidgets('should return to the cart when back is tapped on checkout', (
      tester,
    ) async {
      // Arrange
      final router = await pumpCart(tester);
      unawaited(router.pushNamed(AppRoutes.checkoutName));
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.bySemanticsLabel('رجوع'));
      await tester.pumpAndSettle();

      // Assert
      expect(router.state.uri.path, AppRoutes.cart);
      expect(find.byType(CartPage), findsOneWidget);
    });
  });

  group('createRouter cart priced in the background', () {
    const debounce = Duration(milliseconds: 400);
    const emptyCart = CartState(uid: 'u1');

    /// One per call, in order: a call waits until its answer is given.
    late List<Completer<ApiResult<CartPreview>>> calls;
    late List<String> pricedUids;
    late _MockPreviewCart previewCart;
    late StreamController<CartState> changes;
    late _MockLoadLastBill loadLastBill;

    setUpAll(
      () => registerFallbackValue((
        uid: '',
        cart: Cart.empty,
        useBalance: false,
        areaId: null,
      )),
    );

    setUp(() {
      calls = [];
      pricedUids = [];
      previewCart = _MockPreviewCart();
      when(() => previewCart(any())).thenAnswer((invocation) {
        final request =
            invocation.positionalArguments.single
                as ({String uid, Cart cart, bool useBalance, String? areaId});
        pricedUids.add(request.uid);
        calls.add(Completer());
        return calls.last.future;
      });
      loadLastBill = _MockLoadLastBill();
      when(() => loadLastBill(any())).thenAnswer(
        (_) async => ApiSuccess(LocalBill(subtotal: 60, unavailable: const {})),
      );
      changes = StreamController<CartState>();
      addTearDown(changes.close);
      sl.registerFactory<CartMenuBloc>(() {
        final bloc = _MockCartMenuBloc();
        whenListen(
          bloc,
          const Stream<CartMenuState>.empty(),
          initialState: const CartMenuState(),
        );
        return bloc;
      });
    });

    Future<GoRouter> pumpHome(WidgetTester tester, CartState cart) =>
        pumpRouter(
          tester,
          Flavor.prod,
          cart: cart,
          cartChanges: changes.stream,
          cartPageBloc: realPageBloc(previewCart, loadLastBill),
        );

    /// Delivers [cart] and waits out the debounce.
    Future<void> change(WidgetTester tester, CartState cart) async {
      changes.add(cart);
      await tester.pump();
      await tester.pump(debounce);
    }

    Future<void> answerLast(WidgetTester tester, int total) async {
      calls.last.complete(_previewOf(total));
      await tester.pump();
      await tester.pump();
    }

    /// The total of the bill on the screen, null when there is none.
    int? shownTotal(WidgetTester tester) {
      final cards = tester.widgetList<CartBillCard>(find.byType(CartBillCard));
      return switch (cards.firstOrNull?.bill) {
        FullBill(:final preview) => preview.total,
        _ => null,
      };
    }

    testWidgets('should price the cart once after the debounce when a line is '
        'added on home', (tester) async {
      // Arrange
      await pumpHome(tester, emptyCart);

      // Act
      changes.add(_cartOf('u1'));
      await tester.pump();
      await tester.pump(debounce - const Duration(milliseconds: 1));
      final early = calls.length;
      await tester.pump(const Duration(milliseconds: 1));

      // Assert
      expect((early, calls.length), (0, 1));
    });

    testWidgets('should show the bill on the first frame of the cart when it '
        'was priced before', (tester) async {
      // Arrange
      final router = await pumpHome(tester, emptyCart);
      await change(tester, _cartOf('u1'));
      await answerLast(tester, 60);

      // Act
      router.go(AppRoutes.cart);
      await tester.pump();

      // Assert
      expect(find.byType(CartPage), findsOneWidget);
      expect(find.byType(CartBillSkeleton), findsNothing);
      expect(shownTotal(tester), 60);
    });

    testWidgets('should keep the bill on the screen with no second call when '
        'the cart opens after it', (tester) async {
      // Arrange
      final router = await pumpHome(tester, emptyCart);
      await change(tester, _cartOf('u1'));
      await answerLast(tester, 60);

      // Act
      router.go(AppRoutes.cart);
      await tester.pumpAndSettle();

      // Assert
      expect(calls, hasLength(1));
      expect(shownTotal(tester), 60);
    });

    testWidgets('should show the running answer with no second call when the '
        'cart opens before it', (tester) async {
      // Arrange
      final router = await pumpHome(tester, emptyCart);
      await change(tester, _cartOf('u1'));

      // Act
      router.go(AppRoutes.cart);
      await tester.pump();
      await tester.pump(debounce);
      await answerLast(tester, 60);

      // Assert
      expect(calls, hasLength(1));
      expect(shownTotal(tester), 60);
    });

    testWidgets('should not price the stored cart when it is loaded at start', (
      tester,
    ) async {
      // Arrange
      await pumpHome(tester, const CartState());

      // Act
      await change(tester, _cartOf('u1'));

      // Assert
      expect(calls, isEmpty);
    });

    testWidgets('should price the stored cart once when it is loaded with the '
        'cart tab open', (tester) async {
      // Arrange
      final router = await pumpHome(tester, const CartState());
      router.go(AppRoutes.cart);
      await tester.pumpAndSettle();

      // Act
      await change(tester, _cartOf('u1'));
      await answerLast(tester, 60);

      // Assert
      expect(pricedUids, ['u1']);
      expect(shownTotal(tester), 60);
    });

    group('account changes to one with an equal cart, with the cart tab open', () {
      Future<void> arrange(WidgetTester tester) async {
        final router = await pumpHome(tester, _cartOf('u1'));
        router.go(AppRoutes.cart);
        await tester.pump();
        await tester.pump();
        await answerLast(tester, 60);
        expect(shownTotal(tester), 60);
        tester
            .element(find.byType(CartPage))
            .read<CartPageBloc>()
            .add(const CartPageAreaChanged(uid: 'u2', areaId: null));
      }

      testWidgets('should not show the old bill when the next frame is drawn', (
        tester,
      ) async {
        // Arrange
        await arrange(tester);

        // Act
        changes.add(_cartOf('u2'));
        // With a duration: the change is delivered first, then one frame drawn.
        await tester.pump(Duration.zero);

        // Assert
        expect(shownTotal(tester), isNull);
      });

      testWidgets('should show the bill of the new account when its answer '
          'comes', (tester) async {
        // Arrange
        await arrange(tester);

        // Act
        await change(tester, _cartOf('u2'));
        await answerLast(tester, 50);

        // Assert
        expect(pricedUids, ['u1', 'u2']);
        expect(shownTotal(tester), 50);
      });
    });
  });

  // The real cart pricing and delivery place blocs: a picked area, or a change
  // of the admin, goes through the place and the pricing to the bill.
  group('createRouter cart delivery place', () {
    final l10n = lookupAppLocalizations(const Locale('ar'));
    const change = 'تغيير';
    const areasTitle = 'إلى أين التوصيل';

    /// How long the server takes to price a cart.
    const pricingTime = Duration(seconds: 1);

    DeliveryArea area(String id, String name, int fee) => DeliveryArea(
      id: id,
      name: name,
      group: AreaGroup.city,
      fee: FixedFee(amount: fee, minutes: 45),
      isOpen: true,
      center: const GeoLocation(lat: 30, lng: 31),
      limitKm: 1,
    );

    /// What the admin has now. The server prices with it too.
    late List<DeliveryArea> areas;
    late StreamController<ApiResult<List<DeliveryArea>>> areaChanges;

    /// The area of each pricing, in order.
    late List<String?> pricedAreas;
    late DeliveryPlaceBloc placeBloc;
    late AddressesBloc addressesBloc;

    setUpAll(() {
      registerFallbackValue((
        uid: '',
        cart: Cart.empty,
        useBalance: false,
        areaId: null,
      ));
      registerFallbackValue((uid: '', place: const NoPlace()));
    });

    setUp(() {
      areas = [area('station', 'المحطة', 25), area('market', 'السوق', 35)];
      areaChanges = StreamController.broadcast();
      addTearDown(areaChanges.close);
      pricedAreas = [];
      sl
        ..registerFactory<CartMenuBloc>(() {
          final bloc = _MockCartMenuBloc();
          whenListen(
            bloc,
            const Stream<CartMenuState>.empty(),
            initialState: const CartMenuState(),
          );
          return bloc;
        })
        ..registerFactory<AreasBloc>(
          () => AreasBloc(
            _watchAreas(() => areas, areaChanges.stream),
            _MockStartAreasSync(),
          ),
        );
    });

    Future<ApiResult<CartPreview>> price(String? areaId) async {
      pricedAreas.add(areaId);
      final fee = switch (areas.where((a) => a.id == areaId).firstOrNull?.fee) {
        FixedFee(:final amount) => amount,
        _ => null,
      };
      await Future<void>.delayed(pricingTime);
      return ApiSuccess(
        CartPreview(
          lines: const {},
          subtotal: 60,
          code: null,
          codeRule: null,
          freeDelivery: null,
          balance: null,
          points: null,
          earn: null,
          deliveryFee: fee,
          delivery: fee == null
              ? null
              : DeliveryPriced(areaId: areaId!, fee: fee, isFree: false),
          savings: 0,
          total: 60 + (fee ?? 0),
        ),
      );
    }

    /// Ends the pricing that runs.
    Future<void> settlePricing(WidgetTester tester) async {
      await tester.pump(pricingTime);
      await tester.pumpAndSettle();
    }

    Future<void> goTo(WidgetTester tester, GoRouter router, String path) async {
      router.go(path);
      await tester.pumpAndSettle();
      await settlePricing(tester);
    }

    /// The priced cart tab, with [stored] as the place of the account and its
    /// saved [addresses].
    Future<GoRouter> pumpCart(
      WidgetTester tester, {
      DeliveryPlace stored = const AreaPlace('station'),
      List<Address> addresses = const [],
      AuthState auth = const AuthGuest(),
    }) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          // The skeleton shines for ever, so it would never settle.
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAllTestValues);

      final previewCart = _MockPreviewCart();
      when(() => previewCart(any())).thenAnswer((invocation) {
        final request =
            invocation.positionalArguments.single
                as ({String uid, Cart cart, bool useBalance, String? areaId});
        return price(request.areaId);
      });
      final loadLastBill = _MockLoadLastBill();
      when(() => loadLastBill(any())).thenAnswer(
        (_) async => ApiSuccess(LocalBill(subtotal: 60, unavailable: const {})),
      );
      final cartPageBloc = CartPageBloc(previewCart, loadLastBill);
      addTearDown(() => unawaited(cartPageBloc.close()));
      _registerCheckout(previewCart: previewCart, loadLastBill: loadLastBill);

      final loadPlace = _MockLoadDeliveryPlace();
      when(() => loadPlace(any())).thenAnswer((_) async => ApiSuccess(stored));
      final savePlace = _MockSaveDeliveryPlace();
      when(() => savePlace(any()))
          .thenAnswer((_) async => const ApiSuccess(null));
      final repository = _FakeAddressesRepository(addresses);
      final watchAddresses = WatchAddresses(repository);
      final saveAddress = SaveAddress(repository);
      final watchAreas = _watchAreas(() => areas, areaChanges.stream);
      final startAreasSync = _MockStartAreasSync();
      sl.registerFactory<AddressFormBloc>(
        () => AddressFormBloc(
          NewAddressId(repository),
          watchAreas,
          watchAddresses,
          _MockReadLocation(),
          _MockOpenLocationSettings(),
          saveAddress,
          startAreasSync,
        ),
      );
      placeBloc = DeliveryPlaceBloc(
        loadPlace,
        savePlace,
        watchAreas,
        watchAddresses,
      );
      addressesBloc = AddressesBloc(
        watchAddresses,
        watchAreas,
        startAreasSync,
        DeleteAddress(repository),
        saveAddress,
      );
      addTearDown(() {
        unawaited(placeBloc.close());
        unawaited(addressesBloc.close());
      });

      final router = await pumpRouter(
        tester,
        Flavor.prod,
        cart: _cartOf('u1'),
        cartPageBloc: cartPageBloc,
        realPlace: placeBloc,
        realAddresses: addressesBloc,
        auth: auth,
      );
      // As `PlaceAccountListener` does.
      placeBloc.add(const DeliveryPlaceUserChanged('u1'));
      addressesBloc.add(const AddressesUserChanged('u1'));
      await goTo(tester, router, AppRoutes.cart);
      return router;
    }

    Future<void> changeFee(WidgetTester tester, int fee) async {
      areas = [area('station', 'المحطة', fee), areas.last];
      areaChanges.add(ApiSuccess(areas));
      await tester.pumpAndSettle();
      await settlePricing(tester);
    }

    Future<void> pick(WidgetTester tester, String name) async {
      await tester.tap(find.text(change));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byWidgetPredicate((w) => w is AreaRow && w.area.name == name),
      );
      await tester.pumpAndSettle();
    }

    Finder placeText(String text) => find.descendant(
      of: find.byType(CartPlaceRow),
      matching: find.text(text),
    );

    Finder feeMessage(int fee) =>
        find.text('تغيرت رسوم التوصيل إلى ${l10n.money(fee)}');

    int? shownTotal(WidgetTester tester) => switch (tester
        .widgetList<CartBillCard>(find.byType(CartBillCard))
        .firstOrNull
        ?.bill) {
      FullBill(:final preview) => preview.total,
      _ => null,
    };

    testWidgets('should show the new area at once over the skeleton when one '
        'is picked', (tester) async {
      // Arrange
      await pumpCart(tester);
      expect(shownTotal(tester), 85);

      // Act
      await pick(tester, 'السوق');

      // Assert
      expect(placeText('التوصيل إلى السوق'), findsOneWidget);
      expect(find.byType(CartBillSkeleton), findsOneWidget);
      expect(shownTotal(tester), isNull);

      // The pricing ends before the test does.
      await settlePricing(tester);
    });

    testWidgets('should show the bill of the new area, priced once, when its '
        'answer comes', (tester) async {
      // Arrange
      await pumpCart(tester);
      pricedAreas.clear();
      await pick(tester, 'السوق');

      // Act
      await settlePricing(tester);

      // Assert
      expect(pricedAreas, ['market']);
      expect(shownTotal(tester), 95);
      expect(feeMessage(35), findsOneWidget);
    });

    testWidgets('should price nothing when the current area is picked', (
      tester,
    ) async {
      // Arrange
      await pumpCart(tester);
      pricedAreas.clear();

      // Act
      await pick(tester, 'المحطة');
      await settlePricing(tester);

      // Assert
      expect(pricedAreas, isEmpty);
      expect(shownTotal(tester), 85);
    });

    testWidgets('should keep the picked area with no pricing when the menu '
        'is opened and the cart again', (tester) async {
      // Arrange
      final router = await pumpCart(tester);
      await pick(tester, 'السوق');
      await settlePricing(tester);
      pricedAreas.clear();

      // Act
      await goTo(tester, router, AppRoutes.menu);
      await goTo(tester, router, AppRoutes.cart);

      // Assert
      expect(placeText('التوصيل إلى السوق'), findsOneWidget);
      expect(shownTotal(tester), 95);
      expect(pricedAreas, isEmpty);
    });

    testWidgets('should open the live areas when the cart is opened again', (
      tester,
    ) async {
      // Arrange
      final router = await pumpCart(tester);
      await tester.tap(find.text(change));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(180, 10));
      await tester.pumpAndSettle();
      await goTo(tester, router, AppRoutes.menu);
      areas = [...areas, area('school', 'المدارس', 40)];
      areaChanges.add(ApiSuccess(areas));
      await goTo(tester, router, AppRoutes.cart);

      // Act
      await tester.tap(find.text(change));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(AreaRow), findsNWidgets(3));
    });

    testWidgets('should open the checkout as a pickup and keep the place when '
        'the pickup is chosen', (tester) async {
      // Arrange
      final router = await pumpCart(tester, auth: _signedIn);
      await tester.tap(find.text(change));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.areasNotListed));
      await tester.pumpAndSettle();

      // Act
      await tester.tap(find.text(l10n.areaPickup));
      await tester.pumpAndSettle();

      // Assert
      expect(router.state.uri.toString(), '/checkout?method=pickup');
      expect(find.text(l10n.checkoutBranchName), findsOneWidget);
      expect(_checkoutBlocOf(tester).state.draft.method, CheckoutMethod.pickup);
      expect(placeBloc.state.place, const AreaPlace('station'));
    });

    testWidgets('should take the area with no error when the tab changed under '
        'the areas', (tester) async {
      // Arrange
      final router = await pumpCart(tester);
      await tester.tap(find.text(change));
      await tester.pumpAndSettle();
      await goTo(tester, router, AppRoutes.menu);
      expect(find.text(areasTitle), findsOneWidget);

      // Act
      await tester.tap(
        find.byWidgetPredicate((w) => w is AreaRow && w.area.name == 'السوق'),
      );
      await tester.pumpAndSettle();
      await settlePricing(tester);

      // Assert
      expect(tester.takeException(), isNull);
      expect(placeBloc.state.place, const AreaPlace('market'));
    });

    testWidgets(
      'should say the new fee once when it changes on the open cart',
      (tester) async {
        // Arrange
        final router = await pumpCart(tester);

        // Act
        await changeFee(tester, 40);
        final first = feeMessage(40).evaluate().length;
        await tester.pump(const Duration(seconds: 5));
        await goTo(tester, router, AppRoutes.menu);
        await goTo(tester, router, AppRoutes.cart);

        // Assert
        expect((first, feeMessage(40).evaluate().length), (1, 0));
        expect(shownTotal(tester), 100);
      },
    );

    group('fee that changes while the menu is open', () {
      testWidgets('should not be said on the menu when it is priced', (
        tester,
      ) async {
        // Arrange
        final router = await pumpCart(tester);
        await goTo(tester, router, AppRoutes.menu);

        // Act
        await changeFee(tester, 40);

        // Assert
        expect(pricedAreas.last, 'station');
        expect(feeMessage(40), findsNothing);
      });

      testWidgets('should be said once when the cart opens', (tester) async {
        // Arrange
        final router = await pumpCart(tester);
        await goTo(tester, router, AppRoutes.menu);
        await changeFee(tester, 40);

        // Act
        await goTo(tester, router, AppRoutes.cart);
        final first = feeMessage(40).evaluate().length;
        await tester.pump(const Duration(seconds: 5));
        await goTo(tester, router, AppRoutes.menu);
        await goTo(tester, router, AppRoutes.cart);

        // Assert
        expect((first, feeMessage(40).evaluate().length), (1, 0));
      });

      testWidgets('should not be said when it changed back before the cart '
          'opens', (tester) async {
        // Arrange
        final router = await pumpCart(tester);
        await goTo(tester, router, AppRoutes.menu);
        await changeFee(tester, 40);
        await changeFee(tester, 25);

        // Act
        await goTo(tester, router, AppRoutes.cart);

        // Assert
        expect(find.byType(SnackBar), findsNothing);
        expect(shownTotal(tester), 85);
      });
    });

    // The real addresses and form blocs too, over addresses in memory.
    group('with saved addresses', () {
      const sheetTitle = 'التوصيل إلى';
      const areaOnly = 'اختيار المنطقة فقط';
      const addNew = 'إضافة عنوان جديد';
      const atHome = AddressPlace(addressId: 'home', areaId: 'station');

      Address address(String id, AddressLabel label, String areaId, int day) =>
          Address(
            id: id,
            label: label,
            areaId: areaId,
            description: 'بجوار البنك الزراعي',
            location: null,
            createdAt: DateTime.utc(2026, 12, day),
          );

      final sheet = find.byType(BottomSheet, skipOffstage: false);

      Future<void> tapText(WidgetTester tester, String text) async {
        await tester.tap(find.text(text));
        await tester.pumpAndSettle();
      }

      /// The open sheet over the priced cart tab. «البيت» is the place, with one
      /// more address in its area and one in another.
      Future<GoRouter> pumpSheet(
        WidgetTester tester, {
        AuthState auth = const AuthSignedIn(
          AppUser(uid: 'u1', hasProfile: true),
        ),
      }) async {
        final router = await pumpCart(
          tester,
          stored: atHome,
          addresses: [
            address('home', const HomeLabel(), 'station', 1),
            address('family', const OtherLabel('بيت العائلة'), 'station', 2),
            address('work', const WorkLabel(), 'market', 3),
          ],
          auth: auth,
        );
        pricedAreas.clear();
        await tapText(tester, change);
        expect(find.text(sheetTitle), findsOneWidget);
        return router;
      }

      Future<void> tapArea(WidgetTester tester, String name) async {
        await tester.tap(
          find.byWidgetPredicate((w) => w is AreaRow && w.area.name == name),
        );
        await tester.pumpAndSettle();
      }

      testWidgets('should show the new address at once over the skeleton when '
          'one in another area is picked', (tester) async {
        // Arrange
        await pumpSheet(tester);

        // Act
        await tapText(tester, 'العمل');

        // Assert
        expect(placeText('التوصيل إلى العمل'), findsOneWidget);
        expect(placeText('السوق'), findsOneWidget);
        expect(find.byType(CartBillSkeleton), findsOneWidget);

        // The pricing ends before the test does.
        await settlePricing(tester);
      });

      testWidgets('should show the bill of its area, priced once, when the '
          'answer comes', (tester) async {
        // Arrange
        await pumpSheet(tester);
        await tapText(tester, 'العمل');

        // Act
        await settlePricing(tester);

        // Assert
        expect(pricedAreas, ['market']);
        expect(shownTotal(tester), 95);
      });

      testWidgets('should change the row and price nothing when another one in '
          'the same area is picked', (tester) async {
        // Arrange
        await pumpSheet(tester);

        // Act
        await tapText(tester, 'بيت العائلة');

        // Assert
        expect(placeText('التوصيل إلى بيت العائلة'), findsOneWidget);
        expect(pricedAreas, isEmpty);
        expect(shownTotal(tester), 85);
      });

      testWidgets('should change nothing when the current one is picked', (
        tester,
      ) async {
        // Arrange
        await pumpSheet(tester);

        // Act
        await tapText(tester, 'البيت');

        // Assert
        expect(sheet, findsNothing);
        expect(placeText('التوصيل إلى البيت'), findsOneWidget);
        expect(pricedAreas, isEmpty);
      });

      testWidgets('should show the area with no address when one is picked '
          'after «اختيار المنطقة فقط»', (tester) async {
        // Arrange
        await pumpSheet(tester);
        await tapText(tester, areaOnly);

        // Act
        await tapArea(tester, 'السوق');
        await settlePricing(tester);

        // Assert
        expect(placeText('التوصيل إلى السوق'), findsOneWidget);
        expect(placeBloc.state.place, const AreaPlace('market'));
        expect(shownTotal(tester), 95);
      });

      testWidgets('should choose nothing when the session ended under the '
          'sheet and an area is picked', (tester) async {
        // Arrange
        await pumpSheet(tester);
        // As `PlaceAccountListener` does.
        placeBloc.add(const DeliveryPlaceUserChanged(null));
        addressesBloc.add(const AddressesUserChanged(null));
        await tester.pumpAndSettle();

        // Act
        await tapText(tester, areaOnly);
        await tapArea(tester, 'السوق');

        // Assert
        expect(tester.takeException(), isNull);
        expect(placeBloc.state.place, const NoPlace());
      });

      testWidgets('should take the address with no error when the tab changed '
          'under the sheet', (tester) async {
        // Arrange
        final router = await pumpSheet(tester);
        await goTo(tester, router, AppRoutes.menu);

        // Act
        await tapText(tester, 'العمل');
        await settlePricing(tester);

        // Assert
        expect(tester.takeException(), isNull);
        expect(
          placeBloc.state.place,
          const AddressPlace(addressId: 'work', areaId: 'market'),
        );
      });

      group('«إضافة عنوان جديد»', () {
        testWidgets('should open a new form over the bottom nav when it is '
            'tapped', (tester) async {
          // Arrange
          final router = await pumpSheet(tester);

          // Act
          await tapText(tester, addNew);

          // Assert
          expect(router.state.uri.path, AppRoutes.address);
          expect(find.text(l10n.addressNew), findsOneWidget);
          expect(find.byType(HikaBottomNav), findsNothing);
          expect(sheet, findsNothing);
        });

        testWidgets('should open the form alone when the row is tapped as the '
            'sheet closes', (tester) async {
          // Arrange
          await pumpSheet(tester);
          final row = tester.widget<CartPlaceRow>(find.byType(CartPlaceRow));

          // Act
          await tester.tap(find.text(addNew));
          row.onTap();
          await tester.pumpAndSettle();

          // Assert
          expect(find.byType(AddressFormPage), findsOneWidget);
          expect(sheet, findsNothing);
        });

        testWidgets('should go back to the cart with the new address and its '
            'bill when it is saved', (tester) async {
          // Arrange
          final router = await pumpSheet(tester);
          await tapText(tester, addNew);
          await tester.tap(find.byType(HikaDropdownField));
          await tester.pumpAndSettle();
          await tapArea(tester, 'السوق');
          await tester.enterText(
            find.descendant(
              of: find.byType(HikaMultilineField),
              matching: find.byType(TextField),
            ),
            'خلف مدرسة الشهيد بيت من دورين لونه أصفر',
          );
          await tester.ensureVisible(find.text(l10n.addressOther));
          await tester.pumpAndSettle();
          await tapText(tester, l10n.addressOther);
          await tester.enterText(find.byType(TextField).last, 'المحل');
          await tester.pumpAndSettle();

          // Act
          await tapText(tester, l10n.addressSave);
          await settlePricing(tester);

          // Assert
          expect(router.state.uri.path, AppRoutes.cart);
          expect(sheet, findsNothing);
          expect(placeText('التوصيل إلى المحل'), findsOneWidget);
          expect(shownTotal(tester), 95);
        });

        testWidgets('should go back to the unchanged cart when the form is '
            'closed', (tester) async {
          // Arrange
          final router = await pumpSheet(tester);
          await tapText(tester, addNew);

          // Act
          await tester.tap(find.bySemanticsLabel(l10n.appBarBack));
          await tester.pumpAndSettle();
          await settlePricing(tester);

          // Assert
          expect(router.state.uri.path, AppRoutes.cart);
          expect(sheet, findsNothing);
          expect(placeBloc.state.place, atHome);
          expect(shownTotal(tester), 85);
        });

        testWidgets('should open the sheet again when the form was closed', (
          tester,
        ) async {
          // Arrange
          final router = await pumpSheet(tester);
          await tapText(tester, addNew);
          router.pop();
          await tester.pumpAndSettle();
          await settlePricing(tester);

          // Act
          await tapText(tester, change);

          // Assert
          expect(find.text(sheetTitle), findsOneWidget);
        });

        testWidgets('should open the sheet again when the form went without '
            'being closed', (tester) async {
          // Arrange
          final router = await pumpSheet(tester);
          await tapText(tester, addNew);
          await goTo(tester, router, AppRoutes.cart);

          // Act
          await tapText(tester, change);

          // Assert
          expect(find.text(sheetTitle), findsOneWidget);
        });

        testWidgets('should say the fee that changed under the sheet when the '
            'form closes as it opens', (tester) async {
          // Arrange
          final router = await pumpSheet(tester);
          await changeFee(tester, 40);
          expect(feeMessage(40), findsNothing);
          await tester.tap(find.text(addNew));
          await tester.pump();

          // Act
          router.pop();
          await tester.pumpAndSettle();

          // Assert
          expect(feeMessage(40), findsOneWidget);
        });

        testWidgets('should ask for the account, and open no form when that is '
            'closed, when there is none', (tester) async {
          // Arrange
          sl.registerFactory<SignInBloc>(() {
            final bloc = _MockSignInBloc();
            whenListen(
              bloc,
              const Stream<SignInState>.empty(),
              initialState: const SignInIdle(),
            );
            return bloc;
          });
          final router = await pumpSheet(tester, auth: const AuthGuest());
          await tapText(tester, addNew);
          expect(find.byType(AuthPage), findsOneWidget);

          // Act
          router.pop(false);
          await tester.pumpAndSettle();
          await settlePricing(tester);

          // Assert
          expect(router.state.uri.path, AppRoutes.cart);
          expect(find.byType(AddressFormPage), findsNothing);
          expect(placeBloc.state.place, atHome);
        });
      });
    });
  });

  // The real cart, pricing and details blocs: an edit goes from the cart,
  // through the page, and back.
  group('createRouter cart edit', () {
    final l10n = lookupAppLocalizations(const Locale('ar'));
    const rocketSlot = 'الصاروخ';

    ItemLine pizza(SizeKey size) => ItemLine(
      itemId: 'mix',
      name: 'بيتزا ميكس لحوم',
      qty: 2,
      unitPrice: size == SizeKey.medium ? 170 : 220,
      size: size,
    );
    final sauce = ItemLine(
      itemId: 'ranch',
      name: 'صوص رانش',
      qty: 1,
      unitPrice: 30,
    );
    MealLine mealWith(String rocketId) => MealLine(
      mealId: 'm1',
      name: 'وجبة هيكا',
      picks: [MealPick(itemId: rocketId)],
      qty: 1,
      unitPrice: 200,
    );

    MenuItem item(
      String id,
      String name, {
      List<ItemSize> sizes = const [],
      bool soldOut = false,
    }) => MenuItem(
      id: id,
      categoryId: 'c',
      name: name,
      price: sizes.isEmpty ? 30 : null,
      sizes: sizes,
      isBestSeller: false,
      isNew: false,
      soldOut: soldOut,
    );

    Menu menuWith({bool mediumOut = false, bool shrimpOut = false}) {
      final rockets = [
        item('shrimp', 'صاروخ جمبري', soldOut: shrimpOut),
        item('chicken', 'صاروخ فراخ'),
      ];
      final options = [
        for (final rocket in rockets) MealOption(item: rocket, priceDiff: 0),
      ];
      return Menu(
        categories: [
          MenuCategory(
            id: 'c',
            name: 'قسم',
            items: [
              item(
                'mix',
                'بيتزا ميكس لحوم',
                sizes: [
                  ItemSize(key: SizeKey.medium, price: 170, soldOut: mediumOut),
                  const ItemSize(
                    key: SizeKey.large,
                    price: 220,
                    soldOut: false,
                  ),
                ],
              ),
              item('ranch', 'صوص رانش'),
              ...rockets,
            ],
          ),
        ],
        meals: [
          Meal(
            id: 'm1',
            name: 'وجبة هيكا',
            price: 200,
            soldOut: false,
            slots: [
              MealSlot(
                name: rocketSlot,
                fixed: false,
                options: options,
                defaultOption: options.first,
              ),
            ],
          ),
        ],
      );
    }

    late CartBloc cartBloc;

    /// Every cart that was priced, in order.
    late List<Cart> priced;

    setUpAll(() {
      registerFallbackValue(const OrderSendLeft());
      registerFallbackValue(Cart.empty);
      registerFallbackValue((
        uid: '',
        cart: Cart.empty,
        useBalance: false,
        areaId: null,
      ));
    });

    /// The cart tab on [lines], with the live [menu] and the server's
    /// [statuses] by line key. With [realCartMenu] the extras are chosen from
    /// [menu], and [cartMenu] is not used.
    Future<GoRouter> pumpCart(
      WidgetTester tester,
      List<CartLine> lines, {
      Menu? menu,
      CartMenuState? cartMenu,
      bool realCartMenu = false,
      Map<String, LineStatus> statuses = const {},
      Size size = const Size(400, 1600),
    }) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final liveMenu = menu ?? menuWith();
      final watchMenu = _MockWatchMenu();
      when(watchMenu.call)
          .thenAnswer((_) => Stream.value(ApiSuccess(liveMenu)));
      final watchIsFavorite = _MockWatchIsFavorite();
      when(
        () => watchIsFavorite(
          uid: any(named: 'uid'),
          itemId: any(named: 'itemId'),
        ),
      ).thenAnswer((_) => const Stream.empty());
      sl
        ..unregister<MenuBloc>()
        ..registerFactory<MenuBloc>(
          () => mockMenuBloc(
            initial: MenuState(
              status: ViewStatus.success,
              sections: menuSections(liveMenu),
            ),
          ),
        )
        ..registerFactory<CartMenuBloc>(() {
          if (realCartMenu) {
            final watchPromoCodes = _MockWatchPromoCodes();
            when(watchPromoCodes.call)
                .thenAnswer((_) => Stream.value(const ApiSuccess([])));
            return CartMenuBloc(watchMenu, watchPromoCodes);
          }
          final bloc = _MockCartMenuBloc();
          whenListen(
            bloc,
            const Stream<CartMenuState>.empty(),
            initialState: cartMenu ?? CartMenuState(menu: liveMenu),
          );
          return bloc;
        })
        ..unregister<ItemDetailsBloc>()
        ..registerFactory<ItemDetailsBloc>(
          () => ItemDetailsBloc(
            watchMenu,
            _MockStartMenuSync(),
            watchIsFavorite,
            _MockSetFavorite(),
          ),
        )
        ..unregister<MealDetailsBloc>()
        ..registerFactory<MealDetailsBloc>(
          () => MealDetailsBloc(watchMenu, _MockStartMenuSync()),
        );

      priced = [];
      final previewCart = _MockPreviewCart();
      when(() => previewCart(any())).thenAnswer((invocation) async {
        final (uid: _, :cart, useBalance: _, areaId: _) =
            invocation.positionalArguments.single
                as ({String uid, Cart cart, bool useBalance, String? areaId});
        priced.add(cart);
        return ApiSuccess(
          CartPreview(
            lines: {
              for (final line in cart.lines)
                line.key:
                    statuses[line.key] ?? LineOk(unitPrice: line.unitPrice),
            },
            subtotal: 0,
            code: null,
            codeRule: null,
            freeDelivery: null,
            balance: null,
            points: null,
            earn: null,
            deliveryFee: null,
            delivery: null,
            savings: 0,
            total: 0,
          ),
        );
      });
      final loadLastBill = _MockLoadLastBill();
      when(() => loadLastBill(any())).thenAnswer(
        (_) async => ApiSuccess(LocalBill(subtotal: 0, unavailable: const {})),
      );

      final repository = _MockCartRepository();
      when(() => repository.load('u1'))
          .thenAnswer((_) async => ApiSuccess(Cart(lines: lines)));
      when(() => repository.save('u1', any()))
          .thenAnswer((_) async => const ApiSuccess(null));
      cartBloc = CartBloc(
        LoadCart(repository),
        AddToCart(repository),
        ChangeLineQty(repository),
        SetPromoCode(repository),
        ReplaceLine(repository),
        AcceptLinePrices(repository),
        ClearCart(repository),
        RestoreCart(repository),
        EmptyCart(repository),
        ReturnLines(repository),
      )..add(const CartUserChanged('u1'));
      addTearDown(() => unawaited(cartBloc.close()));

      final router = await pumpRouter(
        tester,
        Flavor.prod,
        realCart: cartBloc,
        cartPageBloc: realPageBloc(previewCart, loadLastBill),
        auth: const AuthSignedIn(AppUser(uid: 'u1', hasProfile: true)),
      );
      router.go(AppRoutes.cart);
      await tester.pumpAndSettle();
      return router;
    }

    Finder rowAt(int index) => find.byType(CartLineRow).at(index);

    Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    /// Opens the sheet of the first line that has «عرض التفاصيل».
    Future<void> openDetails(WidgetTester tester) =>
        tapAndSettle(tester, find.text(l10n.cartLineDetails).first);

    /// Opens the edit page of that line, through its sheet.
    Future<void> openEdit(WidgetTester tester) async {
      await openDetails(tester);
      await tapAndSettle(tester, find.text(l10n.cartEditLine));
    }

    Future<void> chooseLarge(WidgetTester tester) =>
        tapAndSettle(tester, find.text(l10n.itemSizeLarge));

    Future<void> save(WidgetTester tester) =>
        tapAndSettle(tester, find.text(l10n.itemSaveEdit));

    testWidgets('should close the sheet and fill the item page with the line '
        'when «تعديل» is tapped', (tester) async {
      // Arrange
      await pumpCart(tester, [pizza(SizeKey.large), sauce]);
      await openDetails(tester);

      // Act
      await tapAndSettle(tester, find.text(l10n.cartEditLine));

      // Assert
      expect(find.byType(BottomSheet, skipOffstage: false), findsNothing);
      expect(find.byType(ItemDetailsPage), findsOneWidget);
      expect(find.text(l10n.itemSaveEdit), findsOneWidget);
      // Two pieces of the large size, 220 each.
      expect(find.text(l10n.money(440)), findsOneWidget);
    });

    for (final (name, close) in <(String, Future<void> Function(WidgetTester))>[
      (
        '«إغلاق» is tapped',
        (tester) => tester.tap(find.text(l10n.cartDetailsClose)),
      ),
      (
        'it is swiped down',
        (tester) =>
            tester.fling(find.byType(BottomSheet), const Offset(0, 400), 1000),
      ),
      (
        'the space over it is tapped',
        (tester) => tester.tapAt(const Offset(200, 20)),
      ),
    ]) {
      testWidgets('should go back to the same cart when $name', (tester) async {
        // Arrange
        final lines = [pizza(SizeKey.medium), sauce];
        await pumpCart(tester, lines);
        await openDetails(tester);

        // Act
        await close(tester);
        await tester.pumpAndSettle();

        // Assert
        expect(find.byType(BottomSheet), findsNothing);
        expect(find.byType(CartPage), findsOneWidget);
        expect(cartBloc.state.cart, Cart(lines: lines));
      });
    }

    testWidgets('should cover the bottom nav when the sheet is open', (
      tester,
    ) async {
      // Arrange
      await pumpCart(tester, [pizza(SizeKey.medium)]);

      // Act
      await openDetails(tester);

      // Assert: 1600 is the height of the screen.
      expect(tester.getBottomLeft(find.byType(BottomSheet)).dy, 1600);
      expect(find.text(l10n.navMenu).hitTestable(), findsNothing);
    });

    testWidgets('should show the new choices in the same place when an item is '
        'saved', (tester) async {
      // Arrange
      await pumpCart(tester, [pizza(SizeKey.medium), sauce]);
      await openEdit(tester);
      await chooseLarge(tester);

      // Act
      await save(tester);

      // Assert
      expect(find.byType(CartLineRow), findsNWidgets(2));
      expect(
        find.descendant(of: rowAt(0), matching: find.text(l10n.itemSizeLarge)),
        findsOneWidget,
      );
    });

    testWidgets('should show the new part in the same place when a meal is '
        'saved', (tester) async {
      // Arrange
      await pumpCart(tester, [mealWith('shrimp'), sauce]);
      await openEdit(tester);
      await tapAndSettle(tester, find.text(l10n.mealSlotChange));
      // The first text stands in for the photo.
      await tapAndSettle(
        tester,
        find
            .descendant(
              of: find.byType(BottomSheet),
              matching: find.text('صاروخ فراخ'),
            )
            .last,
      );

      // Act
      await save(tester);

      // Assert
      expect(find.byType(CartLineRow), findsNWidgets(2));
      expect(
        find.descendant(of: rowAt(0), matching: find.text('صاروخ فراخ')),
        findsOneWidget,
      );
    });

    testWidgets('should price the cart once with the new choices when an item '
        'is saved', (tester) async {
      // Arrange
      await pumpCart(tester, [pizza(SizeKey.medium), sauce]);
      await openEdit(tester);
      await chooseLarge(tester);
      priced.clear();

      // Act
      await save(tester);

      // Assert
      expect(priced, [
        Cart(lines: [pizza(SizeKey.large), sauce]),
      ]);
    });

    testWidgets('should show one line and say it when the line becomes like '
        'another one', (tester) async {
      // Arrange
      await pumpCart(tester, [pizza(SizeKey.medium), pizza(SizeKey.large)]);
      await openEdit(tester);
      await chooseLarge(tester);

      // Act
      await save(tester);

      // Assert
      expect(find.byType(CartLineRow), findsOneWidget);
      expect(find.text(l10n.cartLineMerged), findsOneWidget);
    });

    testWidgets('should open the meal page and the sheet of the part when its '
        'fix is tapped', (tester) async {
      // Arrange
      final line = mealWith('shrimp');
      await pumpCart(
        tester,
        [line],
        menu: menuWith(shrimpOut: true),
        statuses: {
          line.key: const LineMealPartOut(unitPrice: 200, outItemId: 'shrimp'),
        },
      );

      // Act
      await tapAndSettle(
        tester,
        find.text(l10n.mealSlotChangeLabel(rocketSlot)),
      );

      // Assert
      expect(find.byType(MealDetailsPage), findsOneWidget);
      expect(find.text(l10n.mealSwapTitle(rocketSlot)), findsOneWidget);
    });

    testWidgets(
      'should open the meal page with no sheet when «تعديل» of a line '
      'with a part out is tapped',
      (tester) async {
        // Arrange
        final line = mealWith('shrimp');
        await pumpCart(
          tester,
          [line],
          menu: menuWith(shrimpOut: true),
          statuses: {
            line.key: const LineMealPartOut(
              unitPrice: 200,
              outItemId: 'shrimp',
            ),
          },
        );

        // Act
        await openEdit(tester);

        // Assert
        expect(find.byType(MealDetailsPage), findsOneWidget);
        expect(find.byType(BottomSheet), findsNothing);
      },
    );

    testWidgets('should open the item page with the size notice when the size '
        'fix is tapped', (tester) async {
      // Arrange
      final line = pizza(SizeKey.medium);
      await pumpCart(
        tester,
        [line],
        menu: menuWith(mediumOut: true),
        statuses: {line.key: const LineSoldOut(unitPrice: 170)},
      );

      // Act
      await tapAndSettle(tester, find.text(l10n.cartChangeSize));

      // Assert
      expect(find.byType(ItemDetailsPage), findsOneWidget);
      expect(
        find.text(
          l10n.itemSizeSwapNotice(SizeKey.medium.name, SizeKey.large.name),
        ),
        findsOneWidget,
      );
    });

    testWidgets('should keep the cart when the page is left with no save', (
      tester,
    ) async {
      // Arrange
      final lines = [pizza(SizeKey.medium), sauce];
      await pumpCart(tester, lines);
      await openEdit(tester);
      await chooseLarge(tester);

      // Act
      await tapAndSettle(tester, find.bySemanticsLabel(l10n.appBarBack));

      // Assert
      expect(find.byType(CartPage), findsOneWidget);
      expect(cartBloc.state.cart, Cart(lines: lines));
    });

    testWidgets('should put the line in its place when its new price was '
        'accepted on leaving', (tester) async {
      // Arrange
      final line = pizza(SizeKey.medium);
      await pumpCart(
        tester,
        [line, sauce],
        statuses: {
          line.key: const LinePriceChanged(unitPrice: 180, oldUnitPrice: 170),
        },
      );
      await openEdit(tester);
      expect(cartBloc.state.cart.lines.first, line.withUnitPrice(180));
      await chooseLarge(tester);

      // Act
      await save(tester);

      // Assert
      expect(cartBloc.state.cart.lines, [pizza(SizeKey.large), sauce]);
    });

    group('empty', () {
      const ranch = MenuItem(
        id: 'ranch',
        categoryId: 'c',
        name: 'صوص رانش',
        price: 30,
        isBestSeller: true,
        isNew: false,
        soldOut: false,
      );
      const code = 'HIKA20';
      final cartMenu = CartMenuState(
        menu: menuWith(),
        bestSellers: const [ranch],
        offer: CodeOffer(
          code: PromoCode(
            code: code,
            value: const PercentOff(20),
            endsAt: DateTime(2026, 12, 20, 23),
          ),
          lastDay: DateTime.utc(2026, 12, 20),
          daysLeft: 1,
        ),
      );

      testWidgets('should stay empty with the code on the cart when «استخدام» '
          'is tapped', (tester) async {
        // Arrange
        await pumpCart(tester, const [], cartMenu: cartMenu);

        // Act
        await tapAndSettle(tester, find.text(l10n.offerUse));

        // Assert
        expect(cartBloc.state.cart, Cart(promoCode: code));
        expect(find.text(l10n.cartEmptyTitle), findsOneWidget);
        expect(find.text(l10n.offerCodeInCart), findsOneWidget);
      });

      testWidgets('should show the cart with the line when the plus of a '
          'simple item is tapped', (tester) async {
        // Arrange
        await pumpCart(tester, const [], cartMenu: cartMenu);

        // Act
        await tapAndSettle(
          tester,
          find.bySemanticsLabel(l10n.menuAddItem(ranch.name)),
        );

        // Assert
        expect(cartBloc.state.cart.lines, [sauce]);
        expect(find.byType(CartLineRow), findsOneWidget);
        expect(find.text(l10n.cartEmptyTitle), findsNothing);
      });

      testWidgets('should bring the lines back when «تراجع» is tapped after '
          'clearing the cart', (tester) async {
        // Arrange
        final lines = [pizza(SizeKey.medium), sauce];
        await pumpCart(tester, lines, cartMenu: cartMenu);
        await tapAndSettle(tester, find.text(l10n.cartClear));
        expect(find.text(l10n.cartEmptyTitle), findsOneWidget);

        // Act
        await tapAndSettle(tester, find.text(l10n.snackbarUndo));

        // Assert
        expect(cartBloc.state.cart.lines, lines);
        expect(find.byType(CartLineRow), findsNWidgets(2));
      });
    });

    group('extras', () {
      MenuItem extra(String id, String name, int price) => MenuItem(
        id: id,
        categoryId: 'sides',
        name: name,
        price: price,
        isBestSeller: false,
        isNew: false,
        soldOut: false,
        showInCart: true,
      );
      final can = extra('can', 'كانز', 20);
      final fries = extra('fries', 'باكيت بطاطس', 30);
      final lines = [pizza(SizeKey.medium), sauce];
      final canLine = ItemLine(
        itemId: 'can',
        name: 'كانز',
        qty: 1,
        unitPrice: 20,
      );

      /// The cart tab on [lines], with the extras chosen from the live menu.
      Future<GoRouter> pumpExtras(
        WidgetTester tester, {
        Size size = const Size(400, 1600),
      }) => pumpCart(
        tester,
        lines,
        menu: Menu(
          categories: [
            ...menuWith().categories,
            MenuCategory(id: 'sides', name: 'إضافات', items: [can, fries]),
          ],
          meals: const [],
        ),
        realCartMenu: true,
        size: size,
      );

      Finder cardOf(MenuItem item) => find.byWidgetPredicate(
        (w) => w is CrossSellCard && w.item.id == item.id,
      );

      Finder plusOf(MenuItem item) =>
          find.bySemanticsLabel(l10n.menuAddItem(item.name));

      Future<void> openPage(WidgetTester tester, MenuItem item) => tapAndSettle(
        tester,
        find.descendant(
          of: cardOf(item),
          matching: find.text(l10n.money(item.price!)),
        ),
      );

      testWidgets('should open the page of the item when its card is tapped', (
        tester,
      ) async {
        // Arrange
        await pumpExtras(tester);

        // Act
        await openPage(tester, can);

        // Assert
        expect(find.byType(ItemDetailsPage), findsOneWidget);
        expect(find.text(l10n.itemAddToCart), findsOneWidget);
      });

      testWidgets('should go back to the cart with the same cards when back is '
          'tapped on that page', (tester) async {
        // Arrange
        await pumpExtras(tester);
        await openPage(tester, can);

        // Act
        await tapAndSettle(tester, find.bySemanticsLabel(l10n.appBarBack));

        // Assert
        expect(find.byType(ItemDetailsPage), findsNothing);
        expect(cardOf(can), findsOneWidget);
        expect(cardOf(fries), findsOneWidget);
      });

      testWidgets('should hide the card with no scroll when its item was added '
          'on that page', (tester) async {
        // Arrange
        await pumpExtras(tester, size: const Size(400, 900));
        final titleTop = tester.getTopLeft(find.text(l10n.cartYourOrder)).dy;
        await openPage(tester, can);

        // Act
        await tapAndSettle(tester, find.text(l10n.itemAddToCart));

        // Assert
        expect(cartBloc.state.cart.lines, [...lines, canLine]);
        expect(cardOf(can), findsNothing);
        expect(tester.getTopLeft(find.text(l10n.cartYourOrder)).dy, titleTop);
      });

      testWidgets('should keep the card in every frame at the same place when '
          'its plus is tapped', (tester) async {
        // Arrange
        await pumpExtras(tester, size: const Size(400, 900));
        final top = tester.getTopLeft(cardOf(can));

        // Act
        await tester.tap(plusOf(can));
        final tops = <Offset>{};
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 16));
          tops.add(tester.getTopLeft(cardOf(can)));
        }
        // The pricing waits for its debounce.
        await tester.pumpAndSettle();

        // Assert
        expect(find.byType(CartLineRow), findsNWidgets(3));
        expect(tops, {top});
      });

      testWidgets('should hide the card of an item in the cart when another '
          'tab is opened and the cart again', (tester) async {
        // Arrange
        final router = await pumpExtras(tester);
        await tapAndSettle(tester, plusOf(can));

        // Act
        router.go(AppRoutes.menu);
        await tester.pumpAndSettle();
        router.go(AppRoutes.cart);
        await tester.pumpAndSettle();

        // Assert
        expect(cardOf(can), findsNothing);
        expect(cardOf(fries), findsOneWidget);
      });

      testWidgets('should choose the cards again when «تراجع» is tapped after '
          'clearing the cart', (tester) async {
        // Arrange
        await pumpExtras(tester);
        await tapAndSettle(tester, plusOf(can));
        expect(cardOf(can), findsOneWidget);
        await tapAndSettle(tester, find.text(l10n.cartClear));

        // Act
        await tapAndSettle(tester, find.text(l10n.snackbarUndo));

        // Assert
        expect(cardOf(can), findsNothing);
        expect(cardOf(fries), findsOneWidget);
      });

      testWidgets('should price the cart once when a plus is tapped', (
        tester,
      ) async {
        // Arrange
        await pumpExtras(tester);
        priced.clear();

        // Act
        await tapAndSettle(tester, plusOf(can));
        await tester.pump(const Duration(seconds: 1));

        // Assert
        expect(priced, [
          Cart(lines: [...lines, canLine]),
        ]);
      });
    });

    for (final (name, page) in [
      ('بيتزا ميكس لحوم', ItemDetailsPage),
      ('وجبة هيكا', MealDetailsPage),
    ]) {
      testWidgets('should open the page to add when «$name» is tapped on the '
          'menu', (tester) async {
        // Arrange
        final router = await pumpCart(tester, [pizza(SizeKey.medium)]);
        router.go(AppRoutes.menu);
        await tester.pumpAndSettle();

        // Act: the first text stands in for the photo.
        await tapAndSettle(tester, find.text(name).last);

        // Assert
        expect(find.byType(page), findsOneWidget);
        expect(find.text(l10n.itemAddToCart), findsOneWidget);
        expect(find.text(l10n.itemSaveEdit), findsNothing);
      });
    }
  });

  // The real form, areas and delivery place blocs.
  // The real checkout page over the real cart and checkout blocs: what the
  // server is asked, and the account (checkout 06 Q1, Q5, Q6, Q21, Q29).
  group('createRouter checkout', () {
    final l10n = lookupAppLocalizations(const Locale('ar'));
    final cart = _cartOf('u1');
    final request = (
      uid: 'u1',
      cart: cart.cart,
      useBalance: false,
      areaId: null,
    );
    const otherSignedIn = AuthSignedIn(AppUser(uid: 'u2', hasProfile: true));

    late _MockPreviewCart previewCart;
    late _MockLoadLastBill loadLastBill;
    late _MockGetAccountPhone getAccountPhone;
    late _MockCheckoutRemoteDataSource remote;
    late StreamController<AuthState> authChanges;
    late StreamController<CartState> cartChanges;
    late StreamController<DeliveryPlaceState> placeChanges;
    late StreamController<PhoneState> phoneChanges;

    /// The server's bill for [cart] with every line as it is, and [total].
    ApiResult<CartPreview> preview(Cart cart, {int total = 60}) => ApiSuccess(
      CartPreview(
        lines: {
          for (final line in cart.lines)
            line.key: LineOk(unitPrice: line.unitPrice),
        },
        subtotal: total,
        code: null,
        codeRule: null,
        freeDelivery: null,
        balance: null,
        points: null,
        earn: null,
        deliveryFee: null,
        delivery: null,
        savings: 0,
        total: total,
      ),
    );

    setUpAll(() {
      registerFallbackValue(const OrderSendLeft());
      registerFallbackValue(Cart.empty);
      registerFallbackValue((
        uid: '',
        cart: Cart.empty,
        useBalance: false,
        areaId: null,
      ));
    });

    setUp(() {
      previewCart = _MockPreviewCart();
      when(() => previewCart(request))
          .thenAnswer((_) async => preview(cart.cart));
      loadLastBill = _MockLoadLastBill();
      when(() => loadLastBill(any())).thenAnswer(
        (_) async => ApiSuccess(LocalBill(subtotal: 60, unavailable: const {})),
      );
      getAccountPhone = _MockGetAccountPhone();
      when(() => getAccountPhone('u1'))
          .thenAnswer((_) async => const ApiSuccess(_accountPhone));
      remote = _registerCheckout(
        previewCart: previewCart,
        loadLastBill: loadLastBill,
        getAccountPhone: getAccountPhone,
      );
      authChanges = StreamController<AuthState>.broadcast();
      cartChanges = StreamController<CartState>.broadcast();
      placeChanges = StreamController<DeliveryPlaceState>.broadcast();
      phoneChanges = StreamController<PhoneState>.broadcast();
      addTearDown(() {
        unawaited(authChanges.close());
        unawaited(cartChanges.close());
        unawaited(placeChanges.close());
        unawaited(phoneChanges.close());
      });
      sl
        ..registerFactory<CartMenuBloc>(() {
          final bloc = _MockCartMenuBloc();
          whenListen(
            bloc,
            const Stream<CartMenuState>.empty(),
            initialState: const CartMenuState(),
          );
          return bloc;
        })
        ..registerFactory<SignInBloc>(() {
          final bloc = _MockSignInBloc();
          whenListen(
            bloc,
            const Stream<SignInState>.empty(),
            initialState: const SignInIdle(),
          );
          return bloc;
        })
        ..registerFactory<PhoneBloc>(() {
          final bloc = _MockPhoneBloc();
          whenListen(
            bloc,
            phoneChanges.stream,
            initialState: const PhoneIdle(),
          );
          return bloc;
        });
    });

    /// The priced cart tab of a signed-in account. With [startAt] the app
    /// stays on that page, outside the shell, as under the splash.
    Future<GoRouter> pumpCart(
      WidgetTester tester, {
      AuthState auth = _signedIn,
      CartState cart = const CartState(),
      CartBloc? realCart,
      OrderSendBloc? sendBloc,
      WaitingTransferBloc? transferBloc,
      String? startAt,
    }) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          // The skeletons shine for ever, so they would never settle.
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final router = await pumpRouter(
        tester,
        Flavor.prod,
        cart: cart == const CartState() ? _cartOf('u1') : cart,
        cartChanges: cartChanges.stream,
        cartPageBloc: realPageBloc(previewCart, loadLastBill),
        realCart: realCart,
        placeChanges: placeChanges.stream,
        auth: auth,
        authChanges: authChanges.stream,
        sendBloc: sendBloc,
        transferBloc: transferBloc,
        initialLocation: startAt ?? AppRoutes.home,
      );
      if (startAt != null) return router;
      router.go(AppRoutes.cart);
      await tester.pumpAndSettle();
      return router;
    }

    /// The checkout, opened from the cart with «إتمام الطلب».
    Future<GoRouter> pumpCheckout(WidgetTester tester) async {
      final router = await pumpCart(tester);
      await tester.tap(find.text(l10n.cartCheckout));
      await tester.pumpAndSettle();
      return router;
    }

    Future<void> tapText(WidgetTester tester, String text) async {
      await tester.ensureVisible(find.text(text));
      await tester.pumpAndSettle();
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    /// The fixed button of the page.
    Future<void> tapButton(WidgetTester tester) async {
      await tester.tap(
        find.descendant(
          of: find.byType(CheckoutFooter),
          matching: find.byType(HikaButton),
        ),
      );
      await tester.pumpAndSettle();
    }

    /// Firebase drops the session: the shell shows its sheet, marks it as
    /// seen, and the cart and the place are a guest's.
    Future<void> loseSession(WidgetTester tester) async {
      authChanges
        ..add(const AuthGuest(sessionLost: true))
        ..add(const AuthGuest());
      cartChanges.add(const CartState());
      placeChanges.add(const DeliveryPlaceState());
      await tester.pumpAndSettle();
    }

    /// «تسجيل الدخول» on the sheet of the lost session: Auth opens.
    Future<void> openAuthFromSheet(WidgetTester tester) async {
      await tester.tap(find.text(l10n.sessionLostSignIn));
      await tester.pumpAndSettle();
      expect(find.byType(AuthPage), findsOneWidget);
    }

    /// [auth] signs in on the open Auth page, with its [cart] and its place,
    /// and Auth closes.
    Future<void> signInOnAuth(
      WidgetTester tester,
      GoRouter router,
      AuthState auth,
      CartState cart,
    ) async {
      authChanges.add(auth);
      cartChanges.add(cart);
      placeChanges.add(DeliveryPlaceState(uid: cart.uid, isReady: true));
      await tester.pumpAndSettle();
      router.pop(true);
      await tester.pumpAndSettle();
    }

    group('calls', () {
      testWidgets('should open on the bill of the cart with one options call '
          'and no new pricing when «إتمام الطلب» is tapped', (tester) async {
        // Arrange + Act
        final router = await pumpCheckout(tester);

        // Assert
        expect(router.state.uri.path, AppRoutes.checkout);
        expect(find.byType(CheckoutPage), findsOneWidget);
        final state = _checkoutBlocOf(tester).state;
        expect(state.pricing, CheckoutLoad.ready);
        expect(state.bill, isA<FullBill>());
        expect(state.times, CheckoutLoad.ready);
        verify(() => remote.options(any())).called(1);
        verify(() => previewCart(request)).called(1);
      });

      testWidgets('should ask once more for each when pickup is chosen, and '
          'not again on the way back and on pickup again', (tester) async {
        // Arrange
        await pumpCheckout(tester);
        clearInteractions(remote);
        clearInteractions(previewCart);

        // Act
        await tapText(tester, l10n.areaPickup);
        verify(() => remote.options(any())).called(1);
        verify(() => previewCart(request)).called(1);
        await tapText(tester, l10n.checkoutDelivery);
        await tapText(tester, l10n.areaPickup);

        // Assert
        expect(find.text(l10n.checkoutBranchName), findsOneWidget);
        verifyNever(() => remote.options(any()));
        verifyNever(() => previewCart(request));
      });

      testWidgets('should ask nothing when the checkout is closed and opened '
          'again', (tester) async {
        // Arrange
        final router = await pumpCheckout(tester);
        clearInteractions(remote);
        clearInteractions(previewCart);

        // Act
        router.pop();
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.cartCheckout));
        await tester.pumpAndSettle();

        // Assert
        expect(find.byType(CheckoutPage), findsOneWidget);
        expect(_checkoutBlocOf(tester).state.times, CheckoutLoad.ready);
        verifyNever(() => remote.options(any()));
        verifyNever(() => previewCart(request));
      });

      testWidgets('should keep the bill when leaving the cart accepts its '
          'prices', (tester) async {
        // Arrange
        final line = cart.cart.lines.single;
        when(() => previewCart(any())).thenAnswer(
          (_) async => ApiSuccess(
            CartPreview(
              lines: {
                line.key: const LinePriceChanged(
                  unitPrice: 35,
                  oldUnitPrice: 30,
                ),
              },
              subtotal: 70,
              code: null,
              codeRule: null,
              freeDelivery: null,
              balance: null,
              points: null,
              earn: null,
              deliveryFee: null,
              delivery: null,
              savings: 0,
              total: 70,
            ),
          ),
        );
        final repository = _MockCartRepository();
        when(() => repository.load('u1'))
            .thenAnswer((_) async => ApiSuccess(cart.cart));
        when(() => repository.save('u1', any()))
            .thenAnswer((_) async => const ApiSuccess(null));
        final cartBloc = CartBloc(
          LoadCart(repository),
          AddToCart(repository),
          ChangeLineQty(repository),
          SetPromoCode(repository),
          ReplaceLine(repository),
          AcceptLinePrices(repository),
          ClearCart(repository),
          RestoreCart(repository),
          EmptyCart(repository),
          ReturnLines(repository),
        )..add(const CartUserChanged('u1'));
        addTearDown(() => unawaited(cartBloc.close()));
        await pumpCart(tester, realCart: cartBloc);

        // Act
        await tester.tap(find.text(l10n.cartCheckout));
        await tester.pumpAndSettle();

        // Assert
        final state = _checkoutBlocOf(tester).state;
        expect(state.cart.lines.single.unitPrice, 35);
        expect(state.pricing, CheckoutLoad.ready);
        expect(state.bill, isA<FullBill>());
        verify(() => previewCart(any())).called(1);
      });
    });

    group('opening', () {
      testWidgets('should open on pickup when the method is pickup', (
        tester,
      ) async {
        // Arrange
        final router = await pumpCart(tester);

        // Act
        unawaited(
          router.pushNamed(
            AppRoutes.checkoutName,
            queryParameters: AppRoutes.checkoutPickup,
          ),
        );
        await tester.pumpAndSettle();

        // Assert
        expect(find.text(l10n.checkoutBranchName), findsOneWidget);
        expect(
          _checkoutBlocOf(tester).state.draft.method,
          CheckoutMethod.pickup,
        );
      });

      testWidgets('should go home with nothing over it when the cart is '
          'empty', (tester) async {
        // Arrange
        final router = await pumpCart(tester, cart: const CartState(uid: 'u1'));

        // Act
        unawaited(router.pushNamed(AppRoutes.checkoutName));
        await tester.pumpAndSettle();

        // Assert
        expect(router.state.uri.path, AppRoutes.home);
        expect(router.canPop(), isFalse);
        expect(find.byType(HomePage), findsOneWidget);
        expect(find.byType(CheckoutPage, skipOffstage: false), findsNothing);
        verifyNever(() => remote.options(any()));
      });

      testWidgets('should go home with nothing over it when the customer is '
          'a guest', (tester) async {
        // Arrange
        final router = await pumpCart(tester, auth: const AuthGuest());

        // Act
        unawaited(router.pushNamed(AppRoutes.checkoutName));
        await tester.pumpAndSettle();

        // Assert
        expect(router.state.uri.path, AppRoutes.home);
        expect(router.canPop(), isFalse);
        expect(find.byType(HomePage), findsOneWidget);
        expect(find.byType(CheckoutPage, skipOffstage: false), findsNothing);
        verifyNever(() => remote.options(any()));
      });

      testWidgets('should send the transfer order, with no other page, when '
          'the button is tapped with nothing missing for a transfer', (
        tester,
      ) async {
        // Arrange
        final sendBloc = _orderSendBloc();
        final router = await pumpCart(tester, sendBloc: sendBloc);
        await tester.tap(find.text(l10n.cartCheckout));
        await tester.pumpAndSettle();
        await tapText(tester, l10n.areaPickup);
        await tapText(tester, l10n.payVodafone);

        // Act
        await tapButton(tester);

        // Assert
        verify(
          () => sendBloc.add(
            any(
              that: isA<OrderSendRequested>().having(
                (request) => request.draft.payment,
                'payment',
                PaymentMethod.vodafoneCash,
              ),
            ),
          ),
        ).called(1);
        expect(router.state.uri.path, AppRoutes.checkout);
      });
    });

    group('order', () {
      late _FakeSentOrderRepository sentOrders;
      late _FakePlaceRepository server;
      late _FakeOrdersRepository orders;
      late _MockCartRepository cartRepository;
      late _FakeKeptTransferRepository keptTransfers;
      late _FakeReceiptRepository receipts;
      late _FakeTransferRepository transferCalls;
      late CartBloc cartBloc;
      late OrderSendBloc sendBloc;
      late WaitingTransferBloc transferBloc;

      setUp(() {
        sentOrders = _FakeSentOrderRepository();
        server = _FakePlaceRepository();
        orders = _FakeOrdersRepository();
        keptTransfers = _FakeKeptTransferRepository();
        receipts = _FakeReceiptRepository();
        transferCalls = _FakeTransferRepository();
        cartRepository = _MockCartRepository();
        when(() => cartRepository.load('u1'))
            .thenAnswer((_) async => ApiSuccess(cart.cart));
        when(() => cartRepository.save('u1', any()))
            .thenAnswer((_) async => const ApiSuccess(null));
        sl
          ..registerFactory<OrderPlacedBloc>(
            () => OrderPlacedBloc(WatchOrder(orders)),
          )
          ..registerFactory<PushPromptBloc>(_idlePushPromptBloc)
          // The transfer page: its calls and the account phone.
          ..registerFactory<TransferActionBloc>(
            () => TransferActionBloc(
              SubmitReceipt(transferCalls),
              ChangePayment(transferCalls),
              CancelWaitingOrder(transferCalls),
            ),
          )
          ..registerLazySingleton<GetAccountPhone>(() => getAccountPhone);
      });

      /// The cart tab, then the cart of the account loads as at app start.
      /// The app's waiting transfer is followed on [keptTransfers], [orders],
      /// [receipts] and [transferCalls].
      /// The blocs are made here and not in `setUp`, so their events run on
      /// the test clock. With [startAt] the cart loads on that page, before
      /// the shell is built.
      Future<GoRouter> pumpApp(WidgetTester tester, {String? startAt}) async {
        cartBloc = CartBloc(
          LoadCart(cartRepository),
          AddToCart(cartRepository),
          ChangeLineQty(cartRepository),
          SetPromoCode(cartRepository),
          ReplaceLine(cartRepository),
          AcceptLinePrices(cartRepository),
          ClearCart(cartRepository),
          RestoreCart(cartRepository),
          EmptyCart(cartRepository),
          ReturnLines(cartRepository),
        );
        sendBloc = OrderSendBloc(
          OrderIdFor(server, sentOrders),
          PlaceOrder(server, sentOrders),
          ForgetSentOrder(sentOrders),
          CheckSentOrder(sentOrders, orders),
        );
        transferBloc = WaitingTransferBloc(
          LoadKeptTransfer(keptTransfers, receipts),
          SaveKeptTransfer(keptTransfers),
          ForgetKeptTransfer(keptTransfers),
          WatchOrder(orders),
          PickReceipt(receipts),
          RecoverReceipt(receipts),
          UploadReceipt(transferCalls, receipts),
        );
        // The bloc of the orders is not closed: it lives as long as the app,
        // and an open checkout tells it it was left as the tree goes. The one
        // of the transfer too: an open transfer page tells it as the tree
        // goes.
        addTearDown(() => unawaited(cartBloc.close()));
        final router = await pumpCart(
          tester,
          realCart: cartBloc,
          sendBloc: sendBloc,
          transferBloc: transferBloc,
          startAt: startAt,
        );
        cartBloc.add(const CartUserChanged('u1'));
        await tester.pumpAndSettle();
        return router;
      }

      /// A cash pickup confirmed on the checkout. While the order is on its
      /// way or checked its spinner never settles: only frames are pumped
      /// then, unless [settles].
      Future<GoRouter> confirmOrder(
        WidgetTester tester, {
        bool settles = true,
      }) async {
        final router = await pumpApp(tester);
        await tester.tap(find.text(l10n.cartCheckout));
        await tester.pumpAndSettle();
        await tapText(tester, l10n.areaPickup);
        clearInteractions(previewCart);
        if (settles) {
          await tapButton(tester);
          return router;
        }
        await tester.tap(
          find.descendant(
            of: find.byType(CheckoutFooter),
            matching: find.byType(HikaButton),
          ),
        );
        await tester.pump();
        await tester.pump();
        return router;
      }

      Finder inSnackbar(String text) =>
          find.descendant(of: find.byType(SnackBar), matching: find.text(text));

      /// The order kept on the phone from an earlier run, sent with [sent].
      void keep(Cart sent) =>
          sentOrders.kept['u1'] = SentOrder(id: 'o1', cart: sent);

      group('sent from the checkout', () {
        testWidgets('should open the stamp with the number in place of the '
            'checkout when the order is placed', (tester) async {
          // Act
          final router = await confirmOrder(tester);

          // Assert
          expect(router.state.uri.path, '/order-placed/o1');
          final page = tester.widget<OrderPlacedPage>(
            find.byType(OrderPlacedPage),
          );
          expect(page.number, 1024);
          expect(find.byType(CheckoutPage, skipOffstage: false), findsNothing);
        });

        testWidgets('should empty the cart and forget the id when the order '
            'is placed', (tester) async {
          // Act
          await confirmOrder(tester);

          // Assert
          expect(cartBloc.state.cart.isEmpty, isTrue);
          expect(sentOrders.kept, isEmpty);
          expect(find.byType(SnackBar), findsNothing);
        });

        testWidgets('should send once, read the order once and price nothing '
            'when the order is placed', (tester) async {
          // Act
          await confirmOrder(tester);

          // Assert
          expect(server.places, 1);
          expect(orders.reads, 1);
          verifyNever(() => previewCart(any()));
        });

        testWidgets('should go home with no way back to the checkout when '
            '«العودة إلى الرئيسية» is tapped', (tester) async {
          // Arrange
          final router = await confirmOrder(tester);

          // Act
          await tapText(tester, l10n.placedHome);

          // Assert
          expect(router.state.uri.path, AppRoutes.home);
          expect(router.canPop(), isFalse);
          expect(find.byType(HomePage), findsOneWidget);
          expect(find.byType(CheckoutPage, skipOffstage: false), findsNothing);
        });

        testWidgets('should go home with no way back to the checkout when '
            'system back is pressed', (tester) async {
          // Arrange
          final router = await confirmOrder(tester);

          // Act
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();

          // Assert
          expect(router.state.uri.path, AppRoutes.home);
          expect(find.byType(HomePage), findsOneWidget);
          expect(find.byType(CheckoutPage, skipOffstage: false), findsNothing);
        });

        testWidgets('should open the temporary tracking page over the stamp '
            'when «تتبع الطلب» is tapped', (tester) async {
          // Arrange
          final router = await confirmOrder(tester);

          // Act
          await tapText(tester, l10n.placedTrack);

          // Assert
          expect(router.state.uri.path, '/track/o1');
          expect(find.byType(PlaceholderTabPage), findsOneWidget);
          router.pop();
          await tester.pumpAndSettle();
          expect(find.byType(OrderPlacedPage), findsOneWidget);
        });
      });

      group('notifications sheet', () {
        late FakePushPhone phone;

        setUp(() {
          phone = FakePushPhone();
          sl
            ..unregister<PushPromptBloc>()
            ..registerFactory<PushPromptBloc>(phone.bloc);
        });

        final sheet = find.byType(BottomSheet);

        /// More than the stamp and its second.
        Future<void> waitForSheet(WidgetTester tester) async {
          await tester.pump(const Duration(seconds: 2));
          await tester.pumpAndSettle();
        }

        /// Home, then the page of the placed order [id].
        Future<void> openNextOrder(
          WidgetTester tester,
          GoRouter router,
          String id,
        ) async {
          router.goNamed(AppRoutes.homeName);
          await tester.pumpAndSettle();
          orders.change(_placedOrderOf(id));
          unawaited(
            router.pushNamed(
              AppRoutes.orderPlacedName,
              pathParameters: {'id': id},
              extra: 1024,
            ),
          );
          await tester.pumpAndSettle();
          expect(find.byType(OrderPlacedPage), findsOneWidget);
          await waitForSheet(tester);
        }

        /// «ليس الآن» on the open sheet.
        Future<void> refuse(WidgetTester tester) async {
          await tester.tap(find.text(l10n.pushLater));
          await tester.pumpAndSettle();
          expect(sheet, findsNothing);
        }

        testWidgets('should open with the pickup words when the first order '
            'is placed', (tester) async {
          // Arrange
          await confirmOrder(tester);

          // Act
          await waitForSheet(tester);

          // Assert
          expect(sheet, findsOneWidget);
          expect(find.text(l10n.pushLinePickup), findsOneWidget);
          expect(phone.kept, const PushPrompt(times: 1, lastOrderId: 'o1'));
        });

        testWidgets('should open again when the second order is placed', (
          tester,
        ) async {
          // Arrange
          final router = await confirmOrder(tester);
          await waitForSheet(tester);
          await refuse(tester);

          // Act
          await openNextOrder(tester, router, 'o2');

          // Assert
          expect(sheet, findsOneWidget);
          expect(phone.kept, const PushPrompt(times: 2, lastOrderId: 'o2'));
        });

        testWidgets('should not open when the third order is placed', (
          tester,
        ) async {
          // Arrange
          final router = await confirmOrder(tester);
          await waitForSheet(tester);
          await refuse(tester);
          await openNextOrder(tester, router, 'o2');
          await refuse(tester);

          // Act
          await openNextOrder(tester, router, 'o3');

          // Assert
          expect(sheet, findsNothing);
          expect(phone.kept, const PushPrompt(times: 2, lastOrderId: 'o2'));
        });

        testWidgets('should not open when the page of the same order is '
            'opened again', (tester) async {
          // Arrange
          final router = await confirmOrder(tester);
          await waitForSheet(tester);
          await refuse(tester);

          // Act
          await openNextOrder(tester, router, 'o1');

          // Assert
          expect(sheet, findsNothing);
          expect(phone.kept, const PushPrompt(times: 1, lastOrderId: 'o1'));
        });

        for (final (button, path) in [
          (l10n.placedTrack, '/track/o1'),
          (l10n.placedHome, AppRoutes.home),
        ]) {
          testWidgets('should open and count nothing on the other page when '
              '«$button» is tapped inside the second', (tester) async {
            // Arrange
            final router = await confirmOrder(tester);
            await tester.tap(find.text(button));
            await tester.pumpAndSettle();
            expect(router.state.uri.path, path);

            // Act
            await waitForSheet(tester);

            // Assert
            expect(sheet, findsNothing);
            expect(phone.loads, 0);
          });
        }

        testWidgets('should go home when the button is tapped after the sheet '
            'was closed', (tester) async {
          // Arrange
          final router = await confirmOrder(tester);
          await waitForSheet(tester);
          await refuse(tester);

          // Act
          await tapText(tester, l10n.placedHome);

          // Assert
          expect(router.state.uri.path, AppRoutes.home);
        });
      });

      group('left while checking', () {
        late Completer<ApiResult<bool>> check;

        /// The answer is lost, the app checks, and the page is left.
        Future<GoRouter> leaveWhileChecking(WidgetTester tester) async {
          server.answer = () async => const ApiSuccess(OrderUnsure());
          check = Completer();
          orders.isThere = () => check.future;
          final router = await confirmOrder(tester, settles: false);
          expect(sendBloc.state, isA<OrderSendChecking>());
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          expect(find.byType(CheckoutPage, skipOffstage: false), findsNothing);
          return router;
        }

        testWidgets('should say it arrived and empty the cart when the check '
            'finds it', (tester) async {
          // Arrange
          await leaveWhileChecking(tester);

          // Act
          check.complete(const ApiSuccess(true));
          await tester.pumpAndSettle();

          // Assert
          expect(inSnackbar(l10n.orderArrived), findsOneWidget);
          expect(cartBloc.state.cart.isEmpty, isTrue);
          expect(sentOrders.kept, isEmpty);
        });

        testWidgets('should open the order with no number when «عرض الطلب» '
            'is tapped', (tester) async {
          // Arrange
          final router = await leaveWhileChecking(tester);
          check.complete(const ApiSuccess(true));
          await tester.pumpAndSettle();

          // Act
          await tester.tap(inSnackbar(l10n.orderArrivedShow));
          await tester.pumpAndSettle();

          // Assert
          expect(router.state.uri.path, '/order-placed/o1');
          final page = tester.widget<OrderPlacedPage>(
            find.byType(OrderPlacedPage),
          );
          expect(page.number, isNull);
          expect(orders.reads, 1);
        });

        testWidgets('should say it is missing and keep the cart when the '
            'check does not find it', (tester) async {
          // Arrange
          await leaveWhileChecking(tester);

          // Act
          check.complete(const ApiSuccess(false));
          await tester.pumpAndSettle();

          // Assert
          expect(inSnackbar(l10n.orderLeftMissing), findsOneWidget);
          expect(cartBloc.state.cart, cart.cart);
        });
      });

      group('app start with a kept id', () {
        testWidgets('should empty the cart, forget the id and say it arrived '
            'when the order is there with the same cart', (tester) async {
          // Arrange
          keep(cart.cart);

          // Act
          await pumpApp(tester);

          // Assert
          expect(cartBloc.state.cart.isEmpty, isTrue);
          expect(sentOrders.kept, isEmpty);
          expect(inSnackbar(l10n.orderArrived), findsOneWidget);
        });

        testWidgets('should keep the cart, forget the id and say it arrived '
            'when the order is there with another cart', (tester) async {
          // Arrange
          keep(Cart(lines: [cart.cart.lines.single.withQty(5)]));

          // Act
          await pumpApp(tester);

          // Assert
          expect(cartBloc.state.cart, cart.cart);
          expect(sentOrders.kept, isEmpty);
          expect(inSnackbar(l10n.orderArrived), findsOneWidget);
        });

        testWidgets('should say it arrived once when the order is found and '
            'the cart emptied before the shell is built', (tester) async {
          // Arrange
          keep(cart.cart);
          final router = await pumpApp(tester, startAt: AppRoutes.maintenance);
          expect(cartBloc.state.cart.isEmpty, isTrue);
          expect(sentOrders.kept, isEmpty);
          expect(find.byType(SnackBar), findsNothing);

          // Act
          router.go(AppRoutes.home);
          await tester.pumpAndSettle();

          // Assert
          expect(inSnackbar(l10n.orderArrived), findsOneWidget);
          expect(sendBloc.state, const OrderSendIdle());
          await tester.pump(const Duration(seconds: 10));
          await tester.pumpAndSettle();
          router.go(AppRoutes.menu);
          await tester.pumpAndSettle();
          expect(find.byType(SnackBar), findsNothing);
        });

        testWidgets('should keep the cart and the id and say nothing when the '
            'order is not there', (tester) async {
          // Arrange
          keep(cart.cart);
          orders.isThere = () async => const ApiSuccess(false);

          // Act
          await pumpApp(tester);

          // Assert
          expect(cartBloc.state.cart, cart.cart);
          expect(sentOrders.kept, isNotEmpty);
          expect(find.byType(SnackBar), findsNothing);
        });

        testWidgets('should read no order when no id is kept', (tester) async {
          // Act
          await pumpApp(tester);

          // Assert
          expect(orders.checks, 0);
          expect(find.byType(SnackBar), findsNothing);
        });

        testWidgets('should empty nothing and forget nothing when the cart '
            'could not be read', (tester) async {
          // Arrange
          keep(cart.cart);
          when(() => cartRepository.load('u1'))
              .thenAnswer((_) async => const ApiFailure(CacheFailure()));

          // Act
          await pumpApp(tester);

          // Assert
          expect(cartBloc.state.loadFailed, isTrue);
          expect(sentOrders.kept, isNotEmpty);
          expect(orders.checks, 0);
          verifyNever(() => cartRepository.save('u1', any()));
        });
      });

      testWidgets('should find the order when the session is lost while it is '
          'sent and the same account comes back', (tester) async {
        // Arrange
        final answer = Completer<ApiResult<PlaceOrderResult>>();
        server.answer = () => answer.future;
        await confirmOrder(tester, settles: false);
        expect(sendBloc.state, isA<OrderSending>());
        authChanges
          ..add(const AuthGuest(sessionLost: true))
          ..add(const AuthGuest());
        cartBloc.add(const CartUserChanged(null));
        placeChanges.add(const DeliveryPlaceState());
        await tester.pumpAndSettle();
        expect(sendBloc.state, isA<OrderSendIdle>());
        answer.complete(
          const ApiSuccess(
            OrderPlaced(number: 1024, status: OrderStatus.received),
          ),
        );
        await tester.pumpAndSettle();

        // Act
        authChanges.add(_signedIn);
        cartBloc.add(const CartUserChanged('u1'));
        placeChanges.add(const DeliveryPlaceState(uid: 'u1', isReady: true));
        await tester.pumpAndSettle();

        // Assert
        expect(server.places, 1);
        expect(cartBloc.state.cart.isEmpty, isTrue);
        expect(sentOrders.kept, isEmpty);
        expect(inSnackbar(l10n.orderArrived), findsOneWidget);
      });
      group('transfer', () {
        setUp(() {
          // Home with its blocks, so the card of the waiting order shows.
          sl
            ..unregister<HomeBloc>()
            ..registerFactory<HomeBloc>(
              () => mockHomeBloc(initial: _homeWithContent),
            );
        });

        /// `o1` of `u1` is kept on the phone from an earlier run, with
        /// [picture] when one was chosen.
        void keepTransfer({ReceiptPicture? picture}) =>
            keptTransfers.kept['u1'] = KeptTransfer(
              orderId: 'o1',
              picture: picture,
              file: null,
              sender: '',
            );

        /// `o1` as the server has it now, cancelled by its hold.
        Order holdOver() => _transferOrder(
          status: OrderStatus.cancelled,
          cancelledBy: CancelledBy.hold,
        );

        /// A Vodafone Cash pickup sent from the checkout, which the server
        /// takes to wait for its receipt: the transfer page in its place.
        Future<GoRouter> placeTransfer(WidgetTester tester) async {
          server.answer = () async => const ApiSuccess(
            OrderPlaced(number: 1024, status: OrderStatus.awaitingReceipt),
          );
          orders.change(_transferOrder());
          final router = await pumpApp(tester);
          await tester.tap(find.text(l10n.cartCheckout));
          await tester.pumpAndSettle();
          await tapText(tester, l10n.areaPickup);
          await tapText(tester, l10n.payVodafone);
          await tapButton(tester);
          return router;
        }

        /// Taps [text] and builds a few frames: a spinner that never settles
        /// shows until the order changes.
        Future<void> tapUnsettled(WidgetTester tester, String text) async {
          await tester.ensureVisible(find.text(text));
          await tester.pumpAndSettle();
          await tester.tap(find.text(text));
          await tester.pump();
          await tester.pump();
        }

        /// The server changes `o1` to [order].
        Future<void> serverChanges(WidgetTester tester, Order order) async {
          orders.change(order);
          await tester.pumpAndSettle();
        }

        Finder inSnackbar(String text) => find.descendant(
          of: find.byType(SnackBar),
          matching: find.text(text),
        );

        group('from the checkout', () {
          testWidgets('should open the transfer page in place of the '
              'checkout when a transfer order is placed', (tester) async {
            // Act
            final router = await placeTransfer(tester);

            // Assert
            expect(router.state.uri.path, '/transfer/o1');
            expect(find.byType(TransferPage), findsOneWidget);
            expect(
              find.byType(CheckoutPage, skipOffstage: false),
              findsNothing,
            );
            expect(cartBloc.state.cart.isEmpty, isTrue);
            expect(keptTransfers.kept['u1']?.orderId, 'o1');
          });

          testWidgets('should open the confirmation of the receipt in place '
              'of the transfer page when the receipt is sent', (tester) async {
            // Arrange
            final router = await placeTransfer(tester);
            await tapText(tester, l10n.receiptGallery);
            await tapText(tester, l10n.senderUseMine);
            // The sender is kept on the phone half a second later.
            await tester.pump(const Duration(seconds: 1));
            await tapUnsettled(tester, l10n.receiptSend);

            // Act
            await serverChanges(
              tester,
              _transferOrder(status: OrderStatus.received),
            );

            // Assert
            expect(transferCalls.submitted, ['o1']);
            expect(router.state.uri.path, '/order-placed/o1');
            expect(find.text(l10n.placedReceipt), findsOneWidget);
            expect(
              find.byType(TransferPage, skipOffstage: false),
              findsNothing,
            );
            expect(keptTransfers.kept, isEmpty);
          });

          testWidgets('should go home with no way back to the transfer page '
              'or the checkout when «العودة إلى الرئيسية» is tapped after '
              'the receipt was sent', (tester) async {
            // Arrange
            final router = await placeTransfer(tester);
            await tapText(tester, l10n.receiptGallery);
            await tapText(tester, l10n.senderUseMine);
            await tester.pump(const Duration(seconds: 1));
            await tapUnsettled(tester, l10n.receiptSend);
            await serverChanges(
              tester,
              _transferOrder(status: OrderStatus.received),
            );

            // Act
            await tapText(tester, l10n.placedHome);

            // Assert
            expect(router.state.uri.path, AppRoutes.home);
            expect(router.canPop(), isFalse);
            expect(
              find.byType(TransferPage, skipOffstage: false),
              findsNothing,
            );
            expect(
              find.byType(CheckoutPage, skipOffstage: false),
              findsNothing,
            );
            expect(find.byType(HomePage), findsOneWidget);
            expect(find.text(l10n.homeHoldTitle), findsNothing);
          });

          testWidgets('should open the confirmation for cash in place of the '
              'transfer page when the payment is changed to cash', (
            tester,
          ) async {
            // Arrange
            final router = await placeTransfer(tester);
            await tapText(tester, l10n.transferChangeMethod);
            await tapText(tester, l10n.payCash);
            await tapUnsettled(tester, l10n.transferChangeConfirm);

            // Act
            await serverChanges(
              tester,
              _transferOrder(
                status: OrderStatus.received,
                payment: const CashPayment(),
              ),
            );

            // Assert
            expect(transferCalls.changes, [PaymentMethod.cash]);
            expect(router.state.uri.path, '/order-placed/o1');
            expect(find.byType(OrderPlacedPage), findsOneWidget);
            expect(find.text(l10n.placedReceipt), findsNothing);
            expect(
              find.byType(TransferPage, skipOffstage: false),
              findsNothing,
            );
          });

          testWidgets('should go home from the back sheet, then open the '
              'transfer page from the card with one order listener in all', (
            tester,
          ) async {
            // Arrange
            final router = await placeTransfer(tester);
            await tester.binding.handlePopRoute();
            await tester.pumpAndSettle();
            expect(find.text(l10n.transferContinue), findsOneWidget);
            await tapText(tester, l10n.placedHome);
            expect(router.state.uri.path, AppRoutes.home);
            expect(router.canPop(), isFalse);
            expect(find.text(l10n.homeHoldTitle), findsOneWidget);

            // Act
            await tapText(tester, l10n.homeHoldUpload);

            // Assert
            expect(router.state.uri.path, '/transfer/o1');
            expect(find.byType(TransferPage), findsOneWidget);
            expect(find.text(l10n.receiptGallery), findsOneWidget);
            expect(orders.reads, 1);
          });
        });

        group('app start', () {
          testWidgets('should read no order and show no card when nothing '
              'is kept', (tester) async {
            // Arrange
            final router = await pumpApp(tester);

            // Act
            router.go(AppRoutes.home);
            await tester.pumpAndSettle();

            // Assert
            expect(keptTransfers.loads, 1);
            expect(orders.reads, 0);
            expect(find.text(l10n.homeHoldTitle), findsNothing);
          });

          testWidgets('should show the card when the kept order still '
              'waits', (tester) async {
            // Arrange
            keepTransfer();
            orders.change(_transferOrder());
            final router = await pumpApp(tester);

            // Act
            router.go(AppRoutes.home);
            await tester.pumpAndSettle();

            // Assert
            expect(find.text(l10n.homeHoldTitle), findsOneWidget);
            expect(orders.reads, 1);
          });

          testWidgets('should upload again by itself the kept picture that '
              'was not uploaded', (tester) async {
            // Arrange
            keepTransfer(picture: _receipt);
            orders.change(_transferOrder());
            final router = await pumpApp(tester);

            // Act
            router.go(AppRoutes.home);
            await tester.pumpAndSettle();

            // Assert
            expect(receipts.uploads, 1);
            expect(keptTransfers.kept['u1']?.file, 'receipt-1.png');
            expect(find.text(l10n.homeHoldReady), findsOneWidget);
          });

          testWidgets('should put the items back into the empty cart and say '
              'it when the hold of the kept order ended', (tester) async {
            // Arrange
            keepTransfer();
            orders.change(holdOver());
            when(() => cartRepository.load('u1'))
                .thenAnswer((_) async => const ApiSuccess(Cart.empty));

            // Act
            await pumpApp(tester);
            // The cart prices its new lines after its pause.
            await tester.pump(const Duration(seconds: 1));

            // Assert
            expect(cartBloc.state.cart.lines, holdOver().lines);
            expect(keptTransfers.kept, isEmpty);
            expect(inSnackbar(l10n.holdOverEndedReturned), findsOneWidget);
            expect(inSnackbar(l10n.holdOverDetails), findsOneWidget);
          });

          testWidgets('should open the ended order on its transfer page when '
              '«عرض التفاصيل» is tapped', (tester) async {
            // Arrange
            keepTransfer();
            orders.change(holdOver());
            when(() => cartRepository.load('u1'))
                .thenAnswer((_) async => const ApiSuccess(Cart.empty));
            final router = await pumpApp(tester);

            // Act
            await tester.tap(inSnackbar(l10n.holdOverDetails));
            await tester.pumpAndSettle();

            // Assert
            expect(router.state.uri.path, '/transfer/o1');
            expect(find.text(l10n.holdOverReturned), findsOneWidget);
          });

          testWidgets('should not touch a cart with items and say the order '
              'was cancelled when the hold of the kept order ended', (
            tester,
          ) async {
            // Arrange
            keepTransfer();
            orders.change(holdOver());

            // Act
            await pumpApp(tester);

            // Assert
            expect(cartBloc.state.cart, cart.cart);
            verifyNever(() => cartRepository.save('u1', any()));
            expect(keptTransfers.kept, isEmpty);
            expect(inSnackbar(l10n.holdOverEndedCancelled), findsOneWidget);
          });

          testWidgets('should return nothing, forget nothing and say the '
              'order was cancelled when the cart could not be read', (
            tester,
          ) async {
            // Arrange
            keepTransfer();
            orders.change(holdOver());
            when(() => cartRepository.load('u1'))
                .thenAnswer((_) async => const ApiFailure(CacheFailure()));

            // Act
            await pumpApp(tester);

            // Assert
            verifyNever(() => cartRepository.save('u1', any()));
            expect(keptTransfers.kept['u1']?.orderId, 'o1');
            expect(inSnackbar(l10n.holdOverEndedReturned), findsNothing);
            expect(inSnackbar(l10n.holdOverEndedCancelled), findsOneWidget);
            expect(inSnackbar(l10n.holdOverDetails), findsOneWidget);
          });

          testWidgets('should show the card of an order found by the check '
              'that is a transfer', (tester) async {
            // Arrange
            sentOrders.kept['u1'] = SentOrder(id: 'o1', cart: cart.cart);
            orders.change(_transferOrder());
            final router = await pumpApp(tester);

            // Act
            router.go(AppRoutes.home);
            await tester.pumpAndSettle();

            // Assert
            expect(find.text(l10n.homeHoldTitle), findsOneWidget);
            expect(keptTransfers.kept['u1']?.orderId, 'o1');
          });

          testWidgets('should open the transfer page when «عرض الطلب» of an '
              'order found by the check that waits is tapped', (tester) async {
            // Arrange
            sentOrders.kept['u1'] = SentOrder(id: 'o1', cart: cart.cart);
            orders.change(_transferOrder());
            final router = await pumpApp(tester);

            // Act
            await tester.tap(inSnackbar(l10n.orderArrivedShow));
            await tester.pumpAndSettle();

            // Assert
            expect(router.state.uri.path, '/transfer/o1');
            expect(find.text(l10n.receiptGallery), findsOneWidget);
            expect(orders.reads, 1);
          });
        });

        group('account', () {
          testWidgets('should show the card again when the same account '
              'comes back after a sign out', (tester) async {
            // Arrange
            keepTransfer();
            orders.change(_transferOrder());
            final router = await pumpApp(tester);
            router.go(AppRoutes.home);
            await tester.pumpAndSettle();
            cartBloc.add(const CartUserChanged(null));
            await tester.pumpAndSettle();
            expect(find.text(l10n.homeHoldTitle), findsNothing);

            // Act
            cartBloc.add(const CartUserChanged('u1'));
            await tester.pumpAndSettle();

            // Assert
            expect(find.text(l10n.homeHoldTitle), findsOneWidget);
          });

          testWidgets('should show no card for another account', (
            tester,
          ) async {
            // Arrange
            keepTransfer();
            orders.change(_transferOrder());
            when(() => cartRepository.load('u2'))
                .thenAnswer((_) async => const ApiSuccess(Cart.empty));
            final router = await pumpApp(tester);
            router.go(AppRoutes.home);
            await tester.pumpAndSettle();
            expect(find.text(l10n.homeHoldTitle), findsOneWidget);

            // Act
            cartBloc.add(const CartUserChanged('u2'));
            await tester.pumpAndSettle();

            // Assert
            expect(find.text(l10n.homeHoldTitle), findsNothing);
            expect(keptTransfers.kept['u1']?.orderId, 'o1');
          });
        });
      });
    });

    group('account', () {
      testWidgets('should keep the page and its choices under the sheet, with '
          'nothing reaching the bloc, when the session is lost', (
        tester,
      ) async {
        // Arrange
        final router = await pumpCheckout(tester);
        await tapText(tester, l10n.areaPickup);
        clearInteractions(remote);
        clearInteractions(previewCart);

        // Act
        await loseSession(tester);

        // Assert
        expect(find.text(l10n.sessionLostTitle), findsOneWidget);
        expect(router.state.uri.path, AppRoutes.checkout);
        final state = _checkoutBlocOf(tester).state;
        expect(state.draft.method, CheckoutMethod.pickup);
        expect(state.cart, cart.cart);
        expect(state.pricing, CheckoutLoad.ready);
        verifyNever(() => remote.options(any()));
        verifyNever(() => previewCart(any()));
      });

      testWidgets('should go on with the bill of the cart when the same '
          'account signs in again', (tester) async {
        // Arrange
        final router = await pumpCheckout(tester);
        await loseSession(tester);
        await openAuthFromSheet(tester);
        clearInteractions(remote);
        clearInteractions(previewCart);

        // Act
        await signInOnAuth(tester, router, _signedIn, cart);

        // Assert
        expect(router.state.uri.path, AppRoutes.checkout);
        expect(find.byType(CheckoutPage), findsOneWidget);
        final state = _checkoutBlocOf(tester).state;
        expect(state.pricing, CheckoutLoad.ready);
        expect(state.bill, isA<FullBill>());
        expect(state.times, CheckoutLoad.ready);
        verify(() => previewCart(request)).called(1);
        verifyNever(() => remote.options(any()));
      });

      testWidgets('should go home after Auth closes when another account '
          'signs in', (tester) async {
        // Arrange
        final router = await pumpCheckout(tester);
        await loseSession(tester);
        await openAuthFromSheet(tester);

        // Act
        authChanges.add(otherSignedIn);
        cartChanges.add(_cartOf('u2'));
        placeChanges.add(const DeliveryPlaceState(uid: 'u2', isReady: true));
        await tester.pumpAndSettle();
        expect(find.byType(AuthPage), findsOneWidget);
        expect(router.state.uri.path, AppRoutes.auth);
        router.pop(true);
        await tester.pumpAndSettle();

        // Assert
        expect(router.state.uri.path, AppRoutes.home);
        expect(router.canPop(), isFalse);
        expect(find.byType(HomePage), findsOneWidget);
        expect(find.byType(CheckoutPage, skipOffstage: false), findsNothing);
      });

      testWidgets('should ask for the account when the sheet is dismissed and '
          'the button is tapped', (tester) async {
        // Arrange
        final router = await pumpCheckout(tester);
        await loseSession(tester);
        await tester.tap(find.text(l10n.sessionLostLater));
        await tester.pumpAndSettle();
        expect(find.text(l10n.sessionLostTitle), findsNothing);

        // Act
        await tapButton(tester);

        // Assert
        expect(find.byType(AuthPage), findsOneWidget);
        expect(router.state.uri.path, AppRoutes.auth);
      });

      testWidgets('should open the phone step when the account has no '
          'profile, and show the number saved there', (tester) async {
        // Arrange
        when(() => getAccountPhone('u1'))
            .thenAnswer((_) async => const ApiFailure(NotFoundFailure()));
        await pumpCheckout(tester);
        expect(find.text(l10n.checkoutPhoneAdd), findsOneWidget);

        // Act
        await tapText(tester, l10n.checkoutPhoneAddAction);
        expect(find.byType(PhonePage), findsOneWidget);
        when(() => getAccountPhone('u1'))
            .thenAnswer((_) async => const ApiSuccess(_accountPhone));
        phoneChanges.add(const PhoneSaved());
        await tester.pumpAndSettle();

        // Assert
        expect(find.byType(PhonePage), findsNothing);
        expect(find.byType(CheckoutPage), findsOneWidget);
        expect(find.text(phoneGroups(_accountPhone)), findsOneWidget);
      });

      testWidgets('should go home when the phone step signs out', (
        tester,
      ) async {
        // Arrange
        when(() => getAccountPhone('u1'))
            .thenAnswer((_) async => const ApiFailure(NotFoundFailure()));
        final router = await pumpCheckout(tester);
        await tapText(tester, l10n.checkoutPhoneAddAction);
        expect(find.byType(PhonePage), findsOneWidget);

        // Act
        phoneChanges.add(const PhoneSignedOut());
        authChanges.add(const AuthGuest());
        cartChanges.add(const CartState());
        await tester.pumpAndSettle();

        // Assert
        expect(router.state.uri.path, AppRoutes.home);
        expect(router.canPop(), isFalse);
        expect(find.byType(HomePage), findsOneWidget);
        expect(find.byType(CheckoutPage, skipOffstage: false), findsNothing);
      });
    });
  });

  group('createRouter address', () {
    final l10n = lookupAppLocalizations(const Locale('ar'));
    const signedIn = AuthSignedIn(AppUser(uid: 'u1', hasProfile: true));
    const description = 'خلف مدرسة الشهيد بيت من دورين لونه أصفر';
    const market = DeliveryArea(
      id: 'market',
      name: 'السوق',
      group: AreaGroup.city,
      fee: FixedFee(amount: 25, minutes: 45),
      isOpen: true,
      center: GeoLocation(lat: 30, lng: 31),
      limitKm: 1,
    );
    final saved = Address(
      id: 'a1',
      label: const WorkLabel(),
      areaId: market.id,
      description: description,
      location: null,
      createdAt: DateTime.utc(2026, 12),
    );

    late _MockSaveAddress saveAddress;
    late DeliveryPlaceBloc placeBloc;

    /// The live areas, read when a bloc starts to follow them.
    late List<DeliveryArea> areas;

    /// The account of each form bloc that started a new address, in order.
    late List<String> startedUids;

    setUpAll(() {
      registerFallbackValue((uid: '', place: const NoPlace()));
      registerFallbackValue((
        draft: const AddressDraft(
          id: '',
          label: HomeLabel(),
          areaId: '',
          description: '',
          location: null,
        ),
        restoreCreatedAt: null,
      ));
    });

    setUp(() {
      areas = [market];
      startedUids = [];
      final newAddressId = _MockNewAddressId();
      when(() => newAddressId(any())).thenAnswer((invocation) {
        startedUids.add(invocation.positionalArguments.single as String);
        return 'new1';
      });
      saveAddress = _MockSaveAddress();
      when(() => saveAddress(any()))
          .thenAnswer((_) async => const ApiSuccess(null));
      final watchAreas = _watchAreas(() => areas, const Stream.empty());
      final watchAddresses = _MockWatchAddresses();
      when(() => watchAddresses(any())).thenAnswer(
        (_) => Stream.value(
          ApiSuccess(AddressList(addresses: const [], isFromServer: true)),
        ),
      );
      final loadPlace = _MockLoadDeliveryPlace();
      when(() => loadPlace(any()))
          .thenAnswer((_) async => const ApiSuccess(NoPlace()));
      final savePlace = _MockSaveDeliveryPlace();
      when(() => savePlace(any()))
          .thenAnswer((_) async => const ApiSuccess(null));
      sl
        ..registerFactory<AddressFormBloc>(
          () => AddressFormBloc(
            newAddressId,
            watchAreas,
            watchAddresses,
            _MockReadLocation(),
            _MockOpenLocationSettings(),
            saveAddress,
            _MockStartAreasSync(),
          ),
        )
        ..registerFactory<AreasBloc>(
          () => AreasBloc(watchAreas, _MockStartAreasSync()),
        )
        ..registerFactory<DeliveryPlaceBloc>(
          () =>
              DeliveryPlaceBloc(
                  loadPlace,
                  savePlace,
                  watchAreas,
                  watchAddresses,
                )
                // As `PlaceAccountListener` does.
                ..add(const DeliveryPlaceUserChanged('u1')),
        );
    });

    /// The menu tab, with [auth] as the session.
    Future<GoRouter> pumpMenu(
      WidgetTester tester, {
      AuthState auth = signedIn,
      Stream<AuthState> authChanges = const Stream.empty(),
    }) async {
      // Made in the test and not in `setUp`, so it runs on the test clock.
      placeBloc = sl<DeliveryPlaceBloc>();
      addTearDown(() => unawaited(placeBloc.close()));
      return pumpRouter(
        tester,
        Flavor.prod,
        initialLocation: AppRoutes.menu,
        realPlace: placeBloc,
        auth: auth,
        authChanges: authChanges,
      );
    }

    /// Opens the form over the menu, and collects what it closes with.
    Future<List<bool?>> push(
      WidgetTester tester,
      GoRouter router, {
      Object? extra,
    }) async {
      final results = <bool?>[];
      unawaited(
        router.push<bool>(AppRoutes.address, extra: extra).then(results.add),
      );
      await tester.pumpAndSettle();
      return results;
    }

    Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Finder descriptionField() => find.descendant(
      of: find.byType(HikaMultilineField),
      matching: find.byType(TextField),
    );

    testWidgets('should open a new address over the bottom nav when there is '
        'no extra', (tester) async {
      // Arrange
      final router = await pumpMenu(tester);

      // Act
      await push(tester, router);

      // Assert
      expect(router.state.uri.path, AppRoutes.address);
      expect(find.text(l10n.addressNew), findsOneWidget);
      expect(find.byType(HikaBottomNav), findsNothing);
      expect(startedUids, ['u1']);
    });

    testWidgets('should open the address over the bottom nav when it is the '
        'extra', (tester) async {
      // Arrange
      final router = await pumpMenu(tester);

      // Act
      await push(tester, router, extra: saved);

      // Assert
      expect(find.text(l10n.addressEdit), findsOneWidget);
      expect(find.text(description), findsOneWidget);
      expect(find.byType(HikaBottomNav), findsNothing);
    });

    testWidgets('should open a new address when the extra is not an address', (
      tester,
    ) async {
      // Arrange
      final router = await pumpMenu(tester);

      // Act
      await push(tester, router, extra: 'other');

      // Assert
      expect(tester.takeException(), isNull);
      expect(find.text(l10n.addressNew), findsOneWidget);
      expect(find.text(market.name), findsNothing);
    });

    testWidgets('should open a new address on the area, as chosen, when the '
        'extra is an area place', (tester) async {
      // Arrange
      final router = await pumpMenu(tester);

      // Act
      await push(tester, router, extra: AreaPlace(market.id));

      // Assert
      expect(find.text(l10n.addressNew), findsOneWidget);
      expect(find.text(market.name), findsOneWidget);
      expect(find.text(l10n.addressAreaFilled), findsNothing);
      expect(startedUids, ['u1']);
    });

    testWidgets('should say the area is closed when the extra is an area place '
        'that is closed', (tester) async {
      // Arrange
      areas = [
        DeliveryArea(
          id: market.id,
          name: market.name,
          group: market.group,
          fee: market.fee,
          isOpen: false,
          center: market.center,
          limitKm: market.limitKm,
        ),
      ];
      final router = await pumpMenu(tester);

      // Act
      await push(tester, router, extra: AreaPlace(market.id));

      // Assert
      expect(find.text(market.name), findsOneWidget);
      expect(find.text(l10n.addressAreaClosed), findsOneWidget);
    });

    testWidgets('should open a new address with no area when the extra is an '
        'area place that was removed', (tester) async {
      // Arrange
      final router = await pumpMenu(tester);

      // Act
      await push(tester, router, extra: const AreaPlace('gone'));

      // Assert
      expect(tester.takeException(), isNull);
      expect(find.text(l10n.addressNew), findsOneWidget);
      expect(
        tester.widget<HikaDropdownField>(find.byType(HikaDropdownField)).value,
        isNull,
      );
    });

    testWidgets('should offer the live areas when the area is tapped', (
      tester,
    ) async {
      // Arrange
      final router = await pumpMenu(tester);
      await push(tester, router);

      // Act
      await tapAndSettle(tester, find.byType(HikaDropdownField));

      // Assert
      expect(find.widgetWithText(AreaRow, market.name), findsOneWidget);
    });

    for (final (name, auth) in <(String, AuthState)>[
      ('a guest', const AuthGuest()),
      ('not known yet', const AuthUnknown()),
      (
        'without a phone',
        const AuthNeedsPhone(AppUser(uid: 'u1', hasProfile: false)),
      ),
    ]) {
      testWidgets('should go home with nothing over it when the customer is '
          '$name', (tester) async {
        // Arrange
        final router = await pumpMenu(tester, auth: auth);

        // Act
        await push(tester, router);

        // Assert
        expect(router.state.uri.path, AppRoutes.home);
        expect(router.canPop(), isFalse);
        expect(find.byType(HomePage), findsOneWidget);
        expect(find.byType(AddressFormPage), findsNothing);
        expect(startedUids, isEmpty);
      });
    }

    testWidgets('should keep the same form and its text when the account is '
        'lost and the route builds again', (tester) async {
      // Arrange
      final authChanges = StreamController<AuthState>();
      addTearDown(() => unawaited(authChanges.close()));
      final router = await pumpMenu(tester, authChanges: authChanges.stream);
      await push(tester, router);
      await tester.enterText(descriptionField(), description);

      // Act
      authChanges.add(const AuthGuest());
      await tester.pumpAndSettle();
      router.refresh();
      await tester.pumpAndSettle();

      // Assert
      expect(find.text(description), findsOneWidget);
      expect(
        tester.widget<AddressFormPage>(find.byType(AddressFormPage)).uid,
        'u1',
      );
      expect(startedUids, ['u1']);
    });

    testWidgets(
      'should go back to the page below with the new place when a new '
      'address is saved',
      (tester) async {
        // Arrange
        final router = await pumpMenu(tester);
        final results = await push(tester, router);
        await tapAndSettle(tester, find.byType(HikaDropdownField));
        await tapAndSettle(tester, find.widgetWithText(AreaRow, market.name));
        await tester.enterText(descriptionField(), description);
        await tapAndSettle(tester, find.text(l10n.addressHome));

        // Act
        await tapAndSettle(tester, find.text(l10n.addressSave));

        // Assert
        expect(router.state.uri.path, AppRoutes.menu);
        expect(find.byType(MenuPage), findsOneWidget);
        expect(results, [true]);
        expect(
          placeBloc.state.place,
          AddressPlace(addressId: 'new1', areaId: market.id),
        );
      },
    );
  });

  group('createRouter account', () {
    for (final flavor in Flavor.values) {
      testWidgets('should show the addresses row and no button when the flavor '
          'is ${flavor.name}', (tester) async {
        // Act
        final router = await pumpRouter(
          tester,
          flavor,
          initialLocation: AppRoutes.account,
        );

        // Assert
        expect(router.state.uri.path, AppRoutes.account);
        expect(find.widgetWithText(AccountTabPage, 'عناويني'), findsOneWidget);
        expect(find.byType(HikaButton), findsNothing);
      });
    }
  });

  group('createRouter addresses', () {
    final l10n = lookupAppLocalizations(const Locale('ar'));
    const signedIn = AuthSignedIn(AppUser(uid: 'u1', hasProfile: true));
    const market = DeliveryArea(
      id: 'market',
      name: 'السوق',
      group: AreaGroup.city,
      fee: FixedFee(amount: 25, minutes: 45),
      isOpen: true,
      center: GeoLocation(lat: 30, lng: 31),
      limitKm: 1,
    );
    const newText = 'خلف مدرسة الشهيد بيت من دورين لونه أصفر';

    Address address(String id, AddressLabel label, String text, int day) =>
        Address(
          id: id,
          label: label,
          areaId: market.id,
          description: text,
          location: null,
          createdAt: DateTime.utc(2026, 12, day),
        );
    final work = address('work', const WorkLabel(), 'بجوار البنك الزراعي', 1);
    final family = address(
      'family',
      const OtherLabel('بيت العائلة'),
      'أمام محطة القطار',
      2,
    );

    /// The account tab with [work], the current one, and [family]. The blocs
    /// and use cases are the real ones, over repositories in memory.
    Future<GoRouter> pumpAccount(
      WidgetTester tester, {
      AuthState auth = signedIn,
      Stream<AuthState> authChanges = const Stream.empty(),
    }) {
      final addresses = _FakeAddressesRepository([work, family]);
      final places = _FakeDeliveryPlaceRepository(
        AddressPlace(addressId: work.id, areaId: work.areaId),
      );
      final watchAddresses = WatchAddresses(addresses);
      final saveAddress = SaveAddress(addresses);
      final watchAreas = _watchAreas(() => [market], const Stream.empty());
      final startAreasSync = _MockStartAreasSync();
      sl
        ..registerFactory<AddressFormBloc>(
          () => AddressFormBloc(
            NewAddressId(addresses),
            watchAreas,
            watchAddresses,
            _MockReadLocation(),
            _MockOpenLocationSettings(),
            saveAddress,
            startAreasSync,
          ),
        )
        ..registerFactory<AreasBloc>(
          () => AreasBloc(watchAreas, startAreasSync),
        );
      // As `PlaceAccountListener` does.
      final placeBloc = DeliveryPlaceBloc(
        LoadDeliveryPlace(places),
        SaveDeliveryPlace(places),
        watchAreas,
        watchAddresses,
      )..add(const DeliveryPlaceUserChanged('u1'));
      final addressesBloc = AddressesBloc(
        watchAddresses,
        watchAreas,
        startAreasSync,
        DeleteAddress(addresses),
        saveAddress,
      )..add(const AddressesUserChanged('u1'));
      // Not awaited: the pumped clock is gone by then.
      addTearDown(() {
        unawaited(placeBloc.close());
        unawaited(addressesBloc.close());
      });
      return pumpRouter(
        tester,
        Flavor.prod,
        initialLocation: AppRoutes.account,
        realPlace: placeBloc,
        realAddresses: addressesBloc,
        auth: auth,
        authChanges: authChanges,
      );
    }

    Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> openAddresses(WidgetTester tester) =>
        tapAndSettle(tester, find.text(l10n.addressesTitle));

    Future<void> goBack(WidgetTester tester) =>
        tapAndSettle(tester, find.bySemanticsLabel(l10n.appBarBack));

    /// Opens the menu of the card with [id], and taps [row] in it.
    Future<void> tapInMenu(WidgetTester tester, String id, String row) async {
      await tapAndSettle(
        tester,
        find.descendant(
          of: find.byKey(ValueKey(id)),
          matching: find.byType(AddressMenuButton),
        ),
      );
      await tapAndSettle(tester, find.text(row));
    }

    Future<void> enterDescription(WidgetTester tester, String text) =>
        tester.enterText(
          find.descendant(
            of: find.byType(HikaMultilineField),
            matching: find.byType(TextField),
          ),
          text,
        );

    /// The descriptions on the list, in order.
    List<String> cards(WidgetTester tester) => [
      for (final card in tester.widgetList<AddressCard>(
        find.byType(AddressCard),
      ))
        card.saved.address.description,
    ];

    /// The descriptions of the cards with the badge.
    List<String> currentCards(WidgetTester tester) => [
      for (final card in tester.widgetList<AddressCard>(
        find.ancestor(
          of: find.widgetWithText(HikaBadge, l10n.addressCurrent),
          matching: find.byType(AddressCard),
        ),
      ))
        card.saved.address.description,
    ];

    testWidgets('should open over the bottom nav when the row is tapped', (
      tester,
    ) async {
      // Arrange
      final router = await pumpAccount(tester);

      // Act
      await openAddresses(tester);

      // Assert
      expect(router.state.uri.path, AppRoutes.addresses);
      expect(find.byType(AddressesPage), findsOneWidget);
      expect(find.byType(HikaBottomNav), findsNothing);
    });

    testWidgets('should return to the account tab when back is tapped', (
      tester,
    ) async {
      // Arrange
      final router = await pumpAccount(tester);
      await openAddresses(tester);

      // Act
      await goBack(tester);

      // Assert
      expect(router.state.uri.path, AppRoutes.account);
      expect(find.byType(AccountTabPage), findsOneWidget);
      expect(find.byType(HikaBottomNav), findsOneWidget);
    });

    for (final (name, auth) in <(String, AuthState)>[
      ('a guest', const AuthGuest()),
      ('not known yet', const AuthUnknown()),
      (
        'without a phone',
        const AuthNeedsPhone(AppUser(uid: 'u1', hasProfile: false)),
      ),
    ]) {
      testWidgets('should go home with nothing over it when the customer is '
          '$name', (tester) async {
        // Arrange
        final router = await pumpAccount(tester, auth: auth);

        // Act
        unawaited(router.push(AppRoutes.addresses));
        await tester.pumpAndSettle();

        // Assert
        expect(router.state.uri.path, AppRoutes.home);
        expect(router.canPop(), isFalse);
        expect(find.byType(HomePage), findsOneWidget);
        expect(find.byType(AddressesPage), findsNothing);
      });
    }

    testWidgets('should stay open when the session ends and the route builds '
        'again', (tester) async {
      // Arrange
      final authChanges = StreamController<AuthState>();
      addTearDown(() => unawaited(authChanges.close()));
      final router = await pumpAccount(tester, authChanges: authChanges.stream);
      await openAddresses(tester);

      // Act
      authChanges.add(const AuthGuest());
      await tester.pumpAndSettle();
      router.refresh();
      await tester.pumpAndSettle();

      // Assert
      expect(router.state.uri.path, AppRoutes.addresses);
      expect(find.byType(AddressesPage), findsOneWidget);
    });

    testWidgets('should go back to the list with the new card last and current '
        'when an address is added', (tester) async {
      // Arrange
      final router = await pumpAccount(tester);
      await openAddresses(tester);
      await tapAndSettle(tester, find.text(l10n.addressAdd));
      await tapAndSettle(tester, find.byType(HikaDropdownField));
      await tapAndSettle(tester, find.widgetWithText(AreaRow, market.name));
      await enterDescription(tester, newText);
      await tapAndSettle(tester, find.text(l10n.addressHome));

      // Act
      await tapAndSettle(tester, find.text(l10n.addressSave));

      // Assert
      expect(router.state.uri.path, AppRoutes.addresses);
      expect(cards(tester), [work.description, family.description, newText]);
      expect(currentCards(tester), [newText]);
    });

    testWidgets('should go back to the list with the new text in the same '
        'place when an address is edited', (tester) async {
      // Arrange
      final router = await pumpAccount(tester);
      await openAddresses(tester);
      await tapInMenu(tester, work.id, l10n.addressMenuEdit);
      await enterDescription(tester, newText);

      // Act
      await tapAndSettle(tester, find.text(l10n.addressSaveEdit));

      // Assert
      expect(router.state.uri.path, AppRoutes.addresses);
      expect(cards(tester), [newText, family.description]);
    });

    testWidgets('should bring back the current address when it is deleted and '
        '«تراجع» is tapped on the account tab', (tester) async {
      // Arrange
      final router = await pumpAccount(tester);
      await openAddresses(tester);
      await tapInMenu(tester, work.id, l10n.addressMenuDelete);
      expect(cards(tester), [family.description]);
      expect(currentCards(tester), isEmpty);
      await goBack(tester);
      expect(router.state.uri.path, AppRoutes.account);

      // Act
      await tapAndSettle(tester, find.text(l10n.snackbarUndo));

      // Assert
      await openAddresses(tester);
      expect(cards(tester), [work.description, family.description]);
      expect(currentCards(tester), [work.description]);
    });
  });

  group('createRouter auth', () {
    const general = 'سجل دخولك عشان تستمتع بكل مميزات هيكا';
    const orders = 'سجل دخولك عشان تتابع طلباتك';

    setUp(() {
      sl.registerFactory<SignInBloc>(() {
        final bloc = _MockSignInBloc();
        whenListen(
          bloc,
          const Stream<SignInState>.empty(),
          initialState: const SignInIdle(),
        );
        return bloc;
      });
    });

    tearDown(() => sl.reset());

    testWidgets('should show the orders subtitle when the reason is orders', (
      tester,
    ) async {
      // Arrange
      final router = await pumpRouter(tester, Flavor.prod);

      // Act
      unawaited(router.push('${AppRoutes.auth}?reason=orders'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(AuthPage), findsOneWidget);
      expect(find.text(orders), findsOneWidget);
    });

    testWidgets('should show the general subtitle when the reason is unknown', (
      tester,
    ) async {
      // Arrange
      final router = await pumpRouter(tester, Flavor.prod);

      // Act
      unawaited(router.push('${AppRoutes.auth}?reason=bad'));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(AuthPage), findsOneWidget);
      expect(find.text(general), findsOneWidget);
      expect(find.text(orders), findsNothing);
    });
  });

  group('createRouter phone', () {
    setUp(() {
      sl.registerFactory<PhoneBloc>(() {
        final bloc = _MockPhoneBloc();
        whenListen(
          bloc,
          const Stream<PhoneState>.empty(),
          initialState: const PhoneIdle(),
        );
        return bloc;
      });
    });

    tearDown(() => sl.reset());

    testWidgets('should show the phone page when /phone is pushed', (
      tester,
    ) async {
      // Arrange
      final router = await pumpRouter(tester, Flavor.prod);

      // Act
      unawaited(router.push(AppRoutes.phone));
      await tester.pumpAndSettle();

      // Assert
      expect(find.byType(PhonePage), findsOneWidget);
    });
  });

  group('createRouter transitions', () {
    setUp(() {
      sl
        ..registerFactory<SplashBloc>(() {
          final bloc = _MockSplashBloc();
          whenListen(
            bloc,
            const Stream<SplashState>.empty(),
            initialState: const SplashLoading(),
          );
          return bloc;
        })
        ..registerFactory<WelcomeBloc>(() {
          final bloc = _MockWelcomeBloc();
          whenListen(
            bloc,
            const Stream<WelcomeState>.empty(),
            initialState: const WelcomeInitial(),
          );
          return bloc;
        })
        ..registerFactory<SignInBloc>(() {
          final bloc = _MockSignInBloc();
          whenListen(
            bloc,
            const Stream<SignInState>.empty(),
            initialState: const SignInIdle(),
          );
          return bloc;
        });
    });

    tearDown(() => sl.reset());

    for (final (from, to, page) in [
      (AppRoutes.home, AppRoutes.splash, SplashPage),
      (AppRoutes.splash, AppRoutes.welcome, WelcomePage),
      (AppRoutes.welcome, AppRoutes.home, ShellPage),
      (AppRoutes.home, AppRoutes.forceUpdate, ForceUpdatePage),
      (AppRoutes.home, AppRoutes.maintenance, MaintenancePage),
    ]) {
      testWidgets('should fade with no slide when going from $from to $to', (
        tester,
      ) async {
        // Arrange
        final router = await pumpRouter(
          tester,
          Flavor.prod,
          initialLocation: from,
        );

        // Act
        router.go(to);
        await _pumpToMiddle(tester);

        // Assert
        expect(tester.getTopLeft(find.byType(page)), Offset.zero);
        expect(_isFading(tester, find.byType(page)), isTrue);
      });
    }

    testWidgets('should slide in from the left when a detail page is pushed', (
      tester,
    ) async {
      // Arrange
      final router = await pumpRouter(tester, Flavor.prod);

      // Act
      unawaited(router.push('/detail'));
      await _pumpToMiddle(tester);

      // Assert
      final detail = tester.getTopLeft(find.byType(PlaceholderTabPage).last);
      expect(detail.dx, lessThan(0));
      expect(detail.dy, 0);
    });

    testWidgets('should rise from the bottom when auth is pushed', (
      tester,
    ) async {
      // Arrange
      final router = await pumpRouter(tester, Flavor.prod);

      // Act
      unawaited(router.push(AppRoutes.auth));
      await _pumpToMiddle(tester);

      // Assert
      final auth = tester.getTopLeft(find.byType(AuthPage));
      expect(auth.dx, 0);
      expect(auth.dy, greaterThan(0));
    });
  });
}
