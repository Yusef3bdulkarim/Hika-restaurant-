import '../../features/cart/domain/entities/cart_line.dart';

/// The `extra` of [AppRoutes.meal] to edit a cart line: the line, and the id of
/// its sold-out item when the page opens on that part, null for none.
typedef MealEdit = ({MealLine line, String? outItemId});

/// Route paths and names. Navigate by name: `context.goNamed(AppRoutes.homeName)`.
abstract final class AppRoutes {
  static const home = '/';
  static const homeName = 'home';

  static const menu = '/menu';
  static const menuName = 'menu';

  static const cart = '/cart';
  static const cartName = 'cart';

  static const orders = '/orders';
  static const ordersName = 'orders';

  static const account = '/account';
  static const accountName = 'account';

  // Gates (04 — splash / welcome / force-update / maintenance).
  static const splash = '/splash';
  static const splashName = 'splash';

  static const welcome = '/welcome';
  static const welcomeName = 'welcome';

  static const forceUpdate = '/force-update';
  static const forceUpdateName = 'forceUpdate';

  static const maintenance = '/maintenance';
  static const maintenanceName = 'maintenance';

  /// Sign-in screen, opened with `push`. Optional `?reason=` picks the
  /// subtitle (`AuthReason`). Pops `true` after a sign-in, else `false`.
  static const auth = '/auth';
  static const authName = 'auth';

  /// Phone step for a signed-in user without a profile. Pops `true` after a
  /// save, `false` after a sign-out; goes home when no route is below.
  static const phone = '/phone';
  static const phoneName = 'phone';

  /// Item details, opened with `push` over the shell (no bottom nav).
  /// `:id` is the menu item id. `extra` is the cart [ItemLine] to edit;
  /// without it the page adds a new line.
  static const item = '/item/:id';
  static const itemName = 'item';

  /// Meal details, opened with `push` over the shell (no bottom nav).
  /// `:id` is the meal id. `extra` is the [MealEdit] of the cart line to edit;
  /// without it the page adds a new line.
  static const meal = '/meal/:id';
  static const mealName = 'meal';

  /// Search, opened with `push` over the shell (no bottom nav).
  static const search = '/search';
  static const searchName = 'search';

  /// Offers, opened with `push` over the shell (no bottom nav).
  static const offers = '/offers';
  static const offersName = 'offers';

  /// Checkout, opened with `push` over the shell (no bottom nav). Optional
  /// `?method=pickup` ([checkoutPickup]): the order is taken from the branch.
  /// With nobody signed in, or an empty cart, it goes home.
  static const checkout = '/checkout';
  static const checkoutName = 'checkout';
  static const checkoutPickup = {'method': 'pickup'};

  /// The transfer of the order `:id` that waits for it (page 18), over the
  /// shell (no bottom nav). It takes the place of [checkout], or is opened
  /// with `push` from Home and the shell. Back opens its sheet while the
  /// order waits; its «العودة إلى الرئيسية» goes home, never to [checkout].
  static const transfer = '/transfer/:id';
  static const transferName = 'transfer';

  /// The confirmation of a placed order, over the shell (no bottom nav).
  /// `:id` is the order id. `extra` is the order number when it is known.
  /// It takes the place of [checkout]; back goes home, never to [checkout].
  /// Optional `?after=transfer` ([orderPlacedAfterTransfer]): it takes the
  /// place of [transfer], and an order that still waits for its receipt
  /// opens [transfer] in its place.
  static const orderPlaced = '/order-placed/:id';
  static const orderPlacedName = 'orderPlaced';
  static const orderPlacedAfterTransfer = {'after': 'transfer'};

  /// Tracking of the order `:id`, opened with `push`. Temporary until the
  /// tracking page (E8, breakdown A22).
  static const track = '/track/:id';
  static const trackName = 'track';

  /// Address form, opened with `push` over the shell (no bottom nav). `extra` is
  /// the `Address` to edit; without it the form adds a new one. The caller asks
  /// for the account first: with nobody signed in it goes home. Pops `true`
  /// after a save.
  static const address = '/address';
  static const addressName = 'address';

  /// Saved addresses, opened with `push` over the shell (no bottom nav). The
  /// caller asks for the account first: with nobody signed in it goes home.
  static const addresses = '/addresses';
  static const addressesName = 'addresses';

  /// Dev flavor only.
  static const devGallery = '/dev/gallery';
  static const devGalleryName = 'devGallery';
}
