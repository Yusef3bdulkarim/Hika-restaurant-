import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator_platform_interface/geolocator_platform_interface.dart';
import 'package:get_it/get_it.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:image_picker/image_picker.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/address/data/data_sources/addresses_remote_data_source.dart';
import '../../features/address/data/data_sources/delivery_areas_remote_data_source.dart';
import '../../features/address/data/data_sources/delivery_place_local_data_source.dart';
import '../../features/address/data/data_sources/location_data_source.dart';
import '../../features/address/data/repositories/addresses_repository_impl.dart';
import '../../features/address/data/repositories/delivery_areas_repository_impl.dart';
import '../../features/address/data/repositories/delivery_place_repository_impl.dart';
import '../../features/address/data/repositories/location_repository_impl.dart';
import '../../features/address/domain/repositories/addresses_repository.dart';
import '../../features/address/domain/repositories/delivery_areas_repository.dart';
import '../../features/address/domain/repositories/delivery_place_repository.dart';
import '../../features/address/domain/repositories/location_repository.dart';
import '../../features/address/domain/usecases/delete_address.dart';
import '../../features/address/domain/usecases/load_delivery_place.dart';
import '../../features/address/domain/usecases/new_address_id.dart';
import '../../features/address/domain/usecases/open_location_settings.dart';
import '../../features/address/domain/usecases/read_location.dart';
import '../../features/address/domain/usecases/save_address.dart';
import '../../features/address/domain/usecases/save_delivery_place.dart';
import '../../features/address/domain/usecases/start_areas_sync.dart';
import '../../features/address/domain/usecases/watch_addresses.dart';
import '../../features/address/domain/usecases/watch_delivery_areas.dart';
import '../../features/address/presentation/bloc/address_form_bloc.dart';
import '../../features/address/presentation/bloc/addresses_bloc.dart';
import '../../features/address/presentation/bloc/areas_bloc.dart';
import '../../features/address/presentation/bloc/delivery_place_bloc.dart';
import '../../features/app_config/data/data_sources/app_config_remote_data_source.dart';
import '../../features/app_config/data/data_sources/first_launch_local_data_source.dart';
import '../../features/app_config/data/repositories/app_config_repository_impl.dart';
import '../../features/app_config/data/repositories/first_launch_repository_impl.dart';
import '../../features/app_config/domain/repositories/app_config_repository.dart';
import '../../features/app_config/domain/repositories/first_launch_repository.dart';
import '../../features/app_config/domain/usecases/check_first_launch.dart';
import '../../features/app_config/domain/usecases/get_app_config.dart';
import '../../features/app_config/domain/usecases/mark_first_launch_done.dart';
import '../../features/app_config/presentation/bloc/app_config_bloc.dart';
import '../../features/app_config/presentation/bloc/splash_bloc.dart';
import '../../features/app_config/presentation/bloc/welcome_bloc.dart';
import '../../features/auth/data/data_sources/auth_remote_data_source.dart';
import '../../features/auth/data/data_sources/profile_remote_data_source.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/data/repositories/profile_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/repositories/profile_repository.dart';
import '../../features/auth/domain/usecases/complete_profile.dart';
import '../../features/auth/domain/usecases/get_account_phone.dart';
import '../../features/auth/domain/usecases/sign_in_with_google.dart';
import '../../features/auth/domain/usecases/sign_out.dart';
import '../../features/auth/domain/usecases/watch_session.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/bloc/phone_bloc.dart';
import '../../features/auth/presentation/bloc/sign_in_bloc.dart';
import '../../features/cart/data/data_sources/cart_local_data_source.dart';
import '../../features/cart/data/data_sources/cart_pricing_local_data_source.dart';
import '../../features/cart/data/data_sources/cart_pricing_remote_data_source.dart';
import '../../features/cart/data/repositories/cart_pricing_repository_impl.dart';
import '../../features/cart/data/repositories/cart_repository_impl.dart';
import '../../features/cart/domain/repositories/cart_pricing_repository.dart';
import '../../features/cart/domain/repositories/cart_repository.dart';
import '../../features/cart/domain/usecases/accept_line_prices.dart';
import '../../features/cart/domain/usecases/add_to_cart.dart';
import '../../features/cart/domain/usecases/change_line_qty.dart';
import '../../features/cart/domain/usecases/clear_cart.dart';
import '../../features/cart/domain/usecases/empty_cart.dart';
import '../../features/cart/domain/usecases/load_bill_rules.dart';
import '../../features/cart/domain/usecases/load_cart.dart';
import '../../features/cart/domain/usecases/load_last_bill.dart';
import '../../features/cart/domain/usecases/preview_cart.dart';
import '../../features/cart/domain/usecases/replace_line.dart';
import '../../features/cart/domain/usecases/restore_cart.dart';
import '../../features/cart/domain/usecases/return_lines.dart';
import '../../features/cart/domain/usecases/set_promo_code.dart';
import '../../features/cart/presentation/bloc/cart_bloc.dart';
import '../../features/cart/presentation/bloc/cart_menu_bloc.dart';
import '../../features/cart/presentation/bloc/cart_page_bloc.dart';
import '../../features/checkout/data/data_sources/checkout_remote_data_source.dart';
import '../../features/checkout/data/data_sources/sent_order_local_data_source.dart';
import '../../features/checkout/data/repositories/checkout_repository_impl.dart';
import '../../features/checkout/data/repositories/sent_order_repository_impl.dart';
import '../../features/checkout/domain/repositories/checkout_repository.dart';
import '../../features/checkout/domain/repositories/sent_order_repository.dart';
import '../../features/checkout/domain/usecases/check_sent_order.dart';
import '../../features/checkout/domain/usecases/forget_sent_order.dart';
import '../../features/checkout/domain/usecases/get_checkout_options.dart';
import '../../features/checkout/domain/usecases/order_id_for.dart';
import '../../features/checkout/domain/usecases/place_order.dart';
import '../../features/checkout/presentation/bloc/checkout_bloc.dart';
import '../../features/checkout/presentation/bloc/order_send_bloc.dart';
import '../../features/connectivity/data/data_sources/connectivity_data_source.dart';
import '../../features/connectivity/data/repositories/connectivity_repository_impl.dart';
import '../../features/connectivity/domain/repositories/connectivity_repository.dart';
import '../../features/connectivity/domain/usecases/observe_connectivity.dart';
import '../../features/connectivity/presentation/bloc/connectivity_bloc.dart';
import '../../features/favorites/data/data_sources/favorites_remote_data_source.dart';
import '../../features/favorites/data/repositories/favorites_repository_impl.dart';
import '../../features/favorites/domain/repositories/favorites_repository.dart';
import '../../features/favorites/domain/usecases/set_favorite.dart';
import '../../features/favorites/domain/usecases/watch_is_favorite.dart';
import '../../features/home/data/data_sources/banners_remote_data_source.dart';
import '../../features/home/data/repositories/banners_repository_impl.dart';
import '../../features/home/domain/repositories/banners_repository.dart';
import '../../features/home/domain/usecases/start_banners_sync.dart';
import '../../features/home/domain/usecases/watch_banners.dart';
import '../../features/home/presentation/bloc/home_bloc.dart';
import '../../features/menu/data/data_sources/menu_remote_data_source.dart';
import '../../features/menu/data/data_sources/recent_searches_local_data_source.dart';
import '../../features/menu/data/repositories/menu_repository_impl.dart';
import '../../features/menu/data/repositories/recent_searches_repository_impl.dart';
import '../../features/menu/domain/repositories/menu_repository.dart';
import '../../features/menu/domain/repositories/recent_searches_repository.dart';
import '../../features/menu/domain/usecases/clear_recent_searches.dart';
import '../../features/menu/domain/usecases/load_recent_searches.dart';
import '../../features/menu/domain/usecases/remove_recent_search.dart';
import '../../features/menu/domain/usecases/save_recent_search.dart';
import '../../features/menu/domain/usecases/start_menu_sync.dart';
import '../../features/menu/domain/usecases/watch_menu.dart';
import '../../features/menu/presentation/bloc/item_details_bloc.dart';
import '../../features/menu/presentation/bloc/meal_details_bloc.dart';
import '../../features/menu/presentation/bloc/menu_bloc.dart';
import '../../features/menu/presentation/bloc/search_bloc.dart';
import '../../features/notifications/data/data_sources/notification_permission_data_source.dart';
import '../../features/notifications/data/data_sources/push_prompt_local_data_source.dart';
import '../../features/notifications/data/repositories/notification_permission_repository_impl.dart';
import '../../features/notifications/data/repositories/push_prompt_repository_impl.dart';
import '../../features/notifications/domain/repositories/notification_permission_repository.dart';
import '../../features/notifications/domain/repositories/push_prompt_repository.dart';
import '../../features/notifications/domain/usecases/open_push_prompt.dart';
import '../../features/notifications/domain/usecases/turn_on_notifications.dart';
import '../../features/notifications/presentation/bloc/push_prompt_bloc.dart';
import '../../features/offers/data/data_sources/promo_codes_remote_data_source.dart';
import '../../features/offers/data/repositories/promo_codes_repository_impl.dart';
import '../../features/offers/domain/repositories/promo_codes_repository.dart';
import '../../features/offers/domain/usecases/start_promo_codes_sync.dart';
import '../../features/offers/domain/usecases/watch_promo_codes.dart';
import '../../features/offers/presentation/bloc/offers_bloc.dart';
import '../../features/orders/data/data_sources/kept_transfer_local_data_source.dart';
import '../../features/orders/data/data_sources/orders_remote_data_source.dart';
import '../../features/orders/data/data_sources/receipt_picker_data_source.dart';
import '../../features/orders/data/data_sources/receipt_remote_data_source.dart';
import '../../features/orders/data/data_sources/transfer_remote_data_source.dart';
import '../../features/orders/data/repositories/kept_transfer_repository_impl.dart';
import '../../features/orders/data/repositories/orders_repository_impl.dart';
import '../../features/orders/data/repositories/receipt_repository_impl.dart';
import '../../features/orders/data/repositories/transfer_repository_impl.dart';
import '../../features/orders/domain/repositories/kept_transfer_repository.dart';
import '../../features/orders/domain/repositories/orders_repository.dart';
import '../../features/orders/domain/repositories/receipt_repository.dart';
import '../../features/orders/domain/repositories/transfer_repository.dart';
import '../../features/orders/domain/usecases/cancel_waiting_order.dart';
import '../../features/orders/domain/usecases/change_payment.dart';
import '../../features/orders/domain/usecases/forget_kept_transfer.dart';
import '../../features/orders/domain/usecases/load_kept_transfer.dart';
import '../../features/orders/domain/usecases/pick_receipt.dart';
import '../../features/orders/domain/usecases/recover_receipt.dart';
import '../../features/orders/domain/usecases/save_kept_transfer.dart';
import '../../features/orders/domain/usecases/start_receipt_upload.dart';
import '../../features/orders/domain/usecases/submit_receipt.dart';
import '../../features/orders/domain/usecases/upload_receipt.dart';
import '../../features/orders/domain/usecases/watch_order.dart';
import '../../features/orders/presentation/bloc/order_placed_bloc.dart';
import '../../features/orders/presentation/bloc/transfer_action_bloc.dart';
import '../../features/orders/presentation/bloc/waiting_transfer_bloc.dart';
import '../firebase/firebase_auth_provider.dart';
import '../firebase/firestore_provider.dart';
import '../firebase/functions_provider.dart';
import '../firebase/google_sign_in_provider.dart';
import '../firebase/storage_provider.dart';
import '../launcher/url_launcher_service.dart';
import '../storage/local_storage.dart';

final sl = GetIt.instance;

void configureDependencies() {
  sl
    ..registerSingletonAsync<PackageInfo>(() => PackageInfo.fromPlatform())
    ..registerLazySingleton<FirestoreProvider>(FirestoreProvider.new)
    ..registerLazySingleton<FirebaseAuthProvider>(FirebaseAuthProvider.new)
    ..registerLazySingleton<FunctionsProvider>(FunctionsProvider.new)
    ..registerLazySingleton<StorageProvider>(StorageProvider.new)
    ..registerLazySingleton<GoogleSignInProvider>(
      () => GoogleSignInProvider(
        GoogleSignIn.instance,
        clientId: defaultTargetPlatform == TargetPlatform.iOS
            ? Firebase.app().options.iosClientId
            : null,
      ),
    )
    ..registerLazySingleton<UrlLauncherService>(
      () => UrlLauncherService(platform: defaultTargetPlatform),
    )
    ..registerLazySingleton<SharedPreferencesAsync>(SharedPreferencesAsync.new)
    ..registerLazySingleton<LocalStorage>(() => LocalStorage(sl()))
    ..registerLazySingleton<FirstLaunchLocalDataSource>(
      () => FirstLaunchLocalDataSource(sl()),
    )
    ..registerLazySingleton<AppConfigRemoteDataSource>(
      () => AppConfigRemoteDataSource(sl()),
    )
    ..registerLazySingleton<AppConfigRepository>(
      () => AppConfigRepositoryImpl(sl()),
    )
    ..registerLazySingleton<FirstLaunchRepository>(
      () => FirstLaunchRepositoryImpl(sl()),
    )
    ..registerLazySingleton<GetAppConfig>(() => GetAppConfig(sl()))
    ..registerLazySingleton<CheckFirstLaunch>(() => CheckFirstLaunch(sl()))
    ..registerLazySingleton<MarkFirstLaunchDone>(
      () => MarkFirstLaunchDone(sl()),
    )
    ..registerLazySingleton<AppConfigBloc>(() => AppConfigBloc(sl()))
    ..registerLazySingleton<ConnectivityDataSource>(
      () => ConnectivityDataSource(Connectivity()),
    )
    ..registerLazySingleton<ConnectivityRepository>(
      () => ConnectivityRepositoryImpl(sl()),
    )
    ..registerLazySingleton<ObserveConnectivity>(
      () => ObserveConnectivity(sl()),
    )
    ..registerLazySingleton<ConnectivityBloc>(() => ConnectivityBloc(sl()))
    ..registerLazySingleton<AuthRemoteDataSource>(
      () => AuthRemoteDataSource(sl(), sl()),
    )
    ..registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl(sl()))
    ..registerLazySingleton<ProfileRemoteDataSource>(
      () => ProfileRemoteDataSource(sl(), sl()),
    )
    ..registerLazySingleton<ProfileRepository>(
      () => ProfileRepositoryImpl(sl()),
    )
    ..registerLazySingleton<WatchSession>(() => WatchSession(sl(), sl()))
    ..registerLazySingleton<SignInWithGoogle>(() => SignInWithGoogle(sl()))
    ..registerLazySingleton<SignOut>(() => SignOut(sl()))
    ..registerLazySingleton<CompleteProfile>(() => CompleteProfile(sl()))
    ..registerLazySingleton<GetAccountPhone>(() => GetAccountPhone(sl()))
    ..registerLazySingleton<AuthBloc>(() => AuthBloc(sl()))
    ..registerLazySingleton<MenuRemoteDataSource>(
      () => MenuRemoteDataSource(sl()),
    )
    ..registerLazySingleton<MenuRepository>(() => MenuRepositoryImpl(sl()))
    ..registerLazySingleton<StartMenuSync>(() => StartMenuSync(sl()))
    ..registerLazySingleton<WatchMenu>(() => WatchMenu(sl()))
    ..registerLazySingleton<RecentSearchesLocalDataSource>(
      () => RecentSearchesLocalDataSource(sl()),
    )
    ..registerLazySingleton<RecentSearchesRepository>(
      () => RecentSearchesRepositoryImpl(sl()),
    )
    ..registerLazySingleton<LoadRecentSearches>(() => LoadRecentSearches(sl()))
    ..registerLazySingleton<SaveRecentSearch>(() => SaveRecentSearch(sl()))
    ..registerLazySingleton<RemoveRecentSearch>(() => RemoveRecentSearch(sl()))
    ..registerLazySingleton<ClearRecentSearches>(
      () => ClearRecentSearches(sl()),
    )
    ..registerLazySingleton<CartLocalDataSource>(
      () => CartLocalDataSource(sl()),
    )
    ..registerLazySingleton<CartRepository>(() => CartRepositoryImpl(sl()))
    ..registerLazySingleton<LoadCart>(() => LoadCart(sl()))
    ..registerLazySingleton<AddToCart>(() => AddToCart(sl()))
    ..registerLazySingleton<ChangeLineQty>(() => ChangeLineQty(sl()))
    ..registerLazySingleton<SetPromoCode>(() => SetPromoCode(sl()))
    ..registerLazySingleton<ReplaceLine>(() => ReplaceLine(sl()))
    ..registerLazySingleton<AcceptLinePrices>(() => AcceptLinePrices(sl()))
    ..registerLazySingleton<ClearCart>(() => ClearCart(sl()))
    ..registerLazySingleton<RestoreCart>(() => RestoreCart(sl()))
    ..registerLazySingleton<EmptyCart>(() => EmptyCart(sl()))
    ..registerLazySingleton<ReturnLines>(() => ReturnLines(sl()))
    ..registerLazySingleton<CartPricingRemoteDataSource>(
      () => CartPricingRemoteDataSource(sl()),
    )
    ..registerLazySingleton<CartPricingLocalDataSource>(
      () => CartPricingLocalDataSource(sl()),
    )
    ..registerLazySingleton<CartPricingRepository>(
      () => CartPricingRepositoryImpl(sl(), sl()),
    )
    ..registerLazySingleton<PreviewCart>(() => PreviewCart(sl()))
    ..registerLazySingleton<LoadLastBill>(() => LoadLastBill(sl()))
    ..registerLazySingleton<LoadBillRules>(() => LoadBillRules(sl()))
    ..registerLazySingleton<CartBloc>(
      () =>
          CartBloc(sl(), sl(), sl(), sl(), sl(), sl(), sl(), sl(), sl(), sl()),
    )
    ..registerLazySingleton<CartPageBloc>(() => CartPageBloc(sl(), sl(), sl()))
    ..registerLazySingleton<FavoritesRemoteDataSource>(
      () => FavoritesRemoteDataSource(sl()),
    )
    ..registerLazySingleton<FavoritesRepository>(
      () => FavoritesRepositoryImpl(sl()),
    )
    ..registerLazySingleton<WatchIsFavorite>(() => WatchIsFavorite(sl()))
    ..registerLazySingleton<SetFavorite>(() => SetFavorite(sl()))
    ..registerLazySingleton<PromoCodesRemoteDataSource>(
      () => PromoCodesRemoteDataSource(sl()),
    )
    ..registerLazySingleton<PromoCodesRepository>(
      () => PromoCodesRepositoryImpl(sl()),
    )
    ..registerLazySingleton<StartPromoCodesSync>(
      () => StartPromoCodesSync(sl()),
    )
    ..registerLazySingleton<WatchPromoCodes>(() => WatchPromoCodes(sl()))
    ..registerLazySingleton<BannersRemoteDataSource>(
      () => BannersRemoteDataSource(sl()),
    )
    ..registerLazySingleton<BannersRepository>(
      () => BannersRepositoryImpl(sl()),
    )
    ..registerLazySingleton<StartBannersSync>(() => StartBannersSync(sl()))
    ..registerLazySingleton<WatchBanners>(() => WatchBanners(sl()))
    ..registerLazySingleton<DeliveryAreasRemoteDataSource>(
      () => DeliveryAreasRemoteDataSource(sl()),
    )
    ..registerLazySingleton<DeliveryAreasRepository>(
      () => DeliveryAreasRepositoryImpl(sl()),
    )
    ..registerLazySingleton<StartAreasSync>(() => StartAreasSync(sl()))
    ..registerLazySingleton<WatchDeliveryAreas>(() => WatchDeliveryAreas(sl()))
    ..registerLazySingleton<AddressesRemoteDataSource>(
      () => AddressesRemoteDataSource(sl(), sl()),
    )
    ..registerLazySingleton<AddressesRepository>(
      () => AddressesRepositoryImpl(sl()),
    )
    ..registerLazySingleton<WatchAddresses>(() => WatchAddresses(sl()))
    ..registerLazySingleton<NewAddressId>(() => NewAddressId(sl()))
    ..registerLazySingleton<SaveAddress>(() => SaveAddress(sl()))
    ..registerLazySingleton<DeleteAddress>(() => DeleteAddress(sl()))
    ..registerLazySingleton<LocationDataSource>(
      () => LocationDataSource(
        GeolocatorPlatform.instance,
        platform: defaultTargetPlatform,
      ),
    )
    ..registerLazySingleton<LocationRepository>(
      () => LocationRepositoryImpl(sl()),
    )
    ..registerLazySingleton<ReadLocation>(() => ReadLocation(sl()))
    ..registerLazySingleton<OpenLocationSettings>(
      () => OpenLocationSettings(sl()),
    )
    ..registerLazySingleton<DeliveryPlaceLocalDataSource>(
      () => DeliveryPlaceLocalDataSource(sl()),
    )
    ..registerLazySingleton<DeliveryPlaceRepository>(
      () => DeliveryPlaceRepositoryImpl(sl()),
    )
    ..registerLazySingleton<LoadDeliveryPlace>(() => LoadDeliveryPlace(sl()))
    ..registerLazySingleton<SaveDeliveryPlace>(() => SaveDeliveryPlace(sl()))
    ..registerLazySingleton<DeliveryPlaceBloc>(
      () => DeliveryPlaceBloc(sl(), sl(), sl(), sl()),
    )
    ..registerLazySingleton<AddressesBloc>(
      () => AddressesBloc(sl(), sl(), sl(), sl(), sl()),
    )
    ..registerLazySingleton<OrdersRemoteDataSource>(
      () => OrdersRemoteDataSource(sl()),
    )
    ..registerLazySingleton<OrdersRepository>(() => OrdersRepositoryImpl(sl()))
    ..registerLazySingleton<WatchOrder>(() => WatchOrder(sl()))
    ..registerLazySingleton<TransferRemoteDataSource>(
      () => TransferRemoteDataSource(sl()),
    )
    ..registerLazySingleton<TransferRepository>(
      () => TransferRepositoryImpl(sl()),
    )
    ..registerLazySingleton<StartReceiptUpload>(() => StartReceiptUpload(sl()))
    ..registerLazySingleton<SubmitReceipt>(() => SubmitReceipt(sl()))
    ..registerLazySingleton<ChangePayment>(() => ChangePayment(sl()))
    ..registerLazySingleton<CancelWaitingOrder>(() => CancelWaitingOrder(sl()))
    ..registerLazySingleton<KeptTransferLocalDataSource>(
      () => KeptTransferLocalDataSource(sl()),
    )
    ..registerLazySingleton<KeptTransferRepository>(
      () => KeptTransferRepositoryImpl(sl()),
    )
    ..registerLazySingleton<ReceiptPickerDataSource>(
      () => ReceiptPickerDataSource(
        ImagePicker(),
        platform: defaultTargetPlatform,
      ),
    )
    ..registerLazySingleton<ReceiptRemoteDataSource>(
      () => ReceiptRemoteDataSource(sl()),
    )
    ..registerLazySingleton<ReceiptRepository>(
      () => ReceiptRepositoryImpl(sl(), sl()),
    )
    ..registerLazySingleton<LoadKeptTransfer>(
      () => LoadKeptTransfer(sl(), sl()),
    )
    ..registerLazySingleton<SaveKeptTransfer>(() => SaveKeptTransfer(sl()))
    ..registerLazySingleton<ForgetKeptTransfer>(() => ForgetKeptTransfer(sl()))
    ..registerLazySingleton<PickReceipt>(() => PickReceipt(sl()))
    ..registerLazySingleton<RecoverReceipt>(() => RecoverReceipt(sl()))
    ..registerLazySingleton<UploadReceipt>(() => UploadReceipt(sl(), sl()))
    // The waiting order and its upload outlive the page (X10-X16).
    ..registerLazySingleton<WaitingTransferBloc>(
      () => WaitingTransferBloc(
        sl<LoadKeptTransfer>(),
        sl<SaveKeptTransfer>(),
        sl<ForgetKeptTransfer>(),
        sl<WatchOrder>(),
        sl<PickReceipt>(),
        sl<RecoverReceipt>(),
        sl<UploadReceipt>(),
      ),
    )
    ..registerLazySingleton<NotificationPermissionDataSource>(
      () => NotificationPermissionDataSource(
        FirebaseMessaging.instance,
        GeolocatorPlatform.instance,
        platform: defaultTargetPlatform,
      ),
    )
    ..registerLazySingleton<NotificationPermissionRepository>(
      () => NotificationPermissionRepositoryImpl(sl()),
    )
    ..registerLazySingleton<PushPromptLocalDataSource>(
      () => PushPromptLocalDataSource(sl()),
    )
    ..registerLazySingleton<PushPromptRepository>(
      () => PushPromptRepositoryImpl(sl()),
    )
    ..registerLazySingleton<OpenPushPrompt>(() => OpenPushPrompt(sl(), sl()))
    ..registerLazySingleton<TurnOnNotifications>(
      () => TurnOnNotifications(sl()),
    )
    ..registerLazySingleton<CheckoutRemoteDataSource>(
      () => CheckoutRemoteDataSource(sl(), sl(), sl()),
    )
    ..registerLazySingleton<CheckoutRepository>(
      () => CheckoutRepositoryImpl(sl()),
    )
    ..registerLazySingleton<SentOrderLocalDataSource>(
      () => SentOrderLocalDataSource(sl()),
    )
    ..registerLazySingleton<SentOrderRepository>(
      () => SentOrderRepositoryImpl(sl()),
    )
    ..registerLazySingleton<GetCheckoutOptions>(() => GetCheckoutOptions(sl()))
    ..registerLazySingleton<OrderIdFor>(() => OrderIdFor(sl(), sl()))
    ..registerLazySingleton<PlaceOrder>(() => PlaceOrder(sl(), sl()))
    ..registerLazySingleton<CheckSentOrder>(() => CheckSentOrder(sl(), sl()))
    ..registerLazySingleton<ForgetSentOrder>(() => ForgetSentOrder(sl()))
    // An order outlives the page that sent it (Z5).
    ..registerLazySingleton<OrderSendBloc>(
      () => OrderSendBloc(
        sl<OrderIdFor>(),
        sl<PlaceOrder>(),
        sl<ForgetSentOrder>(),
        sl<CheckSentOrder>(),
      ),
    )
    ..registerFactory<SplashBloc>(
      () => SplashBloc(
        sl<AppConfigBloc>(),
        sl<AuthBloc>(),
        sl<CheckFirstLaunch>(),
        sl(),
      ),
    )
    ..registerFactory<WelcomeBloc>(() => WelcomeBloc(sl<MarkFirstLaunchDone>()))
    ..registerFactory<SignInBloc>(() => SignInBloc(sl<SignInWithGoogle>()))
    ..registerFactory<PhoneBloc>(
      () => PhoneBloc(sl<CompleteProfile>(), sl<SignOut>()),
    )
    ..registerFactory<MenuBloc>(
      () => MenuBloc(sl<WatchMenu>(), sl<StartMenuSync>()),
    )
    ..registerFactory<ItemDetailsBloc>(
      () => ItemDetailsBloc(
        sl<WatchMenu>(),
        sl<StartMenuSync>(),
        sl<WatchIsFavorite>(),
        sl<SetFavorite>(),
      ),
    )
    ..registerFactory<MealDetailsBloc>(
      () => MealDetailsBloc(sl<WatchMenu>(), sl<StartMenuSync>()),
    )
    ..registerFactory<SearchBloc>(
      () => SearchBloc(
        sl<WatchMenu>(),
        sl<StartMenuSync>(),
        sl<LoadRecentSearches>(),
        sl<SaveRecentSearch>(),
        sl<RemoveRecentSearch>(),
        sl<ClearRecentSearches>(),
      ),
    )
    ..registerFactory<OffersBloc>(
      () => OffersBloc(
        sl<WatchMenu>(),
        sl<StartMenuSync>(),
        sl<WatchPromoCodes>(),
        sl<StartPromoCodesSync>(),
      ),
    )
    ..registerFactory<CartMenuBloc>(
      () => CartMenuBloc(sl<WatchMenu>(), sl<WatchPromoCodes>()),
    )
    ..registerFactory<CheckoutBloc>(
      () => CheckoutBloc(
        sl<GetCheckoutOptions>(),
        sl<PreviewCart>(),
        sl<LoadLastBill>(),
        sl<GetAccountPhone>(),
      ),
    )
    ..registerFactory<OrderPlacedBloc>(() => OrderPlacedBloc(sl<WatchOrder>()))
    ..registerFactory<PushPromptBloc>(
      () => PushPromptBloc(sl<OpenPushPrompt>(), sl<TurnOnNotifications>()),
    )
    ..registerFactory<TransferActionBloc>(
      () => TransferActionBloc(
        sl<SubmitReceipt>(),
        sl<ChangePayment>(),
        sl<CancelWaitingOrder>(),
      ),
    )
    ..registerFactory<AreasBloc>(
      () => AreasBloc(sl<WatchDeliveryAreas>(), sl<StartAreasSync>()),
    )
    ..registerFactory<AddressFormBloc>(
      () => AddressFormBloc(
        sl<NewAddressId>(),
        sl<WatchDeliveryAreas>(),
        sl<WatchAddresses>(),
        sl<ReadLocation>(),
        sl<OpenLocationSettings>(),
        sl<SaveAddress>(),
        sl<StartAreasSync>(),
      ),
    )
    ..registerFactory<HomeBloc>(
      () => HomeBloc(
        sl<WatchMenu>(),
        sl<StartMenuSync>(),
        sl<WatchBanners>(),
        sl<StartBannersSync>(),
        sl<WatchPromoCodes>(),
        sl<StartPromoCodesSync>(),
      ),
    );
}
