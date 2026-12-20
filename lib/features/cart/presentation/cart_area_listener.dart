import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../address/domain/entities/delivery_area.dart';
import '../../address/presentation/bloc/delivery_place_bloc.dart';
import 'bloc/cart_page_bloc.dart';

/// Makes the bill in the [CartPageBloc] follow the [DeliveryPlaceBloc]: it
/// sends [CartPageAreaChanged] when the place of an account is first ready, its
/// area is another one, or that area's fee or state changes.
class CartAreaListener extends StatefulWidget {
  const CartAreaListener({required this.child, super.key});

  final Widget child;

  @override
  State<CartAreaListener> createState() => _CartAreaListenerState();
}

class _CartAreaListenerState extends State<CartAreaListener> {
  /// The area of the account with its latest live data. [AreaPending] only
  /// until the first data: areas that fail later keep the last one, so a change
  /// that happened meanwhile is still seen. Null until the place is ready.
  ({String? areaId, PlaceArea area})? _last;

  @override
  Widget build(BuildContext context) {
    return BlocListener<DeliveryPlaceBloc, DeliveryPlaceState>(
      listener: _onPlaceChanged,
      child: widget.child,
    );
  }

  void _onPlaceChanged(BuildContext context, DeliveryPlaceState state) {
    final DeliveryPlaceState(:uid, :isReady, :area) = state;
    // Every account change passes here, so the next one starts fresh.
    if (uid == null || !isReady) {
      _last = null;
      return;
    }
    final areaId = state.place.areaId;
    final last = _last;
    final isSameArea = last != null && last.areaId == areaId;
    if (isSameArea && area is AreaPending) return;
    _last = (areaId: areaId, area: area);
    // The first data is no change: the server had it when it priced the id.
    if (isSameArea &&
        (last.area is AreaPending || _isPricedAlike(last.area, area))) {
      return;
    }
    context.read<CartPageBloc>().add(
      CartPageAreaChanged(uid: uid, areaId: areaId),
    );
  }

  static bool _isPricedAlike(PlaceArea a, PlaceArea b) => switch ((a, b)) {
    (AreaFound(area: final a), AreaFound(area: final b)) =>
      a.isOpen == b.isOpen && _amountOf(a.fee) == _amountOf(b.fee),
    _ => a == b,
  };

  /// Null when the restaurant tells the fee by phone.
  static int? _amountOf(AreaFee fee) => switch (fee) {
    FixedFee(:final amount) => amount,
    FeeByPhone() => null,
  };
}
