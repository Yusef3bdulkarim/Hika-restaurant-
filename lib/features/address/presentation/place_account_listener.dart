import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../auth/presentation/bloc/auth_bloc.dart';
import 'bloc/delivery_place_bloc.dart';

/// Makes the [DeliveryPlaceBloc] follow the account in the [AuthBloc]: signed
/// in → its place · guest or phone step not done → no place · unknown → wait.
class PlaceAccountListener extends StatelessWidget {
  const PlaceAccountListener({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listener: _onAuthChanged,
      child: child,
    );
  }

  void _onAuthChanged(BuildContext context, AuthState state) {
    final place = context.read<DeliveryPlaceBloc>();
    switch (state) {
      case AuthSignedIn(:final user):
        place.add(DeliveryPlaceUserChanged(user.uid));
      case AuthGuest() || AuthNeedsPhone():
        place.add(const DeliveryPlaceUserChanged(null));
      case AuthUnknown():
        break;
    }
  }
}
