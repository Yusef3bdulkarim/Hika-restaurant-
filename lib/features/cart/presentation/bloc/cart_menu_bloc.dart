import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/api_result.dart';
import '../../../../core/result/live_source.dart';
import '../../../menu/domain/entities/menu.dart';
import '../../../menu/domain/entities/menu_item.dart';
import '../../../menu/domain/entities/menu_tile.dart';
import '../../../menu/domain/usecases/watch_menu.dart';
import '../../../menu/domain/utils/build_tiles.dart';
import '../../../menu/domain/utils/menu_sections.dart';
import '../../../offers/domain/entities/offers.dart';
import '../../../offers/domain/entities/promo_code.dart';
import '../../../offers/domain/usecases/watch_promo_codes.dart';
import '../../../offers/domain/utils/build_offers.dart';
import '../../../offers/domain/utils/featured_offer.dart';
import '../../domain/entities/cart.dart';
import '../../domain/utils/cross_sell.dart';

part 'cart_menu_event.dart';
part 'cart_menu_state.dart';

/// What the cart page takes from the live menu and the live codes. Both only
/// add to the page, so a failure leaves its part out instead of an error.
class CartMenuBloc extends Bloc<CartMenuEvent, CartMenuState> {
  CartMenuBloc(
    this._watchMenu,
    this._watchPromoCodes, {
    this._clock = DateTime.now,
  }) : super(const CartMenuState()) {
    on<CartMenuStarted>(_onStarted, transformer: restartable());
    on<CartCrossSellRequested>(_onCrossSellRequested);
  }

  final WatchMenu _watchMenu;
  final WatchPromoCodes _watchPromoCodes;
  final DateTime Function() _clock;

  final _menu = LiveSource<Menu>();
  final _codes = LiveSource<List<PromoCode>>();

  /// The cart of a request that still waits for the first menu.
  Cart? _cartToPick;

  /// Kept for the whole visit, also for a card that left the row: it comes
  /// back to its place.
  List<String> _crossSellIds = const [];

  Future<void> _onStarted(CartMenuStarted event, Emitter<CartMenuState> emit) =>
      Future.wait([
        _follow(_watchMenu(), _menu, emit),
        _follow(_watchPromoCodes(), _codes, emit),
      ]);

  Future<void> _follow<T>(
    Stream<ApiResult<T>> results,
    LiveSource<T> source,
    Emitter<CartMenuState> emit,
  ) => emit.forEach(
    results,
    onData: (result) {
      source.take(result);
      _pickCrossSell();
      return _build();
    },
  );

  void _onCrossSellRequested(
    CartCrossSellRequested event,
    Emitter<CartMenuState> emit,
  ) {
    _cartToPick = event.cart;
    _pickCrossSell();
    emit(_build());
  }

  /// Chooses once per request, so a later menu does not change the choice.
  void _pickCrossSell() {
    final menu = _menu.value;
    final cart = _cartToPick;
    if (menu == null || cart == null) return;
    _crossSellIds = pickCrossSell(menu, cart);
    _cartToPick = null;
  }

  CartMenuState _build() {
    final menu = _menu.value;
    final offers = buildOffers(
      codes: _codes.value ?? const [],
      items: [...?menu?.categories.expand((category) => category.items)],
      now: _clock(),
      filter: OfferFilter.all,
    );
    return CartMenuState(
      menu: menu,
      bestSellers: menu == null ? const [] : bestSellersOf(menu),
      tiles: menu == null ? const [] : buildTiles(menu),
      offer: featuredOffer(offers),
      crossSell: [
        for (final id in _crossSellIds)
          if (menu?.itemById(id) case final item? when isCrossSell(item)) item,
      ],
    );
  }
}
