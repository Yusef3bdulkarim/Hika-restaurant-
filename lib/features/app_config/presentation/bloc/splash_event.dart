part of 'splash_bloc.dart';

sealed class SplashEvent extends Equatable {
  const SplashEvent();

  @override
  List<Object?> get props => [];
}

final class StartSplash extends SplashEvent {
  const StartSplash();
}

final class DismissOptionalUpdate extends SplashEvent {
  const DismissOptionalUpdate();
}
