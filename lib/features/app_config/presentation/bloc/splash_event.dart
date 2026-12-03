part of 'splash_bloc.dart';

sealed class SplashEvent extends Equatable {
  const SplashEvent();

  @override
  List<Object?> get props => [];
}

final class StartSplash extends SplashEvent {
  const StartSplash();
}

final class RetrySplash extends SplashEvent {
  const RetrySplash();
}

final class DismissOptionalUpdate extends SplashEvent {
  const DismissOptionalUpdate();
}
