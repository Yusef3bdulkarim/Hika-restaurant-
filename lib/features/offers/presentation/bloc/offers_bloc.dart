import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/presentation/view_status.dart';
import '../../../../core/result/api_result.dart';
import '../../../menu/domain/entities/menu.dart';
import '../../../menu/domain/usecases/start_menu_sync.dart';
import '../../../menu/domain/usecases/watch_menu.dart';
import '../../domain/entities/offers.dart';
import '../../domain/entities/promo_code.dart';
import '../../domain/usecases/start_promo_codes_sync.dart';
import '../../domain/usecases/watch_promo_codes.dart';
import '../../domain/utils/build_offers.dart';

part 'offers_event.dart';
part 'offers_state.dart';

/// The Offers page state, built from the live menu and the live codes.
class OffersBloc extends Bloc<OffersEvent, OffersState> {
  OffersBloc(
    this._watchMenu,
    this._startMenuSync,
    this._watchPromoCodes,
    this._startPromoCodesSync, {
    this._clock = DateTime.now,
  }) : super(const OffersState()) {
    on<OffersStarted>(_onStarted, transformer: restartable());
    on<OffersFilterChanged>((event, emit) => emit(_build(event.filter)));
    on<OffersRetried>(_onRetried, transformer: droppable());
  }

  final WatchMenu _watchMenu;
  final StartMenuSync _startMenuSync;
  final WatchPromoCodes _watchPromoCodes;
  final StartPromoCodesSync _startPromoCodesSync;
  final DateTime Function() _clock;

  final _menu = _Source<Menu>();
  final _codes = _Source<List<PromoCode>>();

  bool get _isWaiting => _menu.isWaiting || _codes.isWaiting;

  Future<void> _onStarted(OffersStarted event, Emitter<OffersState> emit) =>
      Future.wait([
        _follow(_watchMenu(), _menu, emit),
        _follow(_watchPromoCodes(), _codes, emit),
      ]);

  Future<void> _follow<T>(
    Stream<ApiResult<T>> results,
    _Source<T> source,
    Emitter<OffersState> emit,
  ) => emit.forEach(
    results,
    onData: (result) {
      source.take(result);
      return _build(state.filter);
    },
  );

  // Ignored while an answer is on its way: starting a live listener again
  // repeats its old failure, which would end the wait too early.
  void _onRetried(OffersRetried event, Emitter<OffersState> emit) {
    if (_isWaiting) return;
    _menu.retry();
    _codes.retry();
    emit(_build(state.filter));
    _startMenuSync();
    _startPromoCodesSync();
  }

  OffersState _build(OfferFilter filter) {
    final now = _clock();
    final all = _offersAt(now, OfferFilter.all);
    // With nothing on screen it waits for both sources, so the list does not
    // jump when the second one answers.
    if (_isWaiting && (!state.status.hasContent || all.isEmpty)) {
      return OffersState(
        status: state.status == ViewStatus.initial
            ? ViewStatus.initial
            : ViewStatus.loading,
        filter: filter,
      );
    }
    if (all.isEmpty) return _nothingToShow(filter);
    return OffersState(
      status: _isWaiting ? ViewStatus.refreshing : ViewStatus.success,
      offers: _offersAt(now, filter),
      filter: filter,
      builtAt: now,
      codesFailed: _codes.failure != null,
      itemsFailed: _menu.failure != null,
    );
  }

  Offers _offersAt(DateTime now, OfferFilter filter) => buildOffers(
    codes: _codes.value ?? const [],
    items: [...?_menu.value?.categories.expand((category) => category.items)],
    now: now,
    filter: filter,
  );

  OffersState _nothingToShow(OfferFilter filter) {
    final failures = [?_codes.failure, ?_menu.failure];
    final otherThanNetwork = failures.where((f) => f is! NetworkFailure);
    return OffersState(
      status: failures.isEmpty
          ? ViewStatus.empty
          : otherThanNetwork.isEmpty
          ? ViewStatus.offlineEmpty
          : ViewStatus.error,
      filter: filter,
      codesFailed: _codes.failure != null,
      itemsFailed: _menu.failure != null,
      failure: otherThanNetwork.firstOrNull ?? failures.firstOrNull,
    );
  }
}

/// What one live source gave so far.
class _Source<T> {
  T? value;

  /// Set only with no [value]: a good value is kept after a later failure.
  Failure? failure;

  /// No answer yet, since the start or since a retry.
  bool isWaiting = true;

  void take(ApiResult<T> result) {
    isWaiting = false;
    switch (result) {
      case ApiSuccess(:final data):
        value = data;
        failure = null;
      case ApiFailure(:final failure):
        if (value == null) this.failure = failure;
    }
  }

  /// Only a failed source has a new answer to wait for: a live one with a
  /// good value stays silent.
  void retry() => isWaiting = failure != null;
}
