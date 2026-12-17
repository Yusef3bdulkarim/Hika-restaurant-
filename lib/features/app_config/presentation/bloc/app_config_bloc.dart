import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/app_config.dart';
import '../../domain/usecases/get_app_config.dart';

part 'app_config_event.dart';
part 'app_config_state.dart';

class AppConfigBloc extends Bloc<AppConfigEvent, AppConfigState> {
  AppConfigBloc(this._getAppConfig) : super(const AppConfigInitial()) {
    on<LoadAppConfig>(_onLoad, transformer: droppable());
    // Not droppable: a dropped event would never complete its `done`.
    on<AppConfigRefreshed>(_onRefreshed, transformer: sequential());
  }

  final GetAppConfig _getAppConfig;

  Future<void> _onLoad(
    LoadAppConfig event,
    Emitter<AppConfigState> emit,
  ) async {
    emit(const AppConfigLoading());

    final result = await _getAppConfig(const NoParams());

    switch (result) {
      case ApiSuccess(:final data):
        emit(AppConfigLoaded(data));
      case ApiFailure(:final failure):
        emit(AppConfigError(failure));
    }
  }

  Future<void> _onRefreshed(
    AppConfigRefreshed event,
    Emitter<AppConfigState> emit,
  ) async {
    try {
      final before = state;
      if (before is AppConfigInitial || before is AppConfigLoading) return;

      final result = await _getAppConfig(const NoParams());

      // A load that started meanwhile owns the state, and its read is newer.
      if (!identical(state, before)) return;
      if (result case ApiSuccess(:final data)) emit(AppConfigLoaded(data));
    } finally {
      event.done?.complete();
    }
  }
}
