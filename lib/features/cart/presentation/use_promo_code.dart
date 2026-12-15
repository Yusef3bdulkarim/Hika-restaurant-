import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../auth/domain/entities/auth_reason.dart';
import '../../auth/presentation/account_gate.dart';
import 'bloc/cart_bloc.dart';

/// Sets [code] on the cart behind the account gate, not validated.
///
/// A guest or a user who needs a phone goes through [requireAccount] first;
/// closing it sends nothing. The shell says when the code replaced another one
/// or was not saved, from the [CartBloc] notice.
Future<void> usePromoCode(BuildContext context, String code) async {
  if (!await requireAccount(context, AuthReason.general)) return;
  if (!context.mounted) return;
  context.read<CartBloc>().add(CartPromoCodeSet(code));
}
