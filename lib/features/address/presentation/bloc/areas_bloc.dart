import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/presentation/view_status.dart';
import '../../../../core/result/api_result.dart';
import '../../domain/entities/delivery_area.dart';
import '../../domain/usecases/start_areas_sync.dart';
import '../../domain/usecases/watch_delivery_areas.dart';
import '../../domain/utils/area_sections.dart';

part 'areas_event.dart';
part 'areas_state.dart';

/// The areas sheet state: the live areas and the query.
class AreasBloc extends Bloc<AreasEvent, AreasState> {
  AreasBloc(this._watchDeliveryAreas, this._startAreasSync)
    : super(const AreasState()) {
    // The first one listens until the bloc closes.
    on<AreasStarted>(_onStarted, transformer: droppable());
    on<AreasQueryChanged>(_onQueryChanged);
    on<AreasRetried>(_onRetried);
  }

  final WatchDeliveryAreas _watchDeliveryAreas;
  final StartAreasSync _startAreasSync;

  /// The last areas received, searched again on every query change. Null when
  /// there are none yet, or the last answer was a failure with none to keep.
  List<DeliveryArea>? _areas;

  Future<void> _onStarted(AreasStarted event, Emitter<AreasState> emit) async {
    emit(_withoutAreas(ViewStatus.loading));
    await emit.forEach<ApiResult<List<DeliveryArea>>>(
      _watchDeliveryAreas(),
      onData: (result) => switch (result) {
        ApiSuccess(:final data) => _fromAreas(data),
        ApiFailure(:final failure) => _fromFailure(failure),
      },
    );
  }

  void _onQueryChanged(AreasQueryChanged event, Emitter<AreasState> emit) {
    emit(
      AreasState(
        status: state.status,
        sections: areaSections(_areas ?? const [], query: event.query),
        query: event.query,
        showSearch: state.showSearch,
      ),
    );
  }

  // Shows the skeleton until the next result, so a retry that fails again
  // is still seen as a new attempt.
  void _onRetried(AreasRetried event, Emitter<AreasState> emit) {
    emit(_withoutAreas(ViewStatus.loading));
    _startAreasSync();
    // A listener that gave a list, also an empty one, does not repeat it.
    if (_areas case final areas?) emit(_fromAreas(areas));
  }

  // The restaurant always has areas, so an empty list is an error (K7).
  AreasState _fromAreas(List<DeliveryArea> areas) {
    _areas = areas;
    if (areas.isEmpty) return _withoutAreas(ViewStatus.error);
    return AreasState(
      status: ViewStatus.success,
      sections: areaSections(areas, query: state.query),
      query: state.query,
      showSearch: showsAreaSearch(areas),
    );
  }

  // Offline policy: a failure after areas were shown keeps them.
  AreasState _fromFailure(Failure failure) {
    if (state.status.hasContent) return state;
    _areas = null;
    return _withoutAreas(
      failure is NetworkFailure ? ViewStatus.offlineEmpty : ViewStatus.error,
    );
  }

  AreasState _withoutAreas(ViewStatus status) =>
      AreasState(status: status, query: state.query);
}
