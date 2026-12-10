part of 'splash_bloc.dart';

enum SplashRoute {
  forceUpdate,
  optionalUpdate,
  maintenance,
  welcome,
  phone,
  home,
}

/// Why the splash cannot continue on first launch (no cached data yet).
enum SplashProblemKind { offline, error }

sealed class SplashState extends Equatable {
  const SplashState();

  @override
  List<Object?> get props => [];
}

final class SplashLoading extends SplashState {
  const SplashLoading({this.isSlow = false});

  /// True when loading takes longer than [SplashBloc.slowAfter].
  final bool isSlow;

  @override
  List<Object?> get props => [isSlow];
}

final class SplashProblem extends SplashState {
  const SplashProblem(this.kind);

  final SplashProblemKind kind;

  @override
  List<Object?> get props => [kind];
}

final class SplashNavigate extends SplashState {
  const SplashNavigate(this.route);

  final SplashRoute route;

  @override
  List<Object?> get props => [route];
}
