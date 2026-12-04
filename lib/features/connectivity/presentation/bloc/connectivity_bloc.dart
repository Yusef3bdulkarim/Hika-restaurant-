import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/usecases/observe_connectivity.dart';

part 'connectivity_event.dart';
part 'connectivity_state.dart';

class ConnectivityBloc extends Bloc<ConnectivityEvent, ConnectivityState> {
  ConnectivityBloc(this._observeConnectivity)
      : super(const ConnectivityInitial()) {
    on<StartListening>(_onStartListening, transformer: restartable());
  }

  final ObserveConnectivity _observeConnectivity;

  Future<void> _onStartListening(
    StartListening event,
    Emitter<ConnectivityState> emit,
  ) async {
    await emit.forEach<bool>(
      _observeConnectivity(),
      onData: (online) =>
          online ? const ConnectivityOnline() : const ConnectivityOffline(),
      onError: (_, _) => const ConnectivityOffline(),
    );
  }
}
