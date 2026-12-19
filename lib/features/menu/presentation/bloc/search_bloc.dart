import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/presentation/view_status.dart';
import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/search_text.dart';
import '../../domain/entities/menu.dart';
import '../../domain/entities/menu_item.dart';
import '../../domain/entities/search_results.dart';
import '../../domain/usecases/clear_recent_searches.dart';
import '../../domain/usecases/load_recent_searches.dart';
import '../../domain/usecases/remove_recent_search.dart';
import '../../domain/usecases/save_recent_search.dart';
import '../../domain/usecases/start_menu_sync.dart';
import '../../domain/usecases/watch_menu.dart';
import '../../domain/utils/menu_sections.dart';
import '../../domain/utils/search_menu.dart';

part 'search_event.dart';
part 'search_state.dart';

/// The Search page state: the live menu, the query and the recent searches.
class SearchBloc extends Bloc<SearchEvent, SearchState> {
  SearchBloc(
    this._watchMenu,
    this._startMenuSync,
    this._loadRecentSearches,
    this._saveRecentSearch,
    this._removeRecentSearch,
    this._clearRecentSearches,
  ) : super(const SearchState()) {
    on<SearchStarted>(_onStarted, transformer: restartable());
    on<SearchQueryChanged>(_onQueryChanged, transformer: restartable());
    on<SearchRetried>(_onRetried, transformer: droppable());
    on<SearchRecentEvent>(_onRecentEvent, transformer: sequential());
  }

  final WatchMenu _watchMenu;
  final StartMenuSync _startMenuSync;
  final LoadRecentSearches _loadRecentSearches;
  final SaveRecentSearch _saveRecentSearch;
  final RemoveRecentSearch _removeRecentSearch;
  final ClearRecentSearches _clearRecentSearches;

  /// The last menu received, searched again on every query change.
  Menu? _menu;

  Future<void> _onStarted(
    SearchStarted event,
    Emitter<SearchState> emit,
  ) async {
    // Not awaited here, so a slow read does not hold the menu back.
    add(const _RecentSearchesRequested());
    await emit.forEach<ApiResult<Menu>>(
      _watchMenu(),
      onData: (result) => switch (result) {
        ApiSuccess(:final data) => _fromMenu(data),
        ApiFailure(:final failure) => _fromFailure(failure),
      },
    );
  }

  void _onQueryChanged(SearchQueryChanged event, Emitter<SearchState> emit) {
    emit(state.copyWith(query: event.query, results: _search(event.query)));
  }

  // Shows the skeleton until the next result, so a retry that fails again
  // is still seen as a new attempt.
  void _onRetried(SearchRetried event, Emitter<SearchState> emit) {
    emit(state.copyWith(status: ViewStatus.loading));
    _startMenuSync();
  }

  // Nice-to-have data, no error UI: a failed read shows no recent section, a
  // failed save still shows the new list, only not kept for the next launch.
  Future<void> _onRecentEvent(
    SearchRecentEvent event,
    Emitter<SearchState> emit,
  ) async {
    final recent = state.recent;
    final updated = switch (event) {
      _RecentSearchesRequested() => switch (await _loadRecentSearches(
        const NoParams(),
      )) {
        ApiSuccess(:final data) => data,
        ApiFailure() => null,
      },
      SearchSubmitted() || SearchResultOpened() =>
        state.hasQuery
            ? (await _saveRecentSearch((recent: recent, query: state.query)))
                  .recent
            : null,
      RecentSearchRemoved(:final entry) => (await _removeRecentSearch((
        recent: recent,
        entry: entry,
      ))).recent,
      RecentSearchesCleared() => (await _clearRecentSearches()).recent,
    };
    if (updated != null) emit(state.copyWith(recent: updated));
  }

  SearchResults _search(String query) {
    final menu = _menu;
    return menu == null ? SearchResults.empty : searchMenu(menu, query);
  }

  // A live menu update searches the current query again.
  SearchState _fromMenu(Menu menu) {
    _menu = menu;
    final sections = menuSections(menu);
    return state.copyWith(
      status: sections.isEmpty ? ViewStatus.empty : ViewStatus.success,
      results: _search(state.query),
      bestSellers: [
        for (final section in sections)
          ...switch (section) {
            MealsSection(:final bestSellers) => bestSellers,
            BestSellersSection(:final items) => items,
            CategorySection() => const <MenuItem>[],
          },
      ],
      categories: [
        for (final section in sections)
          if (section case CategorySection(:final category)) category,
      ],
    );
  }

  // Offline policy: a failure after a menu was shown keeps that menu.
  SearchState _fromFailure(Failure failure) {
    if (state.status.hasContent) return state;
    return state.copyWith(
      status: failure is NetworkFailure
          ? ViewStatus.offlineEmpty
          : ViewStatus.error,
    );
  }
}
