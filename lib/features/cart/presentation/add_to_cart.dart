import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../auth/domain/entities/auth_reason.dart';
import '../../auth/presentation/account_gate.dart';
import '../domain/entities/cart_line.dart';
import 'bloc/cart_bloc.dart';

/// Adds [line] to the cart behind the account gate; `true` → the add was sent.
///
/// A guest or a user who needs a phone goes through [requireAccount] first;
/// closing it sends nothing and returns `false`. The result of the add itself
/// (added, capped, not saved) is shown by the shell from the [CartBloc] notice.
Future<bool> addToCart(BuildContext context, CartLine line) async {
  if (!await requireAccount(context, AuthReason.general)) return false;
  if (!context.mounted) return false;
  context.read<CartBloc>().add(CartLineAdded(line));
  return true;
}
