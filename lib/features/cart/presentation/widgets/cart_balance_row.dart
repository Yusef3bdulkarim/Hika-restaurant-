import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_switch.dart';
import '../../domain/entities/cart_preview.dart';

/// The switch that pays with the balance (design `M5-15-Parts`), and what it
/// takes off this bill. Below the least balance that can be used: disabled,
/// and shown off.
///
/// It has no background: the discounts card draws it, and shows this row only
/// when there is a balance.
class CartBalanceRow extends StatelessWidget {
  const CartBalanceRow({
    required this.balance,
    required this.useBalance,
    required this.pricedWithBalance,
    required this.showAmounts,
    required this.onChanged,
    super.key,
  });

  /// What the last answer says about the balance.
  final BalanceState balance;

  /// The switch position now.
  final bool useBalance;

  /// The switch position that [balance] was priced with. While it differs from
  /// [useBalance], what the balance takes off is not known yet.
  final bool pricedWithBalance;

  /// False with a `LocalBill`: not what the balance takes off.
  final bool showAmounts;
  final ValueChanged<bool> onChanged;

  // Design value, off the 4 scale.
  static const _tallPadding = 10.0;

  // 14 on the design: the switch brings 4 of its own.
  static const _endPadding = 10.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (subtitle, detail) = _lines(l10n);
    // 64 high with the 56 of the row. Three lines are higher than the row.
    final vertical = detail == null ? HikaSpacing.xs : _tallPadding;

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        HikaSpacing.lg,
        vertical,
        _endPadding,
        vertical,
      ),
      child: HikaSwitchRow(
        title: l10n.cartUseBalance,
        subtitle: subtitle,
        detail: detail,
        value: useBalance && balance.canUse,
        onChanged: balance.canUse ? onChanged : null,
        positive: true,
      ),
    );
  }

  (String, String?) _lines(AppLocalizations l10n) {
    final BalanceState(:available, :minUse, :applied, :left) = balance;
    final yours = l10n.cartBalanceYours(l10n.money(available));

    if (!balance.canUse) {
      return (yours, l10n.cartBalanceMin(l10n.money(minUse)));
    }
    final isApplied =
        useBalance && pricedWithBalance && showAmounts && applied > 0;
    if (!isApplied) return (yours, null);
    if (left == 0) return (l10n.cartBalanceOff(l10n.money(applied)), null);
    return (yours, l10n.cartBalancePart(l10n.money(applied), l10n.money(left)));
  }
}
