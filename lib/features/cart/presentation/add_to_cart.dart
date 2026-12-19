import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../auth/domain/entities/auth_reason.dart';
import '../../auth/presentation/account_gate.dart';
import '../domain/entities/cart_line.dart';
import 'bloc/cart_bloc.dart';

/// Whether an [addToCart] call is still running, per [CartBloc].
final _adding = Expando<bool>('addToCart');

/// Adds the line from [line] to the cart behind the account gate; `true` → the
/// add was sent.
///
/// A guest or a user who needs a phone goes through [requireAccount] first;
/// closing it sends nothing and returns `false`. [line] is called only after
/// the gate says yes and [context] is still mounted, so the line is built from
/// what is on screen then; `null` → nothing can be added, `false`.
///
/// With [replacing], the key of an edited line, the line from [line] takes the
/// place of that one instead of being added.
///
/// One add at a time per [CartBloc]: a call while another is still running
/// returns `false` at once, with no gate and no event. The result of the add
/// itself (added, capped, not saved) is shown by the shell from the [CartBloc]
/// notice.
Future<bool> addToCart(
  BuildContext context,
  CartLine? Function() line, {
  String? replacing,
}) async {
  final cart = context.read<CartBloc>();
  if (_adding[cart] ?? false) return false;
  _adding[cart] = true;
  try {
    if (!await requireAccount(context, AuthReason.general)) return false;
    if (!context.mounted) return false;
    final added = line();
    if (added == null) return false;
    cart.add(
      replacing == null
          ? CartLineAdded(added)
          : CartLineReplaced(replacing, added),
    );
    return true;
  } finally {
    _adding[cart] = null;
  }
}
