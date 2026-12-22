import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/launcher/dial_phone.dart';
import '../../../../core/launcher/url_launcher_service.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/hika_system_bars.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_app_bar.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_link_button.dart';
import '../../../../core/widgets/hika_pressable.dart';
import '../../../../core/widgets/hika_snackbar.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../address/domain/entities/delivery_place.dart';
import '../../../address/presentation/area_picker.dart';
import '../../../address/presentation/bloc/addresses_bloc.dart';
import '../../../address/presentation/bloc/areas_bloc.dart';
import '../../../address/presentation/bloc/delivery_place_bloc.dart';
import '../../../address/presentation/widgets/place_sheet.dart';
import '../../../app_config/presentation/bloc/app_config_bloc.dart';
import '../../../auth/domain/entities/auth_reason.dart';
import '../../../auth/presentation/account_gate.dart';
import '../../../connectivity/presentation/bloc/connectivity_bloc.dart';
import '../../../menu/domain/entities/menu_item.dart';
import '../../../menu/presentation/open_menu_tile.dart';
import '../../domain/entities/cart.dart';
import '../../domain/entities/cart_bill.dart';
import '../../domain/entities/cart_line.dart';
import '../../domain/entities/cart_preview.dart';
import '../../domain/utils/line_edit.dart';
import '../bloc/cart_bloc.dart';
import '../bloc/cart_menu_bloc.dart';
import '../bloc/cart_page_bloc.dart';
import '../widgets/cart_area_closed_alert.dart';
import '../widgets/cart_balance_panel.dart';
import '../widgets/cart_bill_card.dart';
import '../widgets/cart_bill_skeleton.dart';
import '../widgets/cart_code_section.dart';
import '../widgets/cart_discounts_card.dart';
import '../widgets/cart_empty_view.dart';
import '../widgets/cart_footer.dart';
import '../widgets/cart_line_alert.dart';
import '../widgets/cart_line_row.dart';
import '../widgets/cart_line_sheet.dart';
import '../widgets/cart_place_row.dart';
import '../widgets/cart_price_alert.dart';
import '../widgets/cart_price_error.dart';
import '../widgets/cross_sell_row.dart';
import '../widgets/keep_below_in_place.dart';

/// The cart tab (design `M5-15-Cart`): the «السلة» header over the delivery
/// place, the lines, the extras, the discounts, the bill and the checkout
/// footer, or over the empty view.
///
/// The lines and the promo code come from the global [CartBloc]. The bill, the
/// line statuses, the answer for the code and the balance come from the
/// [CartPageBloc], photos, choice names and the extras from the [CartMenuBloc].
/// The place comes from the global [DeliveryPlaceBloc]. The global
/// [AddressesBloc] has the saved addresses to pick another one, and the
/// [AreasBloc] the areas. [launcher] calls the restaurant.
/// A stored cart that could not be read shows an error, never the empty view.
class CartPage extends StatelessWidget {
  const CartPage({required this.launcher, super.key});

  final UrlLauncherService launcher;

  @override
  Widget build(BuildContext context) {
    return _PageLife(
      launcher: launcher,
      // No app bar here, and Home leaves light icons behind it.
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: HikaSystemBars.onLight,
        child: Scaffold(
          body: SafeArea(
            bottom: false,
            child: BlocSelector<CartBloc, CartState, _CartView>(
              selector: (state) => switch (state) {
                CartState(loadFailed: true) => _CartView.loadFailed,
                CartState(:final cart) when cart.isEmpty => _CartView.empty,
                _ => _CartView.lines,
              },
              builder: (context, view) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _CartHeader(canClear: view == _CartView.lines),
                  Expanded(
                    child: switch (view) {
                      _CartView.loadFailed => ErrorFullScreen(
                        title: AppLocalizations.of(context).cartLoadFailed,
                        message: AppLocalizations.of(context)
                            .cartLoadFailedMessage,
                        onRetry: () =>
                            context.read<CartBloc>().add(const CartReloaded()),
                      ),
                      _CartView.empty => const _EmptyCart(),
                      _CartView.lines => const _CartContent(),
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum _CartView { loadFailed, empty, lines }

/// Not known yet counts as online: the call itself will tell.
bool _isOnline(ConnectivityState state) => state is! ConnectivityOffline;

/// Tells the [CartPageBloc] when the page is the visible one and when the
/// connection changes, and answers its checkout outcomes. While the page is
/// hidden (another tab, or a page over it) the outcomes are ignored. Leaving
/// the page accepts the new prices and drops a refused promo code. The cart
/// changes come from the shell, which sees them from every page.
///
/// It opens the sheets of the page, and says a changed delivery fee once the
/// customer can see it: not while the page is hidden or under a sheet.
///
/// It also asks the [CartMenuBloc] for the extras, once each time the page opens
/// with lines or an empty cart gets lines on it, so they stay the same while
/// the customer adds them.
class _PageLife extends StatefulWidget {
  const _PageLife({required this.launcher, required this.child});

  final UrlLauncherService launcher;
  final Widget child;

  static _PageLifeState of(BuildContext context) =>
      context.findAncestorStateOfType<_PageLifeState>()!;

  @override
  State<_PageLife> createState() => _PageLifeState();
}

class _PageLifeState extends State<_PageLife> {
  // Kept: `dispose` cannot read them from the context.
  late final CartBloc _cartBloc;
  late final CartPageBloc _pageBloc;
  bool _visible = false;

  /// A sheet of the page is open. The page still counts as visible.
  bool _underSheet = false;

  /// From the tap until the last sheet or page of [pickPlace] closes, so a
  /// double tap opens one.
  bool _isPicking = false;

  /// The checkout is open over the page, so two taps in one frame open one.
  bool _isCheckingOut = false;

  @override
  void initState() {
    super.initState();
    _cartBloc = context.read<CartBloc>();
    _pageBloc = context.read<CartPageBloc>();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible == _visible) return;
    _visible = visible;
    if (visible) {
      // A `go` that takes the form or the checkout away leaves its push
      // waiting for ever.
      _isPicking = false;
      _isCheckingOut = false;
      _open();
    } else {
      _leave();
    }
  }

  @override
  void dispose() {
    if (_visible) _leave();
    super.dispose();
  }

  void _open() {
    final CartState(:uid, :cart) = _cartBloc.state;
    final online = _isOnline(context.read<ConnectivityBloc>().state);
    _pageBloc.add(CartPageOpened(uid: uid, cart: cart, online: online));
    if (!cart.isEmpty) _requestCrossSell(cart);
    // A bill kept from the last visit emits nothing: a fee that changed while
    // the page was hidden is said once the page is on the screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _tellFeeChange();
    });
  }

  void _requestCrossSell(Cart cart) =>
      context.read<CartMenuBloc>().add(CartCrossSellRequested(cart));

  /// The customer leaves after seeing the new prices and why a code is refused.
  void _leave() {
    _acceptPrices();
    _dropRefusedCode();
  }

  void _acceptPrices() {
    final prices = _changedPrices(
      _cartBloc.state.cart.lines,
      _pageBloc.state.statuses,
    );
    if (prices.isNotEmpty) _cartBloc.add(CartPricesAccepted(prices));
  }

  void _dropRefusedCode() {
    switch (_pageBloc.state.codeOf(_cartBloc.state.cart)) {
      case CodeNotFound() || CodeExpired() || CodeUsed():
        _cartBloc.add(const CartPromoCodeSet(null));
      case CodeApplied() || CodeBelowMin() || null:
        break;
    }
  }

  void _onAccountChanged(BuildContext context, CartState state) {
    if (_visible) _open();
  }

  void _onCartFilled(BuildContext context, CartState state) {
    if (_visible) _requestCrossSell(state.cart);
  }

  /// Also while hidden, so a cart left offline gets its bill.
  void _onConnectionChanged(BuildContext context, ConnectivityState state) =>
      _pageBloc.add(CartPageOnlineChanged(online: _isOnline(state)));

  void _onCheckoutOutcome(BuildContext context, CartPageState state) {
    if (!_visible) return;
    switch (state.outcome?.result) {
      case CheckoutResult.open:
        unawaited(_openCheckout());
      case CheckoutResult.offline:
        final l10n = AppLocalizations.of(context);
        showHikaSnackbar(
          context,
          l10n.offlineTitle,
          actionLabel: l10n.retry,
          onAction: _retryCheckout,
        );
      case null:
        break;
    }
  }

  void _retryCheckout() {
    // The snackbar stays for a moment after the page is left.
    if (mounted && _visible) _pageBloc.add(const CartCheckoutTapped());
  }

  /// Opens the checkout once: two taps answered in the same frame, before the
  /// page could cover the button, open one page.
  Future<void> _openCheckout({Map<String, String> query = const {}}) async {
    if (_isCheckingOut) return;
    _isCheckingOut = true;
    try {
      await context.pushNamed(AppRoutes.checkoutName, queryParameters: query);
    } finally {
      _isCheckingOut = false;
    }
  }

  /// Waits for the pricing to end, as its answer can be another fee, and for a
  /// full bill, so the bill on the screen says the same fee. A change that came
  /// while the page was hidden is said when it opens, on the kept bill or on
  /// the one that the opening prices.
  void _tellFeeChange() {
    final CartPageState(:pricing, :bill, :feeChange) = _pageBloc.state;
    if (feeChange == null ||
        pricing == CartPricing.pricing ||
        bill is! FullBill ||
        !_visible ||
        _underSheet) {
      return;
    }
    // The shell just said that the place picked with this fee is not saved. This
    // snackbar would replace it, and the bill shows the fee anyway.
    if (context.read<DeliveryPlaceBloc>().state.notice == null) {
      final l10n = AppLocalizations.of(context);
      showHikaSnackbar(context, l10n.cartFeeChanged(l10n.money(feeChange.to)));
    }
    _pageBloc.add(const CartFeeChangeSeen());
  }

  /// Runs [open], which shows a sheet and ends when it is closed.
  Future<T> _openSheet<T>(Future<T> Function() open) async {
    _underSheet = true;
    final result = await open();
    _underSheet = false;
    return result;
  }

  /// Opens the details sheet of [line]. Returns true for «تعديل».
  Future<bool> openDetails(CartLine line) async {
    final edit = await _openSheet(() => showCartLineSheet(context, line));
    if (mounted) _tellFeeChange();
    return edit;
  }

  /// Opens the saved addresses, then does what the customer chose there. With
  /// none in the list now, the areas open at once.
  Future<void> pickPlace() async {
    if (_isPicking) return;
    _isPicking = true;
    try {
      if (context.read<AddressesBloc>().state.addresses.isEmpty) {
        await _pickArea();
        return;
      }
      final result = await _openSheet(() => showPlaceSheet(context));
      if (!mounted) return;
      switch (result) {
        case PlaceAddressPicked(:final place):
          _chooseAddress(place);
        case PlaceAddNew():
          await _addAddress();
        case PlaceAreaOnly():
          await _pickArea();
        case null:
          _tellFeeChange();
      }
    } finally {
      _isPicking = false;
    }
  }

  void _chooseAddress(AddressPlace place) {
    final placeBloc = context.read<DeliveryPlaceBloc>();
    final isSameArea = place.areaId == placeBloc.state.place.areaId;
    // It can leave the list, or the account change, just before the tap.
    final isSaved = context.read<AddressesBloc>().state.addresses.any(
      (saved) => saved.address.id == place.addressId,
    );
    if (isSaved) placeBloc.add(DeliveryPlaceChosen(place));
    // The bill of another area tells its fee.
    if (isSameArea || !isSaved) _tellFeeChange();
  }

  /// Opens the form, which chooses the address it saves.
  Future<void> _addAddress() async {
    if (await requireAccount(context, AuthReason.general) && mounted) {
      await context.push(AppRoutes.address);
    }
    // A form closed while it still moved in never hid the page.
    if (mounted) _tellFeeChange();
  }

  /// Opens the areas, then does what the customer chose there. The current area
  /// changes nothing, so an address in it stays the place.
  Future<void> _pickArea() async {
    final placeBloc = context.read<DeliveryPlaceBloc>();
    final phone = switch (context.read<AppConfigBloc>().state) {
      AppConfigLoaded(:final config) => config.restaurantPhone,
      _ => null,
    };
    final result = await _openSheet(
      () => showAreaPicker(
        context,
        bloc: context.read<AreasBloc>(),
        currentAreaId: placeBloc.state.place.areaId,
        restaurantPhone: phone,
      ),
    );
    if (!mounted) return;
    switch (result) {
      case AreaPicked(:final areaId)
          when areaId != placeBloc.state.place.areaId:
        // The bill of the new area tells its fee.
        placeBloc.add(DeliveryPlaceChosen(AreaPlace(areaId)));
      case AreaPicked() || null:
        _tellFeeChange();
      case AreaCallChosen():
        // Only offered with a phone.
        if (phone != null) await dialPhone(context, widget.launcher, phone);
      case AreaPickupChosen():
        unawaited(_openCheckout(query: AppRoutes.checkoutPickup));
    }
  }

  @override
  Widget build(BuildContext context) => MultiBlocListener(
    listeners: [
      BlocListener<CartBloc, CartState>(
        listenWhen: (prev, curr) => prev.uid != curr.uid,
        listener: _onAccountChanged,
      ),
      BlocListener<CartBloc, CartState>(
        // With another account, the page opens again and asks by itself.
        listenWhen: (prev, curr) =>
            prev.uid == curr.uid && prev.cart.isEmpty && !curr.cart.isEmpty,
        listener: _onCartFilled,
      ),
      BlocListener<ConnectivityBloc, ConnectivityState>(
        listenWhen: (prev, curr) => _isOnline(prev) != _isOnline(curr),
        listener: _onConnectionChanged,
      ),
      BlocListener<CartPageBloc, CartPageState>(
        listenWhen: (prev, curr) => prev.outcome != curr.outcome,
        listener: _onCheckoutOutcome,
      ),
      BlocListener<CartPageBloc, CartPageState>(
        listenWhen: (prev, curr) =>
            prev.feeChange != curr.feeChange || prev.pricing != curr.pricing,
        listener: (_, _) => _tellFeeChange(),
      ),
    ],
    child: widget.child,
  );
}

/// Line key → the new unit price, for each line still at the old one.
Map<String, int> _changedPrices(
  List<CartLine> lines,
  Map<String, LineStatus> statuses,
) => {
  for (final line in lines)
    if (statuses[line.key]
        case LinePriceChanged(:final unitPrice, :final oldUnitPrice)
        when oldUnitPrice == line.unitPrice)
      line.key: unitPrice,
};

class _CartHeader extends StatelessWidget {
  const _CartHeader({required this.canClear});

  final bool canClear;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SizedBox(
      height: HikaAppBar.height,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: HikaSpacing.screenMargin,
          end: HikaSpacing.xs,
        ),
        child: Row(
          spacing: HikaSpacing.xs,
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  l10n.navCart,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textStyles.h1.copyWith(
                    color: context.colors.textPrimary,
                  ),
                ),
              ),
            ),
            if (canClear)
              HikaLinkButton(
                label: l10n.cartClear,
                onPressed: () =>
                    context.read<CartBloc>().add(const CartCleared()),
              ),
          ],
        ),
      ),
    );
  }
}

void _openItem(BuildContext context, MenuItem item) => unawaited(
  context.pushNamed(AppRoutes.itemName, pathParameters: {'id': item.id}),
);

class _EmptyCart extends StatelessWidget {
  const _EmptyCart();

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<CartMenuBloc, CartMenuState>(
        builder: (context, state) => CartEmptyView(
          bestSellers: state.bestSellers,
          // A code can come before the menu: the card stays alone until then.
          offer: state.menu == null ? null : state.offer,
          tiles: state.tiles,
          now: DateTime.now(),
          onBrowseMenu: () => context.goNamed(AppRoutes.menuName),
          onOpenItem: (item) => _openItem(context, item),
          onOpenOffers: () =>
              unawaited(context.pushNamed(AppRoutes.offersName)),
          onOpenTile: (tile) => openMenuTile(context, tile),
        ),
      );
}

/// The scroll with the alerts, the delivery place, the lines, the extras, the
/// discounts and the bill, over the footer. The footer is hidden while the
/// promo code field has the focus: with the keyboard open, little would be left
/// of the page.
class _CartContent extends StatefulWidget {
  const _CartContent();

  @override
  State<_CartContent> createState() => _CartContentState();
}

class _CartContentState extends State<_CartContent>
    with WidgetsBindingObserver {
  final _codeFocused = ValueNotifier(false);

  /// How much of the screen the keyboard covered last.
  double _keyboardInset = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  /// Another tab hides the page but leaves the focus and the keyboard on it.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!TickerMode.valuesOf(context).enabled) _unfocusCode();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _codeFocused.dispose();
    super.dispose();
  }

  /// Closing the keyboard with the back button of Android leaves the focus on
  /// the field, and the footer would not come back.
  @override
  void didChangeMetrics() {
    // Not from the MediaQuery: the scaffold of the shell takes the inset out.
    final inset = View.of(context).viewInsets.bottom;
    final closed = _keyboardInset > 0 && inset == 0;
    _keyboardInset = inset;
    if (closed) _unfocusCode();
  }

  /// Never takes the focus of a page over the cart.
  void _unfocusCode() {
    if (_codeFocused.value) FocusManager.instance.primaryFocus?.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            // Each alert, and the place, keeps `sm` under it, so `sm` is over
            // the first one.
            padding: const EdgeInsets.only(
              top: HikaSpacing.sm,
              bottom: HikaSpacing.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _PriceError(),
                const _PriceAlert(),
                const _AreaClosedAlert(),
                const _Place(),
                SectionTitle(
                  l10n.cartYourOrder,
                  topPadding: SectionTitle.gap - HikaSpacing.sm,
                ),
                const _LinesCard(),
                const _CrossSell(),
                const _DiscountsTitle(),
                _Discounts(
                  onCodeFocusChanged: (focused) => _codeFocused.value = focused,
                ),
                SectionTitle(l10n.cartBill),
                const _Bill(),
              ],
            ),
          ),
        ),
        ValueListenableBuilder(
          valueListenable: _codeFocused,
          builder: (_, focused, footer) =>
              focused ? const SizedBox.shrink() : footer!,
          child: const _Footer(),
        ),
      ],
    );
  }
}

/// The space around an alert or the place over the lines.
const _alertPadding = EdgeInsets.fromLTRB(
  HikaSpacing.screenMargin,
  0,
  HikaSpacing.screenMargin,
  HikaSpacing.sm,
);

/// Stays while a failed cart is priced again: if it went and came back with
/// every change, the extras would move under the finger.
class _PriceError extends StatelessWidget {
  const _PriceError();

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<CartPageBloc, CartPageState>(
        buildWhen: (prev, curr) =>
            curr.pricing != CartPricing.pricing && prev.pricing != curr.pricing,
        builder: (context, state) => state.pricing == CartPricing.failed
            ? Padding(
                padding: _alertPadding,
                child: CartPriceError(
                  onRetry: () =>
                      context.read<CartPageBloc>().add(const CartPageRetried()),
                ),
              )
            : const SizedBox.shrink(),
      );
}

class _PriceAlert extends StatelessWidget {
  const _PriceAlert();

  @override
  Widget build(BuildContext context) {
    final lines = context.select((CartBloc bloc) => bloc.state.cart.lines);
    final statuses = context.select((CartPageBloc bloc) => bloc.state.statuses);
    final menu = context.select((CartMenuBloc bloc) => bloc.state.menu);
    // The alert draws nothing then, but its padding would stay.
    if (_changedPrices(lines, statuses).isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: _alertPadding,
      child: CartPriceAlert(lines: lines, statuses: statuses, menu: menu),
    );
  }
}

class _AreaClosedAlert extends StatelessWidget {
  const _AreaClosedAlert();

  @override
  Widget build(BuildContext context) {
    final area = context.select((DeliveryPlaceBloc bloc) => bloc.state.area);
    // The alert draws nothing then, but its padding would stay.
    final isClosed = switch (area) {
      AreaFound(:final area) => !area.isOpen,
      NoArea() || AreaPending() || AreaMissing() => false,
    };
    if (!isClosed) return const SizedBox.shrink();
    return Padding(
      padding: _alertPadding,
      child: CartAreaClosedAlert(
        area: area,
        onChange: () => unawaited(_PageLife.of(context).pickPlace()),
      ),
    );
  }
}

class _Place extends StatelessWidget {
  const _Place();

  @override
  Widget build(BuildContext context) => Padding(
    padding: _alertPadding,
    child: BlocBuilder<DeliveryPlaceBloc, DeliveryPlaceState>(
      builder: (context, state) => CartPlaceRow(
        state: state,
        onTap: () => unawaited(_PageLife.of(context).pickPlace()),
      ),
    ),
  );
}

/// «أصنافك»: the lines, then «إضافة أصناف أخرى». It is built again only when a
/// line comes or goes; each line follows its own changes. A line that comes in
/// does not move the extras under the card, so they can be added one after the
/// other.
class _LinesCard extends StatelessWidget {
  const _LinesCard();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final keys = context.select(
      (CartBloc bloc) => [for (final line in bloc.state.cart.lines) line.key],
    );
    return KeepBelowInPlace(
      lineCount: keys.length,
      child: Container(
        margin: const EdgeInsets.symmetric(
          horizontal: HikaSpacing.screenMargin,
        ),
        decoration: BoxDecoration(
          color: c.surface,
          border: Border.all(color: c.border),
          borderRadius: BorderRadius.circular(HikaRadii.lg),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final key in keys) _Line(key, key: ValueKey(key)),
            const _AddMore(),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.lineKey, {super.key});

  final String lineKey;

  @override
  Widget build(BuildContext context) {
    final line = context.select(_lineOf);
    final status = context.select(
      (CartPageBloc bloc) => bloc.state.statuses[lineKey],
    );
    final menu = context.select((CartMenuBloc bloc) => bloc.state.menu);
    // Removed: the card drops this widget in the same frame.
    if (line == null) return const SizedBox.shrink();

    void changeQty(int qty) =>
        context.read<CartBloc>().add(CartLineQtyChanged(lineKey, qty));
    void remove() => changeQty(0);
    final fix = lineFix(line, menu, status);

    return CartLineRow(
      line: line,
      menu: menu,
      status: status,
      now: DateTime.now(),
      onQtyChanged: changeQty,
      onRemove: remove,
      onMaxTap: () => showHikaSnackbar(
        context,
        AppLocalizations.of(context).cartQtyCapped(maxLineQty),
      ),
      onDetails: canEditLine(line, menu, status)
          ? () => unawaited(_openDetails(context, line))
          : null,
      alert: status == null || status.isBilled
          ? null
          : CartLineAlert(
              line: line,
              status: status,
              menu: menu,
              onRemove: remove,
              fix: fix,
              onFix: () => _openToEdit(context, line, fix: fix),
            ),
    );
  }

  CartLine? _lineOf(CartBloc bloc) =>
      bloc.state.cart.lines.where((line) => line.key == lineKey).firstOrNull;

  /// Opens the details sheet of [line], then its edit page after «تعديل». A line
  /// that left the cart while the sheet was open has nothing to edit: saving it
  /// would put it back in.
  Future<void> _openDetails(BuildContext context, CartLine line) async {
    final edit = await _PageLife.of(context).openDetails(line);
    if (!edit || !context.mounted) return;
    final current = _lineOf(context.read<CartBloc>());
    if (current != null) _openToEdit(context, current);
  }

  /// Opens the item or meal page filled with [line]. With a [ChangePart] the
  /// meal page opens on the part that is out (E4).
  static void _openToEdit(BuildContext context, CartLine line, {LineFix? fix}) {
    final (name, id, extra) = switch (line) {
      ItemLine(:final itemId) => (AppRoutes.itemName, itemId, line),
      MealLine(:final mealId) => (
        AppRoutes.mealName,
        mealId,
        (
          line: line,
          outItemId: switch (fix) {
            ChangePart(:final outItemId) => outItemId,
            ChangeSize() || null => null,
          },
        ),
      ),
    };
    unawaited(
      context.pushNamed(name, pathParameters: {'id': id}, extra: extra),
    );
  }
}

class _AddMore extends StatelessWidget {
  const _AddMore();

  // Design values.
  static const _minHeight = 52.0;
  static const _iconSize = 20.0;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.primaryDeep;
    return HikaPressable(
      onTap: () => context.goNamed(AppRoutes.menuName),
      builder: (context, _) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: _minHeight),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: HikaSpacing.lg),
          child: Row(
            spacing: HikaSpacing.sm,
            children: [
              HikaIcon(HikaIcons.plus, size: _iconSize, color: color),
              Expanded(
                child: Text(
                  AppLocalizations.of(context).cartAddMore,
                  style: context.textStyles.labelStrong.copyWith(color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// «أضف إلى طلبك», only once there are extras to show.
class _CrossSell extends StatelessWidget {
  const _CrossSell();

  @override
  Widget build(BuildContext context) {
    // Builds again on every visit: a discount can end between two of them.
    TickerMode.valuesOf(context);
    return CrossSellRow(
      items: context.select((CartMenuBloc bloc) => bloc.state.crossSell),
      now: DateTime.now(),
      onOpen: (item) => _openItem(context, item),
    );
  }
}

class _DiscountsTitle extends StatelessWidget {
  const _DiscountsTitle();

  @override
  Widget build(BuildContext context) {
    final underCrossSell = context.select(
      (CartMenuBloc bloc) => bloc.state.crossSell.isNotEmpty,
    );
    return SectionTitle(
      AppLocalizations.of(context).cartDiscounts,
      // The row keeps `sm` under its cards already.
      topPadding: underCrossSell
          ? SectionTitle.gap - HikaSpacing.sm
          : SectionTitle.gap,
    );
  }
}

/// «الخصومات»: the promo code goes to the [CartBloc], the balance switch to the
/// [CartPageBloc]. With no connection neither is sent, and a snackbar says so.
/// Removing the code needs no connection.
class _Discounts extends StatefulWidget {
  const _Discounts({required this.onCodeFocusChanged});

  final ValueChanged<bool> onCodeFocusChanged;

  @override
  State<_Discounts> createState() => _DiscountsState();
}

class _DiscountsState extends State<_Discounts> {
  late final CartBloc _cartBloc;
  late final CartPageBloc _pageBloc;
  bool _visible = false;

  /// The code, null for none, of the pricing the customer asked for with
  /// «تطبيق» or its retry. Kept until that pricing ends, or the page is left.
  ({String? code})? _asked;

  @override
  void initState() {
    super.initState();
    _cartBloc = context.read<CartBloc>();
    _pageBloc = context.read<CartPageBloc>();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible = TickerMode.valuesOf(context).enabled;
    if (!_visible) _asked = null;
  }

  void _apply(String code) {
    if (!_isOnline(context.read<ConnectivityBloc>().state)) {
      _showOffline(() => _apply(code));
      return;
    }
    // The code that is already on the cart is not priced again.
    if (code != _cartBloc.state.cart.promoCode) _asked = (code: code);
    _cartBloc.add(CartPromoCodeSet(code, announceReplaced: false));
  }

  void _toggleBalance(bool useBalance) {
    if (!_isOnline(context.read<ConnectivityBloc>().state)) {
      _showOffline(() => _toggleBalance(useBalance));
      return;
    }
    _pageBloc.add(CartBalanceToggled(useBalance));
  }

  /// Says it once when the network fails after «تطبيق» or its retry.
  void _onPageState(BuildContext context, CartPageState state) {
    if (_asked != (code: state.cart.promoCode) ||
        state.pricing == CartPricing.pricing) {
      return;
    }
    _asked = null;
    if (state.pricing == CartPricing.offline) _showOffline(_retryPricing);
  }

  void _retryPricing() {
    final CartPageState(:pricing, :cart) = _pageBloc.state;
    // Priced since: no new pricing would come to end the wait.
    if (pricing == CartPricing.ready) return;
    _asked = (code: cart.promoCode);
    _pageBloc.add(const CartPageRetried());
  }

  /// The code never reached the cart, so its pricing will not come.
  void _onCartState(BuildContext context, CartState state) {
    if (state.notice is CartSaveFailedNotice &&
        _asked != (code: state.cart.promoCode)) {
      _asked = null;
    }
  }

  void _showOffline(VoidCallback retry) {
    final l10n = AppLocalizations.of(context);
    showHikaSnackbar(
      context,
      l10n.offlineTitle,
      actionLabel: l10n.retry,
      onAction: () {
        // The snackbar stays for a moment after the page is left.
        if (mounted && _visible) retry();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final promoCode = context.select(
      (CartBloc bloc) => bloc.state.cart.promoCode,
    );
    final (:codeState, :isPricing, :showAmounts) = context.select((
      CartPageBloc bloc,
    ) {
      final state = bloc.state;
      final codeState = state.codeOf(_cartBloc.state.cart);
      return (
        codeState: codeState,
        // A new code is on the cart a moment before its pricing starts.
        isPricing:
            promoCode != null &&
            codeState == null &&
            (state.pricing == CartPricing.pricing ||
                state.cart.promoCode != promoCode),
        showAmounts: state.bill is! LocalBill,
      );
    });

    return MultiBlocListener(
      listeners: [
        BlocListener<CartPageBloc, CartPageState>(listener: _onPageState),
        BlocListener<CartBloc, CartState>(listener: _onCartState),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: HikaSpacing.screenMargin,
        ),
        child: _DiscountsCard(
          code: CartCodeSection(
            promoCode: promoCode,
            codeState: codeState,
            isPricing: isPricing,
            showAmounts: showAmounts,
            onApply: _apply,
            onRemove: () => _cartBloc.add(const CartPromoCodeSet(null)),
            onFocusChanged: widget.onCodeFocusChanged,
          ),
          onBalanceToggled: _toggleBalance,
        ),
      ),
    );
  }
}

/// Apart from [_Discounts], so a new price does not build [code] again.
class _DiscountsCard extends StatelessWidget {
  const _DiscountsCard({required this.code, required this.onBalanceToggled});

  final CartCodeSection code;
  final ValueChanged<bool> onBalanceToggled;

  @override
  Widget build(BuildContext context) {
    final bill = _watchBill(context);
    final (
      :balance,
      :useBalance,
      :pricedWithBalance,
      :showAmounts,
      :isOffline,
    ) = context.select((CartPageBloc bloc) {
      final state = bloc.state;
      return (
        balance: state.answer?.balance,
        useBalance: state.useBalance,
        pricedWithBalance: state.answer?.useBalance ?? false,
        showAmounts: state.bill is! LocalBill,
        isOffline: state.pricing == CartPricing.offline,
      );
    });
    // Offline the points are not shown, also with a full bill.
    final points = switch (bill) {
      FullBill(:final preview) when !isOffline => preview.points,
      _ => null,
    };
    final isPointsPending = bill == null && !isOffline;

    return CartDiscountsCard(
      code: code,
      panel: balance == null && points == null && !isPointsPending
          ? null
          : CartBalancePanel(
              balance: balance,
              useBalance: useBalance,
              pricedWithBalance: pricedWithBalance,
              showAmounts: showAmounts,
              onChanged: onBalanceToggled,
              points: points,
              isPointsPending: isPointsPending,
            ),
    );
  }
}

/// The bill, only when it is of the cart on the screen. Null → not priced yet.
CartBill? _watchBill(BuildContext context) {
  final cart = context.select((CartBloc bloc) => bloc.state.cart);
  return context.select(
    (CartPageBloc bloc) => bloc.state.cart == cart ? bloc.state.bill : null,
  );
}

class _Bill extends StatelessWidget {
  const _Bill();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: HikaSpacing.screenMargin),
    child: switch (_watchBill(context)) {
      final bill? => CartBillCard(
        bill: bill,
        hasArea: context.select(
          (DeliveryPlaceBloc bloc) => _hasArea(bloc.state.area),
        ),
      ),
      null => const CartBillSkeleton(),
    },
  );

  /// A closed or removed area counts as none, as in the [CartPlaceRow]: the
  /// customer has to choose another one.
  static bool _hasArea(PlaceArea area) => switch (area) {
    AreaFound(:final area) => area.isOpen,
    AreaPending() => true,
    NoArea() || AreaMissing() => false,
  };
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    final (:strip, :checkoutPending, :nothingToOrder) = context.select(
      (CartPageBloc bloc) => (
        strip: bloc.state.strip,
        checkoutPending: bloc.state.checkoutPending,
        nothingToOrder: bloc.state.nothingToOrder,
      ),
    );
    return CartFooter(
      bill: _watchBill(context),
      strip: strip,
      checkoutPending: checkoutPending,
      nothingToOrder: nothingToOrder,
      onCheckout: () =>
          context.read<CartPageBloc>().add(const CartCheckoutTapped()),
    );
  }
}
