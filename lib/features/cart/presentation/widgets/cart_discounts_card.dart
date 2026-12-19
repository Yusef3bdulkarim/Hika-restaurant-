import 'package:flutter/material.dart';

import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import 'cart_balance_panel.dart';
import 'cart_code_section.dart';

/// The box under «الخصومات» in the cart (design `M5-15-Cart`): the promo code,
/// then the balance and points panel.
class CartDiscountsCard extends StatelessWidget {
  const CartDiscountsCard({required this.code, this.panel, super.key});

  final CartCodeSection code;

  /// Null with no balance and no points: the card holds the code only.
  final CartBalancePanel? panel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(HikaSpacing.lg),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.border),
        borderRadius: BorderRadius.circular(HikaRadii.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: HikaSpacing.md,
        children: [
          // Always first, so the typed text stays when the panel comes.
          code,
          ?panel,
        ],
      ),
    );
  }
}
