// go = shell tab switch (context.go / context.goNamed)
// push = detail pages opened on top of a tab (context.push — back button works)
// goNamed = preferred for named shell-level destinations

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/address/domain/entities/address.dart';
import '../../features/address/domain/entities/delivery_place.dart';
import '../../features/address/presentation/bloc/address_form_bloc.dart';
import '../../features/address/presentation/bloc/areas_bloc.dart';
import '../../features/address/presentation/bloc/delivery_place_bloc.dart';
import '../../features/address/presentation/pages/address_form_page.dart';
import '../../features/address/presentation/pages/addresses_page.dart';
import '../../features/app_config/presentation/bloc/splash_bloc.dart';
import '../../features/app_config/presentation/bloc/welcome_bloc.dart';
import '../../features/app_config/presentation/pages/force_update_page.dart';
import '../../features/app_config/presentation/pages/maintenance_page.dart';
import '../../features/app_config/presentation/pages/splash_page.dart';
import '../../features/app_config/presentation/pages/welcome_page.dart';
import '../../features/auth/domain/entities/auth_reason.dart';
import '../../features/auth/domain/usecases/get_account_phone.dart';
import '../../features/auth/presentation/account_gate.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/bloc/phone_bloc.dart';
import '../../features/auth/presentation/bloc/sign_in_bloc.dart';
import '../../features/auth/presentation/pages/auth_page.dart';
import '../../features/auth/presentation/pages/phone_page.dart';
import '../../features/cart/domain/entities/cart_line.dart';
import '../../features/cart/presentation/bloc/cart_bloc.dart';
import '../../features/cart/presentation/bloc/cart_menu_bloc.dart';
import '../../features/cart/presentation/bloc/cart_page_bloc.dart';
import '../../features/cart/presentation/pages/cart_page.dart';
import '../../features/checkout/domain/entities/checkout_draft.dart';
import '../../features/checkout/domain/usecases/get_checkout_options.dart';
import '../../features/checkout/presentation/bloc/checkout_bloc.dart';
import '../../features/checkout/presentation/pages/checkout_page.dart';
import '../../features/connectivity/presentation/bloc/connectivity_bloc.dart';
import '../../features/home/presentation/bloc/home_bloc.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/menu/presentation/bloc/item_details_bloc.dart';
import '../../features/menu/presentation/bloc/meal_details_bloc.dart';
import '../../features/menu/presentation/bloc/menu_bloc.dart';
import '../../features/menu/presentation/bloc/search_bloc.dart';
import '../../features/menu/presentation/pages/item_details_page.dart';
import '../../features/menu/presentation/pages/meal_details_page.dart';
import '../../features/menu/presentation/pages/menu_page.dart';
import '../../features/menu/presentation/pages/search_page.dart';
import '../../features/notifications/presentation/bloc/push_prompt_bloc.dart';
import '../../features/offers/presentation/bloc/offers_bloc.dart';
import '../../features/offers/presentation/pages/offers_page.dart';
import '../../features/orders/presentation/bloc/order_placed_bloc.dart';
import '../../features/orders/presentation/bloc/transfer_action_bloc.dart';
import '../../features/orders/presentation/pages/order_placed_page.dart';
import '../../features/orders/presentation/pages/transfer_page.dart';
import '../config/flavor.dart';
import '../dev/design_gallery/design_gallery_page.dart';
import '../di/injection.dart';
import '../l10n/generated/app_localizations.dart';
import '../launcher/url_launcher_service.dart';
import '../result/api_result.dart';
import 'account_tab_page.dart';
import 'app_routes.dart';
import 'fade_page.dart';
import 'not_found_page.dart';
import 'placeholder_tab_page.dart';
import 'shell_page.dart';

/// Called once by `App`, which owns and disposes the router.
/// [overrideInitialLocation] is for tests only: bypasses the splash screen.
GoRouter createRouter({
  required Flavor flavor,
  String? overrideInitialLocation,
}) {
  final isDev = flavor == Flavor.dev;
  return GoRouter(
    initialLocation: overrideInitialLocation ?? AppRoutes.splash,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        name: AppRoutes.splashName,
        pageBuilder: (context, state) => fadePage(
          state,
          BlocProvider(
            create: (_) => sl<SplashBloc>(),
            child: SplashPage(launcher: sl<UrlLauncherService>()),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.welcome,
        name: AppRoutes.welcomeName,
        pageBuilder: (context, state) => fadePage(
          state,
          BlocProvider(
            create: (_) => sl<WelcomeBloc>(),
            child: const WelcomePage(),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.forceUpdate,
        name: AppRoutes.forceUpdateName,
        pageBuilder: (context, state) => fadePage(
          state,
          ForceUpdatePage(launcher: sl<UrlLauncherService>()),
        ),
      ),
      GoRoute(
        path: AppRoutes.maintenance,
        name: AppRoutes.maintenanceName,
        pageBuilder: (context, state) => fadePage(
          state,
          MaintenancePage(launcher: sl<UrlLauncherService>()),
        ),
      ),
      GoRoute(
        path: AppRoutes.auth,
        name: AppRoutes.authName,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          fullscreenDialog: true,
          child: BlocProvider(
            create: (_) => sl<SignInBloc>(),
            child: AuthPage(
              reason: AuthReason.fromQuery(state.uri.queryParameters['reason']),
              launcher: sl<UrlLauncherService>(),
            ),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.phone,
        name: AppRoutes.phoneName,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          fullscreenDialog: true,
          child: BlocProvider(
            create: (_) => sl<PhoneBloc>(),
            child: const PhonePage(),
          ),
        ),
      ),
      // Top level, so a push from a tab covers the bottom nav.
      GoRoute(
        path: AppRoutes.item,
        name: AppRoutes.itemName,
        pageBuilder: (context, state) {
          final line = switch (state.extra) {
            final ItemLine line => line,
            _ => null,
          };
          return MaterialPage(
            key: state.pageKey,
            child: BlocProvider(
              create: (_) => sl<ItemDetailsBloc>()
                ..add(
                  ItemDetailsStarted(state.pathParameters['id']!, line: line),
                ),
              child: ItemDetailsPage(editing: line),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.meal,
        name: AppRoutes.mealName,
        pageBuilder: (context, state) {
          final edit = switch (state.extra) {
            final MealEdit edit => edit,
            _ => null,
          };
          return MaterialPage(
            key: state.pageKey,
            child: BlocProvider(
              create: (_) => sl<MealDetailsBloc>()
                ..add(
                  MealDetailsStarted(
                    state.pathParameters['id']!,
                    line: edit?.line,
                    outItemId: edit?.outItemId,
                  ),
                ),
              child: MealDetailsPage(editing: edit?.line),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.search,
        name: AppRoutes.searchName,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: BlocProvider(
            create: (_) => sl<SearchBloc>()..add(const SearchStarted()),
            child: const SearchPage(),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.offers,
        name: AppRoutes.offersName,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: BlocProvider(
            create: (_) => sl<OffersBloc>()..add(const OffersStarted()),
            child: const OffersPage(),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.checkout,
        name: AppRoutes.checkoutName,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: _CheckoutRoute(
            method:
                state.uri.queryParameters['method'] ==
                    AppRoutes.checkoutPickup['method']
                ? CheckoutMethod.pickup
                : CheckoutMethod.delivery,
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.transfer,
        name: AppRoutes.transferName,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: BlocProvider(
            create: (_) => sl<TransferActionBloc>(),
            child: _TransferRoute(orderId: state.pathParameters['id']!),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.orderPlaced,
        name: AppRoutes.orderPlacedName,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: _OrderPlacedRoute(
            orderId: state.pathParameters['id']!,
            number: switch (state.extra) {
              final int number => number,
              _ => null,
            },
            isAfterTransfer:
                state.uri.queryParameters['after'] ==
                AppRoutes.orderPlacedAfterTransfer['after'],
          ),
        ),
      ),
      // Temporary until the tracking page (E8, breakdown A22).
      GoRoute(
        path: AppRoutes.track,
        name: AppRoutes.trackName,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: PlaceholderTabPage(
            title: AppLocalizations.of(context).placedTrack,
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.address,
        name: AppRoutes.addressName,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          child: switch (state.extra) {
            final Address address => _AddressRoute(address: address),
            final AreaPlace place => _AddressRoute(areaId: place.areaId),
            _ => const _AddressRoute(),
          },
        ),
      ),
      GoRoute(
        path: AppRoutes.addresses,
        name: AppRoutes.addressesName,
        pageBuilder: (context, state) =>
            MaterialPage(key: state.pageKey, child: const _AddressesRoute()),
      ),
      StatefulShellRoute.indexedStack(
        pageBuilder: (context, state, shell) =>
            fadePage(state, ShellPage(shell: shell)),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                name: AppRoutes.homeName,
                builder: (context, state) => BlocProvider(
                  create: (_) => sl<HomeBloc>()..add(const HomeStarted()),
                  child: HomePage(
                    onOpenTransfer: (id) => context.pushNamed(
                      AppRoutes.transferName,
                      pathParameters: {'id': id},
                    ),
                  ),
                ),
                routes: [
                  // Placeholder detail route — real feature sub-routes added in E3+.
                  // Demonstrates the push pattern: context.push('/detail') shows back button.
                  // go_router 18 detects the app type with material_ui's
                  // MaterialApp, not flutter/material's, so a `builder` route
                  // gets a NoTransitionPage. A MaterialPage gets the theme
                  // page transition.
                  GoRoute(
                    path: 'detail',
                    pageBuilder: (context, state) => MaterialPage(
                      key: state.pageKey,
                      child: PlaceholderTabPage(
                        title: AppLocalizations.of(context).navHome,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              // Optional `?category=<id>` opens the menu at that category.
              GoRoute(
                path: AppRoutes.menu,
                name: AppRoutes.menuName,
                builder: (context, state) => BlocProvider(
                  create: (_) => sl<MenuBloc>()..add(const MenuStarted()),
                  child: MenuPage(
                    initialCategoryId: state.uri.queryParameters['category'],
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.cart,
                name: AppRoutes.cartName,
                builder: (context, state) => MultiBlocProvider(
                  providers: [
                    BlocProvider(
                      create: (_) =>
                          sl<CartMenuBloc>()..add(const CartMenuStarted()),
                    ),
                    BlocProvider(
                      create: (_) => sl<AreasBloc>()..add(const AreasStarted()),
                    ),
                  ],
                  child: CartPage(launcher: sl<UrlLauncherService>()),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.orders,
                name: AppRoutes.ordersName,
                builder: (context, state) => PlaceholderTabPage(
                  title: AppLocalizations.of(context).navOrders,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.account,
                name: AppRoutes.accountName,
                builder: (context, state) => const AccountTabPage(),
              ),
            ],
          ),
        ],
      ),
      if (isDev)
        GoRoute(
          path: AppRoutes.devGallery,
          name: AppRoutes.devGalleryName,
          builder: (context, state) => const DesignGalleryPage(),
        ),
    ],
    errorBuilder: (context, state) => const NotFoundPage(),
  );
}

/// The checkout on [method], for the account that is signed in as it opens
/// and the cart it has. With none, or an empty cart, it goes home (06 Q5).
/// The page starts on what the cart, the place and the connection say at
/// that moment (Q1), with its own menu for the names of the lines.
class _CheckoutRoute extends StatefulWidget {
  const _CheckoutRoute({required this.method});

  final CheckoutMethod method;

  @override
  State<_CheckoutRoute> createState() => _CheckoutRouteState();
}

class _CheckoutRouteState extends State<_CheckoutRoute> {
  /// Read once: the page follows the account that opened it after that.
  late final String? _uid;

  @override
  void initState() {
    super.initState();
    final uid = switch (context.read<AuthBloc>().state) {
      AuthSignedIn(:final user) => user.uid,
      AuthUnknown() || AuthGuest() || AuthNeedsPhone() => null,
    };
    _uid = context.read<CartBloc>().state.cart.isEmpty ? null : uid;
    if (_uid != null) return;
    // The router cannot change while it builds.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.goNamed(AppRoutes.homeName);
    });
  }

  @override
  Widget build(BuildContext context) {
    final uid = _uid;
    if (uid == null) return const Scaffold();
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => sl<CartMenuBloc>()..add(const CartMenuStarted()),
        ),
        BlocProvider(
          create: (context) {
            final place = context.read<DeliveryPlaceBloc>().state;
            return sl<CheckoutBloc>()..add(
              CheckoutStarted(
                uid: uid,
                place: place.place,
                area: liveAreaOf(place.area),
                method: widget.method,
                cartBill: cartBillViewOf(context.read<CartPageBloc>().state),
                online:
                    context.read<ConnectivityBloc>().state
                        is! ConnectivityOffline,
              ),
            );
          },
        ),
      ],
      child: CheckoutPage(
        uid: uid,
        launcher: sl<UrlLauncherService>(),
        // In place of the checkout: back from it never comes here (Z29).
        onPlaced: (id, number) => context.pushReplacementNamed(
          AppRoutes.orderPlacedName,
          pathParameters: {'id': id},
          extra: number,
        ),
        onPhoneStep: () => openPhoneStep(context),
        // In place of the checkout too: its way home never comes here (X26).
        transfer: (
          onTransfer: (id) => context.pushReplacementNamed(
            AppRoutes.transferName,
            pathParameters: {'id': id},
          ),
          newTransferAction: () => sl<TransferActionBloc>(),
        ),
      ),
    );
  }
}

/// The confirmation of the order [orderId], read once, with its [number]
/// when it is known. «العودة إلى الرئيسية» and back go home (Z29).
///
/// [isAfterTransfer]: it took the place of the transfer page, so an order
/// that still waits for its receipt opens the transfer page in its place
/// (X23). The cash way of the checkout and of the shell has none.
class _OrderPlacedRoute extends StatelessWidget {
  const _OrderPlacedRoute({
    required this.orderId,
    required this.number,
    required this.isAfterTransfer,
  });

  final String orderId;
  final int? number;
  final bool isAfterTransfer;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) =>
              sl<OrderPlacedBloc>()..add(OrderPlacedStarted(orderId)),
        ),
        BlocProvider(create: (_) => sl<PushPromptBloc>()),
      ],
      child: OrderPlacedPage(
        number: number,
        launcher: sl<UrlLauncherService>(),
        onTrack: () => context.pushNamed(
          AppRoutes.trackName,
          pathParameters: {'id': orderId},
        ),
        onHome: () => context.goNamed(AppRoutes.homeName),
        onStillWaiting: isAfterTransfer
            ? (id) => context.pushReplacementNamed(
                AppRoutes.transferName,
                pathParameters: {'id': id},
              )
            : null,
      ),
    );
  }
}

/// The transfer page of the order [orderId] (page 18), with the account
/// phone read once as it opens: «استخدام رقمي» shows once it is known (X21).
/// Sent, or cash now → the confirmation in its place, which never comes back
/// here (X23, X25). Home and the cart are gone to, never popped to: the
/// checkout under it is never shown again (X26).
class _TransferRoute extends StatefulWidget {
  const _TransferRoute({required this.orderId});

  final String orderId;

  @override
  State<_TransferRoute> createState() => _TransferRouteState();
}

class _TransferRouteState extends State<_TransferRoute> {
  /// Null until it is read, and when it could not be: no «استخدام رقمي».
  String? _accountPhone;

  @override
  void initState() {
    super.initState();
    final uid = switch (context.read<AuthBloc>().state) {
      AuthSignedIn(:final user) => user.uid,
      AuthUnknown() || AuthGuest() || AuthNeedsPhone() => null,
    };
    if (uid != null) unawaited(_readAccountPhone(uid));
  }

  Future<void> _readAccountPhone(String uid) async {
    final result = await sl<GetAccountPhone>()(uid);
    if (!mounted) return;
    switch (result) {
      case ApiSuccess(:final data):
        setState(() => _accountPhone = data);
      // The field is typed by hand.
      case ApiFailure():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return TransferPage(
      orderId: widget.orderId,
      accountPhone: _accountPhone,
      launcher: sl<UrlLauncherService>(),
      getOptions: sl<GetCheckoutOptions>(),
      onSettled: (id) => context.pushReplacementNamed(
        AppRoutes.orderPlacedName,
        pathParameters: {'id': id},
        queryParameters: AppRoutes.orderPlacedAfterTransfer,
      ),
      onHome: () => context.goNamed(AppRoutes.homeName),
      onCart: () => context.goNamed(AppRoutes.cartName),
    );
  }
}

/// The form on [address], or on a new one that starts on [areaId], for the
/// account that is signed in as it opens. With none it goes home.
class _AddressRoute extends StatefulWidget {
  const _AddressRoute({this.address, this.areaId});

  final Address? address;
  final String? areaId;

  @override
  State<_AddressRoute> createState() => _AddressRouteState();
}

class _AddressRouteState extends State<_AddressRoute> {
  /// Read once: the account can change while the form is open, and the form
  /// stays the one of the account that opened it.
  late final String? _uid;

  @override
  void initState() {
    super.initState();
    _uid = switch (context.read<AuthBloc>().state) {
      AuthSignedIn(:final user) => user.uid,
      AuthUnknown() || AuthGuest() || AuthNeedsPhone() => null,
    };
    if (_uid != null) return;
    // The router cannot change while it builds.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.goNamed(AppRoutes.homeName);
    });
  }

  @override
  Widget build(BuildContext context) {
    final uid = _uid;
    if (uid == null) return const Scaffold();
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => sl<AddressFormBloc>()
            ..add(
              AddressFormStarted(
                uid: uid,
                address: widget.address,
                areaId: widget.areaId,
              ),
            ),
        ),
        BlocProvider(create: (_) => sl<AreasBloc>()..add(const AreasStarted())),
      ],
      child: AddressFormPage(uid: uid, launcher: sl<UrlLauncherService>()),
    );
  }
}

/// The saved addresses, when an account is signed in as it opens. With none it
/// goes home.
class _AddressesRoute extends StatefulWidget {
  const _AddressesRoute();

  @override
  State<_AddressesRoute> createState() => _AddressesRouteState();
}

class _AddressesRouteState extends State<_AddressesRoute> {
  /// Read once: the page has its own view for a session that ends while it is
  /// open.
  late final bool _isSignedIn;

  @override
  void initState() {
    super.initState();
    _isSignedIn = context.read<AuthBloc>().state is AuthSignedIn;
    if (_isSignedIn) return;
    // The router cannot change while it builds.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.goNamed(AppRoutes.homeName);
    });
  }

  @override
  Widget build(BuildContext context) =>
      _isSignedIn ? const AddressesPage() : const Scaffold();
}
