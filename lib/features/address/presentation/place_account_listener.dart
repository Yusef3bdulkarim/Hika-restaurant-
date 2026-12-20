import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../auth/presentation/bloc/auth_bloc.dart';
import 'bloc/addresses_bloc.dart';
import 'bloc/delivery_place_bloc.dart';

/// Makes the [DeliveryPlaceBloc] and the [AddressesBloc] follow the account in
/// the [AuthBloc]: signed in → its place and addresses · guest or phone step not
/// done → none · unknown → wait.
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
    switch (state) {
      case AuthSignedIn(:final user):
        _sendUid(context, user.uid);
      case AuthGuest() || AuthNeedsPhone():
        _sendUid(context, null);
      case AuthUnknown():
        break;
    }
  }

  void _sendUid(BuildContext context, String? uid) {
    context.read<DeliveryPlaceBloc>().add(DeliveryPlaceUserChanged(uid));
    context.read<AddressesBloc>().add(AddressesUserChanged(uid));
  }
}
