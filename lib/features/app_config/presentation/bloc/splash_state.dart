part of 'splash_bloc.dart';

enum SplashRoute { forceUpdate, optionalUpdate, maintenance, welcome, home }

sealed class SplashState extends Equatable {
  const SplashState();

  @override
  List<Object?> get props => [];
}

final class SplashLoading extends SplashState {
  const SplashLoading();
}

final class SplashNavigate extends SplashState {
  const SplashNavigate(this.route);

  final SplashRoute route;

  @override
  List<Object?> get props => [route];
}
