part of 'search_bloc.dart';

sealed class SearchEvent extends Equatable {
  const SearchEvent();

  @override
  List<Object?> get props => [];
}

/// Loads the recent searches and starts following the live menu.
final class SearchStarted extends SearchEvent {
  const SearchStarted();
}

/// The text in the search field changed.
final class SearchQueryChanged extends SearchEvent {
  const SearchQueryChanged(this.query);

  /// The text as typed.
  final String query;

  @override
  List<Object?> get props => [query];
}

/// Starts the menu listener again after it ended with an error.
final class SearchRetried extends SearchEvent {
  const SearchRetried();
}

/// A read of or a change to the recent list. These run one at a time, so each
/// one starts from the list the one before it left.
sealed class SearchRecentEvent extends SearchEvent {
  const SearchRecentEvent();
}

/// Reads the saved list, added by the bloc on [SearchStarted]. First in the
/// queue, so no change starts from a list that is not read yet.
final class _RecentSearchesRequested extends SearchRecentEvent {
  const _RecentSearchesRequested();
}

/// The keyboard search key was pressed: the query becomes a recent search.
final class SearchSubmitted extends SearchRecentEvent {
  const SearchSubmitted();
}

/// A result (item, meal or category row) was opened: the query becomes a
/// recent search.
final class SearchResultOpened extends SearchRecentEvent {
  const SearchResultOpened();
}

/// The × on one recent search was pressed.
final class RecentSearchRemoved extends SearchRecentEvent {
  const RecentSearchRemoved(this.entry);

  final String entry;

  @override
  List<Object?> get props => [entry];
}

/// «مسح الكل» was pressed.
final class RecentSearchesCleared extends SearchRecentEvent {
  const RecentSearchesCleared();
}
