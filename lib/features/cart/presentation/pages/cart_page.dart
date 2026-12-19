import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/hika_system_bars.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_app_bar.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_link_button.dart';
import '../../../../core/widgets/hika_pressable.dart';
import '../../../../core/widgets/hika_snackbar.dart';
import '../../../../core/widgets/inline_alert.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../connectivity/presentation/bloc/connectivity_bloc.dart';
import '../../../menu/presentation/widgets/closed_banner.dart';
import '../../domain/entities/cart_bill.dart';
import '../../domain/entities/cart_line.dart';
import '../../domain/entities/cart_preview.dart';
import '../bloc/cart_bloc.dart';
import '../bloc/cart_menu_bloc.dart';
import '../bloc/cart_page_bloc.dart';
import '../widgets/cart_bill_card.dart';
import '../widgets/cart_bill_skeleton.dart';
import '../widgets/cart_empty_view.dart';
import '../widgets/cart_footer.dart';
import '../widgets/cart_line_alert.dart';
import '../widgets/cart_line_row.dart';
import '../widgets/cart_price_alert.dart';
import '../widgets/cart_price_error.dart';

/// The cart tab (design `M5-15-Cart`): the «السلة» header over the lines, the
/// bill and the checkout footer, or over the empty view.
///
/// The lines come from the global [CartBloc], the bill and the line statuses
/// from the [CartPageBloc], photos and choice names from the [CartMenuBloc].
/// A stored cart that could not be read shows an error, never the empty view.
class CartPage extends StatelessWidget {
  const CartPage({super.key});

  @override
  Widget build(BuildContext context) {
    return _PageLife(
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

/// Tells the [CartPageBloc] when the page is the visible one and when the
/// connection changes, and answers its checkout outcomes. While the page is
/// hidden (another tab, or a page over it) the outcomes are ignored. The cart
/// changes come from the shell, which sees them from every page.
class _PageLife extends StatefulWidget {
  const _PageLife({required this.child});

  final Widget child;

  @override
  State<_PageLife> createState() => _PageLifeState();
}

class _PageLifeState extends State<_PageLife> {
  // Kept: `dispose` cannot read them from the context.
  late final CartBloc _cartBloc;
  late final CartPageBloc _pageBloc;
  bool _visible = false;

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
      _open();
    } else {
      _acceptPrices();
    }
  }

  @override
  void dispose() {
    if (_visible) _acceptPrices();
    super.dispose();
  }

  void _open() {
    final CartState(:uid, :cart) = _cartBloc.state;
    final online = _isOnline(context.read<ConnectivityBloc>().state);
    _pageBloc.add(CartPageOpened(uid: uid, cart: cart, online: online));
  }

  /// The customer leaves after seeing the new prices.
  void _acceptPrices() {
    final prices = _changedPrices(
      _cartBloc.state.cart.lines,
      _pageBloc.state.statuses,
    );
    if (prices.isNotEmpty) _cartBloc.add(CartPricesAccepted(prices));
  }

  /// Not known yet counts as online: the call itself will tell.
  static bool _isOnline(ConnectivityState state) =>
      state is! ConnectivityOffline;

  void _onAccountChanged(BuildContext context, CartState state) {
    if (_visible) _open();
  }

  /// Also while hidden, so a cart left offline gets its bill.
  void _onConnectionChanged(BuildContext context, ConnectivityState state) =>
      _pageBloc.add(CartPageOnlineChanged(online: _isOnline(state)));

  void _onCheckoutOutcome(BuildContext context, CartPageState state) {
    if (!_visible) return;
    switch (state.outcome?.result) {
      case CheckoutResult.open:
        unawaited(context.pushNamed(AppRoutes.checkoutName));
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

  @override
  Widget build(BuildContext context) => MultiBlocListener(
    listeners: [
      BlocListener<CartBloc, CartState>(
        listenWhen: (prev, curr) => prev.uid != curr.uid,
        listener: _onAccountChanged,
      ),
      BlocListener<ConnectivityBloc, ConnectivityState>(
        listenWhen: (prev, curr) => _isOnline(prev) != _isOnline(curr),
        listener: _onConnectionChanged,
      ),
      BlocListener<CartPageBloc, CartPageState>(
        listenWhen: (prev, curr) => prev.outcome != curr.outcome,
        listener: _onCheckoutOutcome,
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

class _EmptyCart extends StatelessWidget {
  const _EmptyCart();

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<CartMenuBloc, CartMenuState>(
        builder: (context, state) => CartEmptyView(
          bestSellers: state.bestSellers,
          hasOffers: state.hasOffers,
          now: DateTime.now(),
          onBrowseMenu: () => context.goNamed(AppRoutes.menuName),
          onOpenItem: (item) => unawaited(
            context.pushNamed(
              AppRoutes.itemName,
              pathParameters: {'id': item.id},
            ),
          ),
          onOpenOffers: () =>
              unawaited(context.pushNamed(AppRoutes.offersName)),
        ),
      );
}

/// The scroll with the alerts, the lines and the bill, over the footer.
class _CartContent extends StatelessWidget {
  const _CartContent();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            // Each alert keeps `sm` under it, so `sm` is over the first one.
            padding: const EdgeInsets.only(
              top: HikaSpacing.sm,
              bottom: HikaSpacing.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const ClosedBanner(tone: InlineAlertTone.neutral),
                const _PriceError(),
                const _PriceAlert(),
                _SectionTitle(
                  l10n.cartYourOrder,
                  topPadding: _SectionTitle.gap - HikaSpacing.sm,
                ),
                const _LinesCard(),
                _SectionTitle(l10n.cartBill),
                const _Bill(),
              ],
            ),
          ),
        ),
        const _Footer(),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, {this.topPadding = gap});

  final String title;
  final double topPadding;

  // Design values, off the 4 scale.
  static const gap = 20.0;
  static const _bottomPadding = 10.0;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      HikaSpacing.screenMargin,
      topPadding,
      HikaSpacing.screenMargin,
      _bottomPadding,
    ),
    child: Semantics(
      header: true,
      child: Text(
        title,
        style: context.textStyles.title.copyWith(
          color: context.colors.textPrimary,
        ),
      ),
    ),
  );
}

/// The space around an alert over the lines.
const _alertPadding = EdgeInsets.fromLTRB(
  HikaSpacing.screenMargin,
  0,
  HikaSpacing.screenMargin,
  HikaSpacing.sm,
);

class _PriceError extends StatelessWidget {
  const _PriceError();

  @override
  Widget build(BuildContext context) =>
      BlocSelector<CartPageBloc, CartPageState, bool>(
        selector: (state) => state.pricing == CartPricing.failed,
        builder: (context, failed) => failed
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

/// «طلبك»: the lines, then «إضافة أصناف أخرى». It is built again only when a
/// line comes or goes; each line follows its own changes.
class _LinesCard extends StatelessWidget {
  const _LinesCard();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final keys = context.select(
      (CartBloc bloc) => [for (final line in bloc.state.cart.lines) line.key],
    );
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: HikaSpacing.screenMargin),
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
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.lineKey, {super.key});

  final String lineKey;

  @override
  Widget build(BuildContext context) {
    final line = context.select(
      (CartBloc bloc) => bloc.state.cart.lines
          .where((line) => line.key == lineKey)
          .firstOrNull,
    );
    final status = context.select(
      (CartPageBloc bloc) => bloc.state.statuses[lineKey],
    );
    final menu = context.select((CartMenuBloc bloc) => bloc.state.menu);
    // Removed: the card drops this widget in the same frame.
    if (line == null) return const SizedBox.shrink();

    void changeQty(int qty) =>
        context.read<CartBloc>().add(CartLineQtyChanged(lineKey, qty));
    void remove() => changeQty(0);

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
      alert: status == null || status.isBilled
          ? null
          : CartLineAlert(
              line: line,
              status: status,
              menu: menu,
              onRemove: remove,
            ),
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
      final bill? => CartBillCard(bill: bill),
      null => const CartBillSkeleton(),
    },
  );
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
