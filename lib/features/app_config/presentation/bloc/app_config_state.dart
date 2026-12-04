part of 'app_config_bloc.dart';

sealed class AppConfigState extends Equatable {
  const AppConfigState();

  @override
  List<Object?> get props => [];
}

final class AppConfigInitial extends AppConfigState {
  const AppConfigInitial();
}

final class AppConfigLoading extends AppConfigState {
  const AppConfigLoading();
}

final class AppConfigLoaded extends AppConfigState {
  const AppConfigLoaded(this.config);

  final AppConfig config;

  @override
  List<Object?> get props => [config];
}

final class AppConfigError extends AppConfigState {
  const AppConfigError(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
