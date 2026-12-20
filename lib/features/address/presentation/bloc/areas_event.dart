part of 'areas_bloc.dart';

sealed class AreasEvent extends Equatable {
  const AreasEvent();

  @override
  List<Object?> get props => [];
}

/// Starts following the live areas. Once is enough: more change nothing.
final class AreasStarted extends AreasEvent {
  const AreasStarted();
}

/// The customer typed [query], or the sheet opened again with a blank one.
final class AreasQueryChanged extends AreasEvent {
  const AreasQueryChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

/// Starts the areas listener again after it ended with an error.
final class AreasRetried extends AreasEvent {
  const AreasRetried();
}
