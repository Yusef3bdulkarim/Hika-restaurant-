import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_switch.dart';
import '../../domain/entities/cart_preview.dart';

/// The green panel of the discounts card (design `M5-15-Parts`): the switch
/// that pays with the balance, then the points this order earns. Only for when
/// there is something to show: a balance, points, or points on their way.
class CartBalancePanel extends StatelessWidget {
  const CartBalancePanel({
    required this.balance,
    required this.useBalance,
    required this.pricedWithBalance,
    required this.showAmounts,
    required this.onChanged,
    required this.points,
    required this.isPointsPending,
    super.key,
  });

  /// What the last answer says about the balance. Null while none is known: no
  /// switch.
  final BalanceState? balance;

  /// The switch position now.
  final bool useBalance;

  /// The switch position that [balance] was priced with. While it differs from
  /// [useBalance], what the balance takes off is not known yet.
  final bool pricedWithBalance;

  /// False with a `LocalBill`: not what the balance takes off.
  final bool showAmounts;
  final ValueChanged<bool> onChanged;

  /// Null when the order earns none, or it is not known.
  final Points? points;

  /// The points are being priced: a bar in their place.
  final bool isPointsPending;

  // Design values, off the 4 scale and the palette.
  static const _horizontalPadding = 14.0;
  static const _gap = 10.0;
  static const _lineColor = Color(0xFFBFDCCA);

  @override
  Widget build(BuildContext context) {
    final balance = this.balance;
    final points = this.points;
    final hasPointsLine = points != null || isPointsPending;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: _horizontalPadding,
        vertical: HikaSpacing.md,
      ),
      decoration: BoxDecoration(
        color: context.colors.positiveTint,
        border: Border.all(color: _lineColor),
        borderRadius: BorderRadius.circular(HikaRadii.md),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: _gap,
        children: [
          if (balance != null)
            _BalanceRow(
              balance: balance,
              useBalance: useBalance,
              isApplied:
                  useBalance &&
                  pricedWithBalance &&
                  showAmounts &&
                  balance.applied > 0,
              onChanged: onChanged,
            ),
          if (balance != null && hasPointsLine)
            const Divider(height: 1, thickness: 1, color: _lineColor),
          if (points != null)
            _PointsLine(points: points)
          else if (isPointsPending)
            const _PointsBar(),
        ],
      ),
    );
  }
}

/// The whole row toggles, and is read as one toggle. Below the least balance
/// that can be used: disabled, and shown off.
class _BalanceRow extends StatelessWidget {
  const _BalanceRow({
    required this.balance,
    required this.useBalance,
    required this.isApplied,
    required this.onChanged,
  });

  final BalanceState balance;
  final bool useBalance;

  /// The bill on the screen takes the balance off.
  final bool isApplied;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.textStyles;
    final BalanceState(:available, :minUse, :applied, :left, :canUse) = balance;
    final value = useBalance && canUse;

    return MergeSemantics(
      child: GestureDetector(
        // The switch below brings the tap action and toggled state.
        excludeFromSemantics: true,
        behavior: HitTestBehavior.opaque,
        onTap: canUse ? () => onChanged(!value) : null,
        child: Row(
          spacing: HikaSpacing.md,
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.cartUseBalance,
                    style: t.bodySemibold.copyWith(color: c.textPrimary),
                  ),
                  // Taking off all of it says the balance too.
                  if (!isApplied || left > 0)
                    Text(
                      l10n.cartBalanceYours(l10n.money(available)),
                      style: t.caption.copyWith(color: c.textSecondary),
                    ),
                  if (!canUse)
                    Text(
                      l10n.cartBalanceMin(l10n.money(minUse)),
                      style: t.captionStrong.copyWith(color: c.warningFg),
                    )
                  else if (isApplied)
                    Text(
                      left == 0
                          ? l10n.cartBalanceOff(l10n.money(applied))
                          : l10n.cartBalancePart(
                              l10n.money(applied),
                              l10n.money(left),
                            ),
                      style: t.caption.copyWith(color: c.positiveDeep),
                    ),
                ],
              ),
            ),
            HikaSwitch.positive(
              value: value,
              onChanged: canUse ? onChanged : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _PointsLine extends StatelessWidget {
  const _PointsLine({required this.points});

  final Points points;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      container: true,
      child: Text(
        l10n.cartPoints(
          points.points,
          formatNumber(points.points),
          l10n.money(points.value),
        ),
        style: context.textStyles.caption.copyWith(
          color: context.colors.textSecondary,
        ),
      ),
    );
  }
}

/// In place of [_PointsLine], as high as its text, so the panel does not move.
class _PointsBar extends StatelessWidget {
  const _PointsBar();

  // Design values.
  static const _widthFactor = 0.72;
  static const _height = 12.0;
  static const _alpha = 0.16;

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    alignment: AlignmentDirectional.centerStart,
    widthFactor: _widthFactor,
    child: Container(
      height: _height,
      margin: const EdgeInsets.symmetric(vertical: HikaSpacing.xs),
      decoration: BoxDecoration(
        color: context.colors.textSecondary.withValues(alpha: _alpha),
        borderRadius: BorderRadius.circular(_height / 2),
      ),
    ),
  );
}
