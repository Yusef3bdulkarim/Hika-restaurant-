part of 'home_bloc.dart';

sealed class HomeEvent extends Equatable {
  const HomeEvent();

  @override
  List<Object?> get props => [];
}

/// Starts following the live menu, banners and codes.
final class HomeStarted extends HomeEvent {
  const HomeStarted();
}

/// Asks the failed sources again from a page with nothing to show.
final class HomeRetried extends HomeEvent {
  const HomeRetried();
}

/// Works the page out again at the current time (pull to refresh, return to
/// the app) and restarts the sources that stopped, with no loading state.
final class HomeRefreshed extends HomeEvent {
  const HomeRefreshed();
}
