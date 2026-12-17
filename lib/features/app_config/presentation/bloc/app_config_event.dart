part of 'app_config_bloc.dart';

sealed class AppConfigEvent extends Equatable {
  const AppConfigEvent();

  @override
  List<Object?> get props => [];
}

final class LoadAppConfig extends AppConfigEvent {
  const LoadAppConfig();
}

/// Reads the config again with no loading state. A failed read changes nothing.
final class AppConfigRefreshed extends AppConfigEvent {
  const AppConfigRefreshed({this.done});

  /// Completes when the refresh ends, whatever its result. The states cannot
  /// tell: an unchanged config emits nothing.
  final Completer<void>? done;

  @override
  List<Object?> get props => [done];
}
