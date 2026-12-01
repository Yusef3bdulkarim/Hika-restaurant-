part of 'connectivity_bloc.dart';

sealed class ConnectivityEvent extends Equatable {
  const ConnectivityEvent();

  @override
  List<Object?> get props => [];
}

final class StartListening extends ConnectivityEvent {
  const StartListening();
}

final class _ConnectionChanged extends ConnectivityEvent {
  const _ConnectionChanged({required this.online});

  final bool online;

  @override
  List<Object?> get props => [online];
}
