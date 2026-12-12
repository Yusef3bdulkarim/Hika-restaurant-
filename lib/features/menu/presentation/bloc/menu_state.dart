part of 'menu_bloc.dart';

final class MenuState extends Equatable {
  const MenuState({
    this.status = ViewStatus.initial,
    this.sections = const [],
    this.failure,
  });

  final ViewStatus status;

  /// What the screen draws, in order. Empty unless [status] has content.
  final List<MenuSection> sections;

  /// Why the menu could not be shown. Set only with no menu on screen.
  final Failure? failure;

  @override
  List<Object?> get props => [status, sections, failure];
}
