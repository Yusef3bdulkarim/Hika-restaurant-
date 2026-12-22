import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/result/api_result.dart';
import '../../../address/domain/entities/delivery_area.dart';
import '../../../address/domain/entities/delivery_place.dart';
import '../../../cart/domain/entities/cart.dart';
import '../../../cart/domain/entities/cart_bill.dart';
import '../../../orders/domain/entities/order_payment.dart';
import '../../domain/entities/checkout_draft.dart';
import '../../domain/entities/checkout_options.dart';
import '../../domain/usecases/get_checkout_options.dart';
import '../../domain/utils/draft_rules.dart';

part 'checkout_event.dart';
part 'checkout_state.dart';

/// The method and area the times are asked for. A pickup has no area.
typedef _TimesRequest = ({CheckoutMethod method, String? areaId});

/// The checkout page: what can be chosen and what is chosen. The choices
/// change the state at once; the times are loaded by a private event whose
/// handler is `restartable`, so an older answer never reaches the state.
///
/// It never reads the other blocs: the page sends what they say.
class CheckoutBloc extends Bloc<CheckoutEvent, CheckoutState> {
  CheckoutBloc(this._getCheckoutOptions) : super(const CheckoutState()) {
    on<CheckoutStarted>(_onStarted);
    on<CheckoutMethodChosen>(_onMethodChosen);
    on<CheckoutPlaceChanged>(_onPlaceChanged);
    on<CheckoutTimeChosen>(_onTimeChosen);
    on<CheckoutPaymentChosen>(_onPaymentChosen);
    on<CheckoutTimesAsked>(_onTimesAsked);
    on<CheckoutRetried>(_onRetried);
    on<CheckoutOnlineChanged>(_onOnlineChanged);
    on<_CheckoutTimesLoad>(_onTimesLoad, transformer: restartable());
  }

  final GetCheckoutOptions _getCheckoutOptions;

  bool _online = true;

  /// The live area of the place, as the page last said it. Null while it is
  /// not known.
  DeliveryArea? _area;

  /// The live area changed while on pickup: the kept delivery answer is about
  /// the area as it was (Q2), so the way back asks the server.
  bool _isDeliveryStale = false;

  /// The method and area the times of [draft] are about.
  _TimesRequest _requestOf(CheckoutDraft draft) => (
    method: draft.method,
    areaId: switch (draft.method) {
      CheckoutMethod.delivery => draft.place.areaId,
      CheckoutMethod.pickup => null,
    },
  );

  void _onStarted(CheckoutStarted event, Emitter<CheckoutState> emit) {
    _online = event.online;
    _area = event.area;
    _askTimes(
      emit,
      draft: CheckoutDraft(
        method: event.method,
        place: event.place,
        time: const NoTime(lost: null),
        phone: null,
        payment: PaymentMethod.cash,
      ),
      loud: true,
      fresh: false,
    );
  }

  /// The address, time and payment stay in the draft (Q12): the answer of the
  /// other method settles them.
  void _onMethodChosen(
    CheckoutMethodChosen event,
    Emitter<CheckoutState> emit,
  ) {
    if (event.method == state.draft.method) return;
    final fresh = event.method == CheckoutMethod.delivery && _isDeliveryStale;
    _isDeliveryStale = false;
    _askTimes(
      emit,
      draft: state.draft.copyWith(method: event.method),
      loud: true,
      fresh: fresh,
    );
  }

  /// Another area is asked for. The same area whose live state changed
  /// (opened, closed, another fee or minutes) is asked again quietly, from
  /// the server: the kept answer is about the area as it was. Another
  /// address in the same area asks nothing. Any place while on pickup asks
  /// nothing either: a changed live area is remembered for the way back.
  void _onPlaceChanged(
    CheckoutPlaceChanged event,
    Emitter<CheckoutState> emit,
  ) {
    final areaBefore = _area;
    _area = event.area;
    final draft = state.draft.copyWith(place: event.place);
    final isAreaChanged = areaBefore != null && event.area != areaBefore;
    if (_requestOf(draft) != _requestOf(state.draft)) {
      _askTimes(emit, draft: draft, loud: true, fresh: false);
    } else if (draft.method == CheckoutMethod.pickup) {
      if (isAreaChanged) _isDeliveryStale = true;
      emit(state.copyWith(draft: draft));
    } else if (isAreaChanged) {
      _askTimes(emit, draft: draft, loud: false, fresh: true);
    } else {
      emit(state.copyWith(draft: draft));
    }
  }

  void _onTimeChosen(CheckoutTimeChosen event, Emitter<CheckoutState> emit) {
    emit(
      state.copyWith(draft: _settled(state.draft.copyWith(time: event.choice))),
    );
  }

  void _onPaymentChosen(
    CheckoutPaymentChosen event,
    Emitter<CheckoutState> emit,
  ) {
    emit(
      state.copyWith(
        draft: _settled(state.draft.copyWith(payment: event.method)),
      ),
    );
  }

  void _onTimesAsked(CheckoutTimesAsked event, Emitter<CheckoutState> emit) {
    _askTimes(emit, draft: state.draft, loud: false, fresh: false);
  }

  /// Loud while the times are not here, else as quiet as [CheckoutTimesAsked].
  void _onRetried(CheckoutRetried event, Emitter<CheckoutState> emit) {
    _askTimes(
      emit,
      draft: state.draft,
      loud: state.times != CheckoutLoad.ready,
      fresh: false,
    );
  }

  /// Back online asks by itself, only for what is missing (Q25).
  void _onOnlineChanged(
    CheckoutOnlineChanged event,
    Emitter<CheckoutState> emit,
  ) {
    _online = event.online;
    if (event.online && state.times != CheckoutLoad.ready) {
      _askTimes(emit, draft: state.draft, loud: true, fresh: false);
    }
  }

  /// [draft] settled on the options, when they are here.
  CheckoutDraft _settled(CheckoutDraft draft) => switch (state.options) {
    final options? => settleDraft(draft, options),
    null => draft,
  };

  /// Moves the state to [draft] and asks for its times, in one state. A
  /// [loud] ask drops the times shown and shows the loading (another method
  /// or area, Q3); a quiet one keeps them until the answer (Q4). Known
  /// offline → no call: the times shown stay, and `offline` is shown where
  /// there are none.
  void _askTimes(
    Emitter<CheckoutState> emit, {
    required CheckoutDraft draft,
    required bool loud,
    required bool fresh,
  }) {
    if (!_online) {
      emit(
        loud
            ? state.copyWith(
                draft: draft,
                options: null,
                times: CheckoutLoad.offline,
              )
            : state.copyWith(
                draft: draft,
                times: state.options == null ? CheckoutLoad.offline : null,
              ),
      );
      return;
    }
    emit(
      loud
          ? state.copyWith(
              draft: draft,
              options: null,
              times: CheckoutLoad.loading,
            )
          : state.copyWith(draft: draft),
    );
    add(_CheckoutTimesLoad(_requestOf(draft), fresh: fresh));
  }

  /// Ended by a newer load, so an older answer never reaches the state. An
  /// answer for another request than the current one is dropped too.
  Future<void> _onTimesLoad(
    _CheckoutTimesLoad event,
    Emitter<CheckoutState> emit,
  ) async {
    final result = await _getCheckoutOptions((
      method: event.request.method,
      areaId: event.request.areaId,
      fresh: event.fresh,
    ));
    if (emit.isDone || event.request != _requestOf(state.draft)) return;
    switch (result) {
      case ApiSuccess(:final data):
        emit(
          state.copyWith(
            draft: settleDraft(state.draft, data),
            options: data,
            times: CheckoutLoad.ready,
          ),
        );
      // A quiet ask that fails changes nothing (Q4).
      case ApiFailure() when state.options != null:
        return;
      case ApiFailure(failure: NetworkFailure()):
        emit(state.copyWith(times: CheckoutLoad.offline));
      case ApiFailure():
        emit(state.copyWith(times: CheckoutLoad.failed));
    }
  }
}
