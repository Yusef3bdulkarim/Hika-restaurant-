import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/api_result.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/usecases/mark_first_launch_done.dart';

part 'welcome_event.dart';
part 'welcome_state.dart';

class WelcomeBloc extends Bloc<WelcomeEvent, WelcomeState> {
  WelcomeBloc(this._markFirstLaunchDone) : super(const WelcomeInitial()) {
    on<StartApp>(_onStartApp, transformer: droppable());
  }

  final MarkFirstLaunchDone _markFirstLaunchDone;

  Future<void> _onStartApp(StartApp event, Emitter<WelcomeState> emit) async {
    final result = await _markFirstLaunchDone(const NoParams());
    // A failed write only means welcome shows again on the next launch,
    // so the user still goes home instead of being blocked by a local flag.
    switch (result) {
      case ApiSuccess():
      case ApiFailure():
        emit(const WelcomeNavigateHome());
    }
  }
}
