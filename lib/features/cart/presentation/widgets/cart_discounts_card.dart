import 'package:flutter/material.dart';

import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import 'cart_balance_row.dart';
import 'cart_code_section.dart';

/// The box under «الخصومات» in the cart (design `M5-15-Cart`): the promo code,
/// then a thin line and the balance switch. Both bring their own padding.
class CartDiscountsCard extends StatelessWidget {
  const CartDiscountsCard({required this.code, this.balance, super.key});

  final CartCodeSection code;

  /// Null while no balance is known: the card holds the code only.
  final CartBalanceRow? balance;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final balance = this.balance;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.border),
        borderRadius: BorderRadius.circular(HikaRadii.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Always first, so the typed text stays when the balance comes.
          code,
          if (balance != null) ...[
            Divider(
              height: 1,
              thickness: 1,
              indent: HikaSpacing.lg,
              endIndent: HikaSpacing.lg,
              color: c.border,
            ),
            balance,
          ],
        ],
      ),
    );
  }
}
