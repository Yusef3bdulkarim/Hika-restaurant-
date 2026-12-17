import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/presentation/view_status.dart';
import '../../../../core/result/api_result.dart';
import '../../../../core/result/live_source.dart';
import '../../../menu/domain/entities/menu.dart';
import '../../../menu/domain/usecases/start_menu_sync.dart';
import '../../../menu/domain/usecases/watch_menu.dart';
import '../../../menu/domain/utils/menu_sections.dart';
import '../../../offers/domain/entities/promo_code.dart';
import '../../../offers/domain/usecases/start_promo_codes_sync.dart';
import '../../../offers/domain/usecases/watch_promo_codes.dart';
import '../../domain/entities/home_banner.dart';
import '../../domain/entities/home_content.dart';
import '../../domain/usecases/start_banners_sync.dart';
import '../../domain/usecases/watch_banners.dart';
import '../../domain/utils/build_home.dart';

part 'home_event.dart';
part 'home_state.dart';

/// The Home page state, built from the live menu, banners and codes.
class HomeBloc extends Bloc<HomeEvent, HomeState> {
  HomeBloc(
    this._watchMenu,
    this._startMenuSync,
    this._watchBanners,
    this._startBannersSync,
    this._watchPromoCodes,
    this._startPromoCodesSync, {
    this._clock = DateTime.now,
  }) : super(const HomeState()) {
    on<HomeStarted>(_onStarted, transformer: restartable());
    on<HomeRetried>(_onRetried, transformer: droppable());
    on<HomeRefreshed>(_onRefreshed);
  }

  final WatchMenu _watchMenu;
  final StartMenuSync _startMenuSync;
  final WatchBanners _watchBanners;
  final StartBannersSync _startBannersSync;
  final WatchPromoCodes _watchPromoCodes;
  final StartPromoCodesSync _startPromoCodesSync;
  final DateTime Function() _clock;

  final _menu = LiveSource<Menu>();
  final _banners = LiveSource<List<HomeBanner>>();
  final _codes = LiveSource<List<PromoCode>>();

  // Not the codes: the offers are far down the page, so they may come later.
  bool get _isWaiting => _menu.isWaiting || _banners.isWaiting;

  Future<void> _onStarted(HomeStarted event, Emitter<HomeState> emit) =>
      Future.wait([
        _follow(_watchMenu(), _menu, emit),
        _follow(_watchBanners(), _banners, emit),
        _follow(_watchPromoCodes(), _codes, emit),
      ]);

  Future<void> _follow<T>(
    Stream<ApiResult<T>> results,
    LiveSource<T> source,
    Emitter<HomeState> emit,
  ) => emit.forEach(
    results,
    onData: (result) {
      source.take(result);
      return _build();
    },
  );

  void _onRetried(HomeRetried event, Emitter<HomeState> emit) {
    if (_isWaiting) return;
    _menu.retry();
    _banners.retry();
    emit(_build());
    _startSyncs();
  }

  void _onRefreshed(HomeRefreshed event, Emitter<HomeState> emit) {
    if (_isWaiting) return;
    emit(_build());
    _startSyncs();
  }

  // Never called while an answer is on its way: starting a live listener
  // again repeats its old failure, which would end the wait too early.
  void _startSyncs() {
    _startMenuSync();
    _startBannersSync();
    _startPromoCodesSync();
  }

  HomeState _build() {
    // With nothing on screen it waits for the banners too, so the top of the
    // page does not jump when they answer.
    if (_isWaiting && !state.status.hasContent) {
      return HomeState(
        status: state.status == ViewStatus.initial
            ? ViewStatus.initial
            : ViewStatus.loading,
      );
    }
    final menu = _menu.value;
    if (menu == null) return _noMenu();
    // The same check as the Menu tab, so both are empty together.
    if (menuSections(menu).isEmpty) {
      return const HomeState(status: ViewStatus.empty);
    }
    final now = _clock();
    return HomeState(
      status: ViewStatus.success,
      content: buildHome(
        menu: menu,
        banners: _banners.value ?? const [],
        codes: _codes.value ?? const [],
        now: now,
      ),
      builtAt: now,
    );
  }

  HomeState _noMenu() {
    final failure = _menu.failure;
    return HomeState(
      status: failure is NetworkFailure
          ? ViewStatus.offlineEmpty
          : ViewStatus.error,
      failure: failure,
    );
  }
}
