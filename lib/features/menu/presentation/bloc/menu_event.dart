part of 'menu_bloc.dart';

sealed class MenuEvent extends Equatable {
  const MenuEvent();

  @override
  List<Object?> get props => [];
}

/// Starts following the live menu.
final class MenuStarted extends MenuEvent {
  const MenuStarted();
}

/// Starts the menu listener again after it ended with an error.
final class MenuRetried extends MenuEvent {
  const MenuRetried();
}
