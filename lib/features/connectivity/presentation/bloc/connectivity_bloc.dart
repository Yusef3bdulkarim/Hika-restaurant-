import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/data_sources/connectivity_data_source.dart';

part 'connectivity_event.dart';
part 'connectivity_state.dart';

class ConnectivityBloc extends Bloc<ConnectivityEvent, ConnectivityState> {
  ConnectivityBloc(this._dataSource) : super(const ConnectivityInitial()) {
    on<StartListening>(_onStartListening);
    on<_ConnectionChanged>(_onConnectionChanged);
  }

  final ConnectivityDataSource _dataSource;
  StreamSubscription<bool>? _subscription;

  void _onStartListening(
    StartListening event,
    Emitter<ConnectivityState> emit,
  ) {
    _subscription?.cancel();
    _subscription = _dataSource.onlineStream.listen(
      (online) => add(_ConnectionChanged(online: online)),
    );
  }

  void _onConnectionChanged(
    _ConnectionChanged event,
    Emitter<ConnectivityState> emit,
  ) {
    if (event.online) {
      emit(const ConnectivityOnline());
    } else {
      emit(const ConnectivityOffline());
    }
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}
