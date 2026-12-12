import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/presentation/view_status.dart';
import '../../../../core/result/api_result.dart';
import '../../domain/entities/menu.dart';
import '../../domain/usecases/start_menu_sync.dart';
import '../../domain/usecases/watch_menu.dart';
import '../../domain/utils/menu_sections.dart';

part 'menu_event.dart';
part 'menu_state.dart';

/// The Menu tab state, built from the live menu.
class MenuBloc extends Bloc<MenuEvent, MenuState> {
  MenuBloc(this._watchMenu, this._startMenuSync) : super(const MenuState()) {
    on<MenuStarted>(_onStarted, transformer: restartable());
    on<MenuRetried>(_onRetried, transformer: droppable());
  }

  final WatchMenu _watchMenu;
  final StartMenuSync _startMenuSync;

  Future<void> _onStarted(MenuStarted event, Emitter<MenuState> emit) =>
      emit.forEach<ApiResult<Menu>>(
        _watchMenu(),
        onData: (result) => switch (result) {
          ApiSuccess(:final data) => _fromMenu(data),
          ApiFailure(:final failure) => _fromFailure(failure),
        },
      );

  // Shows the skeleton until the next result, so a retry that fails again
  // is still seen as a new attempt.
  void _onRetried(MenuRetried event, Emitter<MenuState> emit) {
    emit(const MenuState(status: ViewStatus.loading));
    _startMenuSync();
  }

  MenuState _fromMenu(Menu menu) {
    final sections = menuSections(menu);
    return MenuState(
      status: sections.isEmpty ? ViewStatus.empty : ViewStatus.success,
      sections: sections,
    );
  }

  // Offline policy: a failure after a menu was shown keeps that menu.
  MenuState _fromFailure(Failure failure) {
    if (state.status.hasContent) return state;
    return MenuState(
      status: failure is NetworkFailure
          ? ViewStatus.offlineEmpty
          : ViewStatus.error,
      failure: failure,
    );
  }
}
