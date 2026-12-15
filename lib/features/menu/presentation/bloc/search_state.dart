part of 'search_bloc.dart';

/// The most best sellers shown as chips before typing.
const maxBestSellerChips = 6;

final class SearchState extends Equatable {
  const SearchState({
    this.status = ViewStatus.initial,
    this.query = '',
    this.results = SearchResults.empty,
    this.recent = const [],
    this.bestSellers = const [],
    this.categories = const [],
  });

  /// Where the live menu is. The query and the recent list do not change it.
  final ViewStatus status;

  /// The text in the search field, as typed.
  final String query;

  /// What [query] found in the menu. Empty while [hasQuery] is false.
  final SearchResults results;

  /// The recent searches, newest first. Empty when they could not be read.
  final List<String> recent;

  /// Every best seller that is not sold out, in menu order.
  final List<MenuItem> bestSellers;

  /// Every category with an item, in menu order.
  final List<MenuCategory> categories;

  /// True when [query] is long enough to search: the screen shows results
  /// (or no results) in place of the before-typing view.
  bool get hasQuery => normalizeSearch(query).text.length >= minSearchLength;

  /// The best sellers shown as chips before typing.
  List<MenuItem> get bestSellerChips =>
      bestSellers.take(maxBestSellerChips).toList();

  SearchState copyWith({
    ViewStatus? status,
    String? query,
    SearchResults? results,
    List<String>? recent,
    List<MenuItem>? bestSellers,
    List<MenuCategory>? categories,
  }) => SearchState(
    status: status ?? this.status,
    query: query ?? this.query,
    results: results ?? this.results,
    recent: recent ?? this.recent,
    bestSellers: bestSellers ?? this.bestSellers,
    categories: categories ?? this.categories,
  );

  @override
  List<Object?> get props => [
    status,
    query,
    results,
    recent,
    bestSellers,
    categories,
  ];
}
