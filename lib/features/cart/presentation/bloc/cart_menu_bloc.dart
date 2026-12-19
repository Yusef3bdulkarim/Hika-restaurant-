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
  }

  final WatchMenu _watchMenu;
  final WatchPromoCodes _watchPromoCodes;
  final DateTime Function() _clock;

  final _menu = LiveSource<Menu>();
  final _codes = LiveSource<List<PromoCode>>();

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
      return _build();
    },
  );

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
    );
  }
}
