import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hika_app/core/di/injection.dart';
import 'package:hika_app/core/firebase/firestore_provider.dart';
import 'package:hika_app/core/firebase/functions_provider.dart';
import 'package:hika_app/core/firebase/storage_provider.dart';
import 'package:hika_app/core/storage/local_storage.dart';
import 'package:hika_app/features/address/data/data_sources/location_data_source.dart';
import 'package:hika_app/features/address/domain/repositories/addresses_repository.dart';
import 'package:hika_app/features/address/domain/repositories/delivery_areas_repository.dart';
import 'package:hika_app/features/address/domain/repositories/delivery_place_repository.dart';
import 'package:hika_app/features/address/domain/repositories/location_repository.dart';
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
import 'package:hika_app/features/auth/domain/usecases/get_account_phone.dart';
import 'package:hika_app/features/cart/domain/repositories/cart_pricing_repository.dart';
import 'package:hika_app/features/cart/domain/usecases/accept_line_prices.dart';
import 'package:hika_app/features/cart/domain/usecases/add_to_cart.dart';
import 'package:hika_app/features/cart/domain/usecases/change_line_qty.dart';
import 'package:hika_app/features/cart/domain/usecases/clear_cart.dart';
import 'package:hika_app/features/cart/domain/usecases/empty_cart.dart';
import 'package:hika_app/features/cart/domain/usecases/load_bill_rules.dart';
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
import 'package:hika_app/features/checkout/domain/repositories/checkout_repository.dart';
import 'package:hika_app/features/checkout/domain/repositories/sent_order_repository.dart';
import 'package:hika_app/features/checkout/domain/usecases/check_sent_order.dart';
import 'package:hika_app/features/checkout/domain/usecases/forget_sent_order.dart';
import 'package:hika_app/features/checkout/domain/usecases/get_checkout_options.dart';
import 'package:hika_app/features/checkout/domain/usecases/order_id_for.dart';
import 'package:hika_app/features/checkout/domain/usecases/place_order.dart';
import 'package:hika_app/features/checkout/presentation/bloc/checkout_bloc.dart';
import 'package:hika_app/features/checkout/presentation/bloc/order_send_bloc.dart';
import 'package:hika_app/features/favorites/domain/repositories/favorites_repository.dart';
import 'package:hika_app/features/favorites/domain/usecases/set_favorite.dart';
import 'package:hika_app/features/favorites/domain/usecases/watch_is_favorite.dart';
import 'package:hika_app/features/home/domain/repositories/banners_repository.dart';
import 'package:hika_app/features/home/domain/usecases/start_banners_sync.dart';
import 'package:hika_app/features/home/domain/usecases/watch_banners.dart';
import 'package:hika_app/features/home/presentation/bloc/home_bloc.dart';
import 'package:hika_app/features/menu/domain/repositories/menu_repository.dart';
import 'package:hika_app/features/menu/domain/repositories/recent_searches_repository.dart';
import 'package:hika_app/features/menu/domain/usecases/clear_recent_searches.dart';
import 'package:hika_app/features/menu/domain/usecases/load_recent_searches.dart';
import 'package:hika_app/features/menu/domain/usecases/remove_recent_search.dart';
import 'package:hika_app/features/menu/domain/usecases/save_recent_search.dart';
import 'package:hika_app/features/menu/domain/usecases/start_menu_sync.dart';
import 'package:hika_app/features/menu/domain/usecases/watch_menu.dart';
import 'package:hika_app/features/menu/presentation/bloc/search_bloc.dart';
import 'package:hika_app/features/notifications/data/data_sources/notification_permission_data_source.dart';
import 'package:hika_app/features/notifications/domain/repositories/notification_permission_repository.dart';
import 'package:hika_app/features/notifications/domain/repositories/push_prompt_repository.dart';
import 'package:hika_app/features/notifications/presentation/bloc/push_prompt_bloc.dart';
import 'package:hika_app/features/offers/domain/repositories/promo_codes_repository.dart';
import 'package:hika_app/features/offers/domain/usecases/start_promo_codes_sync.dart';
import 'package:hika_app/features/offers/domain/usecases/watch_promo_codes.dart';
import 'package:hika_app/features/offers/presentation/bloc/offers_bloc.dart';
import 'package:hika_app/features/orders/domain/repositories/orders_repository.dart';
import 'package:hika_app/features/orders/domain/repositories/transfer_repository.dart';
import 'package:hika_app/features/orders/domain/usecases/cancel_waiting_order.dart';
import 'package:hika_app/features/orders/domain/usecases/change_payment.dart';
import 'package:hika_app/features/orders/domain/usecases/forget_kept_transfer.dart';
import 'package:hika_app/features/orders/domain/usecases/load_kept_transfer.dart';
import 'package:hika_app/features/orders/domain/usecases/pick_receipt.dart';
import 'package:hika_app/features/orders/domain/usecases/recover_receipt.dart';
import 'package:hika_app/features/orders/domain/usecases/save_kept_transfer.dart';
import 'package:hika_app/features/orders/domain/usecases/start_receipt_upload.dart';
import 'package:hika_app/features/orders/domain/usecases/submit_receipt.dart';
import 'package:hika_app/features/orders/domain/usecases/upload_receipt.dart';
import 'package:hika_app/features/orders/domain/usecases/watch_order.dart';
import 'package:hika_app/features/orders/presentation/bloc/order_placed_bloc.dart';
import 'package:hika_app/features/orders/presentation/bloc/transfer_action_bloc.dart';
import 'package:hika_app/features/orders/presentation/bloc/waiting_transfer_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    PackageInfo.setMockInitialValues(
      appName: 'hika',
      packageName: 'com.hika.app.dev',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
  });

  tearDown(() => sl.reset());

  // The real provider needs an initialized Firebase app.
  Future<void> configureWithFakeFirestore() async {
    configureDependencies();
    await sl.allReady();
    sl
      ..unregister<FirestoreProvider>()
      ..registerLazySingleton<FirestoreProvider>(_MockFirestoreProvider.new);
  }

  // The real provider needs an initialized Firebase app.
  Future<void> configureWithFakeFunctions() async {
    configureDependencies();
    await sl.allReady();
    sl
      ..unregister<FunctionsProvider>()
      ..registerLazySingleton<FunctionsProvider>(_MockFunctionsProvider.new);
  }

  Future<void> configureWithFakeFirebase() async {
    await configureWithFakeFirestore();
    sl
      ..unregister<FunctionsProvider>()
      ..registerLazySingleton<FunctionsProvider>(_MockFunctionsProvider.new);
  }

  // Firestore, Functions and Storage: the waiting transfer uses all three.
  Future<void> configureWithFakeTransfer() async {
    await configureWithFakeFirebase();
    sl
      ..unregister<StorageProvider>()
      ..registerLazySingleton<StorageProvider>(_MockStorageProvider.new);
  }

  group('configureDependencies', () {
    test(
      'should return the same LocalStorage instance when resolved twice',
      () async {
        configureDependencies();
        await sl.allReady();

        expect(sl<LocalStorage>(), same(sl<LocalStorage>()));
      },
    );

    // The real provider needs a Firebase app with a storage bucket.
    test('should register StorageProvider when configured', () async {
      configureDependencies();
      await sl.allReady();

      expect(sl.isRegistered<StorageProvider>(), isTrue);
    });

    group('address', () {
      test('should resolve StartAreasSync and WatchDeliveryAreas', () async {
        await configureWithFakeFirestore();

        expect(sl<StartAreasSync>(), isA<StartAreasSync>());
        expect(sl<WatchDeliveryAreas>(), isA<WatchDeliveryAreas>());
      });

      test('should resolve the saved addresses use cases', () async {
        await configureWithFakeFirebase();

        expect(sl<WatchAddresses>(), isA<WatchAddresses>());
        expect(sl<NewAddressId>(), isA<NewAddressId>());
        expect(sl<SaveAddress>(), isA<SaveAddress>());
        expect(sl<DeleteAddress>(), isA<DeleteAddress>());
      });

      test('should resolve LoadDeliveryPlace and SaveDeliveryPlace', () async {
        configureDependencies();
        await sl.allReady();

        expect(sl<LoadDeliveryPlace>(), isA<LoadDeliveryPlace>());
        expect(sl<SaveDeliveryPlace>(), isA<SaveDeliveryPlace>());
      });

      test(
        'should return the same DeliveryAreasRepository when resolved twice',
        () async {
          await configureWithFakeFirestore();

          expect(
            sl<DeliveryAreasRepository>(),
            same(sl<DeliveryAreasRepository>()),
          );
        },
      );

      test(
        'should return the same AddressesRepository when resolved twice',
        () async {
          await configureWithFakeFirebase();

          expect(sl<AddressesRepository>(), same(sl<AddressesRepository>()));
        },
      );

      test(
        'should return the same DeliveryPlaceRepository when resolved twice',
        () async {
          configureDependencies();
          await sl.allReady();

          expect(
            sl<DeliveryPlaceRepository>(),
            same(sl<DeliveryPlaceRepository>()),
          );
        },
      );

      test(
        'should return the same DeliveryPlaceBloc when resolved twice',
        () async {
          await configureWithFakeFirebase();

          expect(sl<DeliveryPlaceBloc>(), same(sl<DeliveryPlaceBloc>()));
        },
      );

      test(
        'should return the same AddressesBloc when resolved twice',
        () async {
          await configureWithFakeFirebase();

          expect(sl<AddressesBloc>(), same(sl<AddressesBloc>()));
        },
      );

      test('should resolve ReadLocation and OpenLocationSettings', () async {
        configureDependencies();
        await sl.allReady();

        expect(sl<ReadLocation>(), isA<ReadLocation>());
        expect(sl<OpenLocationSettings>(), isA<OpenLocationSettings>());
      });

      test(
        'should return the same LocationRepository when resolved twice',
        () async {
          configureDependencies();
          await sl.allReady();

          expect(sl<LocationRepository>(), same(sl<LocationRepository>()));
        },
      );

      for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
        test(
          'should read the location as on ${platform.name} when the phone is '
          'one',
          () async {
            debugDefaultTargetPlatformOverride = platform;
            addTearDown(() => debugDefaultTargetPlatformOverride = null);
            configureDependencies();
            await sl.allReady();

            expect(sl<LocationDataSource>().platform, platform);
          },
        );
      }

      test('should return a new AddressFormBloc when resolved twice', () async {
        await configureWithFakeFirebase();

        final first = sl<AddressFormBloc>();
        final second = sl<AddressFormBloc>();
        addTearDown(first.close);
        addTearDown(second.close);

        expect(first, isNot(same(second)));
      });

      test('should return a new AreasBloc when resolved twice', () async {
        await configureWithFakeFirestore();

        final first = sl<AreasBloc>();
        final second = sl<AreasBloc>();
        addTearDown(first.close);
        addTearDown(second.close);

        expect(first, isNot(same(second)));
      });
    });

    group('menu', () {
      test('should resolve WatchMenu and StartMenuSync', () async {
        await configureWithFakeFirestore();

        expect(sl<WatchMenu>(), isA<WatchMenu>());
        expect(sl<StartMenuSync>(), isA<StartMenuSync>());
      });

      test(
        'should return the same MenuRepository when resolved twice',
        () async {
          await configureWithFakeFirestore();

          expect(sl<MenuRepository>(), same(sl<MenuRepository>()));
        },
      );

      test('should resolve the recent searches use cases', () async {
        configureDependencies();
        await sl.allReady();

        expect(sl<LoadRecentSearches>(), isA<LoadRecentSearches>());
        expect(sl<SaveRecentSearch>(), isA<SaveRecentSearch>());
        expect(sl<RemoveRecentSearch>(), isA<RemoveRecentSearch>());
        expect(sl<ClearRecentSearches>(), isA<ClearRecentSearches>());
      });

      test(
        'should return the same RecentSearchesRepository when resolved twice',
        () async {
          configureDependencies();
          await sl.allReady();

          expect(
            sl<RecentSearchesRepository>(),
            same(sl<RecentSearchesRepository>()),
          );
        },
      );

      test('should return a new SearchBloc when resolved twice', () async {
        await configureWithFakeFirestore();

        final first = sl<SearchBloc>();
        final second = sl<SearchBloc>();
        addTearDown(first.close);
        addTearDown(second.close);

        expect(first, isNot(same(second)));
      });
    });

    group('cart', () {
      test('should resolve the cart use cases', () async {
        configureDependencies();
        await sl.allReady();

        expect(sl<LoadCart>(), isA<LoadCart>());
        expect(sl<AddToCart>(), isA<AddToCart>());
        expect(sl<ChangeLineQty>(), isA<ChangeLineQty>());
        expect(sl<SetPromoCode>(), isA<SetPromoCode>());
        expect(sl<ReplaceLine>(), isA<ReplaceLine>());
        expect(sl<AcceptLinePrices>(), isA<AcceptLinePrices>());
        expect(sl<ClearCart>(), isA<ClearCart>());
        expect(sl<RestoreCart>(), isA<RestoreCart>());
        expect(sl<EmptyCart>(), isA<EmptyCart>());
        expect(sl<ReturnLines>(), isA<ReturnLines>());
      });

      test('should return the same CartBloc when resolved twice', () async {
        configureDependencies();
        await sl.allReady();

        expect(sl<CartBloc>(), same(sl<CartBloc>()));
      });

      test('should resolve the pricing use cases', () async {
        await configureWithFakeFunctions();

        expect(sl<PreviewCart>(), isA<PreviewCart>());
        expect(sl<LoadLastBill>(), isA<LoadLastBill>());
        expect(sl<LoadBillRules>(), isA<LoadBillRules>());
      });

      test(
        'should return the same CartPricingRepository when resolved twice',
        () async {
          await configureWithFakeFunctions();

          expect(
            sl<CartPricingRepository>(),
            same(sl<CartPricingRepository>()),
          );
        },
      );

      test('should return the same CartPageBloc when resolved twice', () async {
        await configureWithFakeFunctions();

        expect(sl<CartPageBloc>(), same(sl<CartPageBloc>()));
      });

      test('should return a new CartMenuBloc when resolved twice', () async {
        await configureWithFakeFirestore();

        final first = sl<CartMenuBloc>();
        final second = sl<CartMenuBloc>();
        addTearDown(first.close);
        addTearDown(second.close);

        expect(first, isNot(same(second)));
      });
    });

    group('favorites', () {
      test('should resolve WatchIsFavorite and SetFavorite', () async {
        await configureWithFakeFirestore();

        expect(sl<WatchIsFavorite>(), isA<WatchIsFavorite>());
        expect(sl<SetFavorite>(), isA<SetFavorite>());
      });

      test(
        'should return the same FavoritesRepository when resolved twice',
        () async {
          await configureWithFakeFirestore();

          expect(sl<FavoritesRepository>(), same(sl<FavoritesRepository>()));
        },
      );
    });

    group('offers', () {
      test('should resolve WatchPromoCodes and StartPromoCodesSync', () async {
        await configureWithFakeFirestore();

        expect(sl<WatchPromoCodes>(), isA<WatchPromoCodes>());
        expect(sl<StartPromoCodesSync>(), isA<StartPromoCodesSync>());
      });

      test(
        'should return the same PromoCodesRepository when resolved twice',
        () async {
          await configureWithFakeFirestore();

          expect(sl<PromoCodesRepository>(), same(sl<PromoCodesRepository>()));
        },
      );

      test('should return a new OffersBloc when resolved twice', () async {
        await configureWithFakeFirestore();

        final first = sl<OffersBloc>();
        final second = sl<OffersBloc>();
        addTearDown(first.close);
        addTearDown(second.close);

        expect(first, isNot(same(second)));
      });
    });

    group('auth', () {
      test('should resolve GetAccountPhone', () async {
        await configureWithFakeFirebase();

        expect(sl<GetAccountPhone>(), isA<GetAccountPhone>());
      });
    });

    group('orders', () {
      test('should resolve WatchOrder', () async {
        await configureWithFakeFirestore();

        expect(sl<WatchOrder>(), isA<WatchOrder>());
      });

      test('should resolve StartReceiptUpload', () async {
        await configureWithFakeFunctions();

        expect(sl<StartReceiptUpload>(), isA<StartReceiptUpload>());
      });

      test('should resolve SubmitReceipt', () async {
        await configureWithFakeFunctions();

        expect(sl<SubmitReceipt>(), isA<SubmitReceipt>());
      });

      test('should resolve ChangePayment', () async {
        await configureWithFakeFunctions();

        expect(sl<ChangePayment>(), isA<ChangePayment>());
      });

      test('should resolve CancelWaitingOrder', () async {
        await configureWithFakeFunctions();

        expect(sl<CancelWaitingOrder>(), isA<CancelWaitingOrder>());
      });

      test(
        'should return the same OrdersRepository when resolved twice',
        () async {
          await configureWithFakeFirestore();

          expect(sl<OrdersRepository>(), same(sl<OrdersRepository>()));
        },
      );

      test(
        'should return the same TransferRepository when resolved twice',
        () async {
          await configureWithFakeFunctions();

          expect(sl<TransferRepository>(), same(sl<TransferRepository>()));
        },
      );

      test('should resolve the kept transfer and receipt use cases', () async {
        await configureWithFakeTransfer();

        expect(sl<LoadKeptTransfer>(), isA<LoadKeptTransfer>());
        expect(sl<SaveKeptTransfer>(), isA<SaveKeptTransfer>());
        expect(sl<ForgetKeptTransfer>(), isA<ForgetKeptTransfer>());
        expect(sl<PickReceipt>(), isA<PickReceipt>());
        expect(sl<RecoverReceipt>(), isA<RecoverReceipt>());
        expect(sl<UploadReceipt>(), isA<UploadReceipt>());
      });

      test(
        'should return the same WaitingTransferBloc when resolved twice',
        () async {
          await configureWithFakeTransfer();

          final bloc = sl<WaitingTransferBloc>();
          addTearDown(bloc.close);

          expect(sl<WaitingTransferBloc>(), same(bloc));
        },
      );

      test(
        'should return a new TransferActionBloc when resolved twice',
        () async {
          await configureWithFakeFunctions();

          final first = sl<TransferActionBloc>();
          final second = sl<TransferActionBloc>();
          addTearDown(first.close);
          addTearDown(second.close);

          expect(first, isNot(same(second)));
        },
      );

      test('should return a new OrderPlacedBloc when resolved twice', () async {
        await configureWithFakeFirestore();

        final first = sl<OrderPlacedBloc>();
        final second = sl<OrderPlacedBloc>();
        addTearDown(first.close);
        addTearDown(second.close);

        expect(first, isNot(same(second)));
      });
    });

    group('notifications', () {
      // FirebaseMessaging needs a Firebase app.
      setUpAll(() async {
        setupFirebaseCoreMocks();
        await Firebase.initializeApp();
      });

      test('should return a new PushPromptBloc when resolved twice', () async {
        configureDependencies();
        await sl.allReady();

        final first = sl<PushPromptBloc>();
        final second = sl<PushPromptBloc>();
        addTearDown(first.close);
        addTearDown(second.close);

        expect(first, isNot(same(second)));
      });

      test(
        'should return the same PushPromptRepository when resolved twice',
        () async {
          configureDependencies();
          await sl.allReady();

          expect(sl<PushPromptRepository>(), same(sl<PushPromptRepository>()));
        },
      );

      test('should return the same NotificationPermissionRepository when '
          'resolved twice', () async {
        configureDependencies();
        await sl.allReady();

        expect(
          sl<NotificationPermissionRepository>(),
          same(sl<NotificationPermissionRepository>()),
        );
      });

      test(
        'should call nothing on the phone when the bloc is created',
        () async {
          final calls = <String>[];
          const channel = MethodChannel(
            'plugins.flutter.io/firebase_messaging',
          );
          final messenger =
              TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
                ..setMockMethodCallHandler(channel, (call) async {
                  calls.add(call.method);
                  return null;
                });
          addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
          configureDependencies();
          await sl.allReady();

          final bloc = sl<PushPromptBloc>();
          addTearDown(bloc.close);
          await pumpEventQueue();

          expect(calls, isEmpty);
        },
      );

      for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
        test('should read the permission as on ${platform.name} when the phone '
            'is one', () async {
          debugDefaultTargetPlatformOverride = platform;
          addTearDown(() => debugDefaultTargetPlatformOverride = null);
          configureDependencies();
          await sl.allReady();

          expect(sl<NotificationPermissionDataSource>().platform, platform);
        });
      }
    });

    group('checkout', () {
      test('should resolve GetCheckoutOptions', () async {
        await configureWithFakeFirebase();

        expect(sl<GetCheckoutOptions>(), isA<GetCheckoutOptions>());
      });

      test('should resolve OrderIdFor', () async {
        await configureWithFakeFirebase();

        expect(sl<OrderIdFor>(), isA<OrderIdFor>());
      });

      test('should resolve PlaceOrder', () async {
        await configureWithFakeFirebase();

        expect(sl<PlaceOrder>(), isA<PlaceOrder>());
      });

      test('should resolve CheckSentOrder', () async {
        await configureWithFakeFirestore();

        expect(sl<CheckSentOrder>(), isA<CheckSentOrder>());
      });

      test('should resolve ForgetSentOrder', () async {
        configureDependencies();
        await sl.allReady();

        expect(sl<ForgetSentOrder>(), isA<ForgetSentOrder>());
      });

      test(
        'should return the same CheckoutRepository when resolved twice',
        () async {
          await configureWithFakeFirebase();

          expect(sl<CheckoutRepository>(), same(sl<CheckoutRepository>()));
        },
      );

      test(
        'should return the same SentOrderRepository when resolved twice',
        () async {
          configureDependencies();
          await sl.allReady();

          expect(sl<SentOrderRepository>(), same(sl<SentOrderRepository>()));
        },
      );

      test(
        'should return the same OrderSendBloc when resolved twice',
        () async {
          await configureWithFakeFirebase();

          final first = sl<OrderSendBloc>();
          addTearDown(first.close);

          expect(first, same(sl<OrderSendBloc>()));
        },
      );

      test('should return a new CheckoutBloc when resolved twice', () async {
        await configureWithFakeFirebase();

        final first = sl<CheckoutBloc>();
        final second = sl<CheckoutBloc>();
        addTearDown(() async {
          await first.close();
          await second.close();
        });

        expect(first, isNot(same(second)));
      });
    });

    group('home', () {
      test('should resolve WatchBanners and StartBannersSync', () async {
        await configureWithFakeFirestore();

        expect(sl<WatchBanners>(), isA<WatchBanners>());
        expect(sl<StartBannersSync>(), isA<StartBannersSync>());
      });

      test(
        'should return the same BannersRepository when resolved twice',
        () async {
          await configureWithFakeFirestore();

          expect(sl<BannersRepository>(), same(sl<BannersRepository>()));
        },
      );

      test('should return a new HomeBloc when resolved twice', () async {
        await configureWithFakeFirestore();

        final first = sl<HomeBloc>();
        final second = sl<HomeBloc>();
        addTearDown(first.close);
        addTearDown(second.close);

        expect(first, isNot(same(second)));
      });
    });
  });
}

class _MockFirestoreProvider extends Mock implements FirestoreProvider {}

class _MockFunctionsProvider extends Mock implements FunctionsProvider {}

class _MockStorageProvider extends Mock implements StorageProvider {}
