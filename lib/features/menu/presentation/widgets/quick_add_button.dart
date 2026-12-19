import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_icon_button.dart';
import '../../../../core/widgets/qty_stepper.dart';
import '../../../cart/domain/entities/cart_line.dart';
import '../../../cart/domain/utils/quick_line.dart';
import '../../../cart/presentation/add_to_cart.dart';
import '../../../cart/presentation/bloc/cart_bloc.dart';
import '../../../cart/presentation/fly_to_cart.dart';
import '../../domain/entities/menu_item.dart';

/// The Menu `+` on a simple item (A5 / M4).
///
/// While the plain line of [item] ([quickLine]) is not in the cart: a `+`
/// that adds it through the account gate. Once it is: a stepper on that line
/// only. Lines of the same item with add-ons or a note are not counted here,
/// they are changed from the cart.
class QuickAddButton extends StatelessWidget {
  const QuickAddButton({
    required this.item,
    required this.now,
    this.addBuilder,
    this.flies = true,
    super.key,
  });

  final MenuItem item;

  /// The price of the added line is the one shown at [now].
  final DateTime now;

  /// The look of the add button, which must call `onAdd` on tap. Null = the
  /// round `+`.
  final Widget Function(VoidCallback onAdd)? addBuilder;

  /// Whether the added item flies to the cart tab. False inside the cart.
  final bool flies;

  @override
  Widget build(BuildContext context) {
    final line = quickLine(item, now);
    return BlocSelector<CartBloc, CartState, int>(
      selector: (state) => state.cart.qtyOf(line.key),
      builder: (context, qty) {
        final l10n = AppLocalizations.of(context);
        if (qty == 0) {
          void onAdd() => unawaited(_add(context, line));
          return addBuilder?.call(onAdd) ??
              HikaIconButton.tint(
                icon: HikaIcons.plus,
                semanticLabel: l10n.menuAddItem(item.name),
                onPressed: onAdd,
              );
        }
        void setQty(int next) =>
            context.read<CartBloc>().add(CartLineQtyChanged(line.key, next));
        return Semantics(
          container: true,
          label: l10n.menuQtyInCart(item.name),
          child: QtyStepper.compact(
            quantity: qty,
            onIncrement: qty < maxLineQty ? () => setQty(qty + 1) : null,
            onDecrement: () => setQty(qty - 1),
            onRemove: () => setQty(0),
          ),
        );
      },
    );
  }

  /// Adds [line] through the gate, then the item flies to the cart tab when
  /// [flies].
  Future<void> _add(BuildContext context, CartLine line) async {
    final added = await addToCart(context, () => line);
    if (!added || !flies || !context.mounted) return;
    flyToCart(context, imageUrl: item.imageUrl, name: item.name);
  }
}
