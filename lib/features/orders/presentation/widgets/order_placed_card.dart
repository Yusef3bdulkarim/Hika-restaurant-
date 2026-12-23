import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_pressable.dart';
import '../../../app_config/domain/entities/branch.dart';
import '../../domain/entities/order.dart';
import '../order_placed_text.dart';

/// The rows of a stored order under the title of the confirmation page
/// (design `M5-19-Confirm`: cash, scheduled, outrange, pickup, transfer;
/// Z25-Z28, X34), and the points line under them.
///
/// The rows, in order: the time (none when told by phone), the address or
/// the branch, the item count, the fee (only when told by phone), the total
/// and the payment. The branch comes from the config: no [branch] →
/// «فرع هيكا» alone, with no «فتح في الخرائط». No points → no line. Each row
/// is one node for screen readers, the map button its own. The texts come
/// from `order_placed_text.dart`: the widget decides nothing. The page gives
/// the side margins.
class OrderPlacedCard extends StatelessWidget {
  const OrderPlacedCard({
    required this.order,
    required this.branch,
    required this.now,
    required this.onOpenMap,
    super.key,
  });

  /// The order as the server stored it (Z22).
  final Order order;

  /// The branch of the config, null when it has none. Read on pickup only.
  final Branch? branch;

  /// Picks the day word of a booked time (Z26).
  final DateTime now;

  /// Opens the branch in a maps app.
  final VoidCallback onOpenMap;

  // Design values.
  static const _pointsTop = HikaSpacing.md;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final time = placedTimeRowOf(l10n, order, now);
    final fee = placedFeeOf(l10n, order);
    final points = placedPointsOf(l10n, order);
    final rows = [
      if (time != null)
        _InfoRow(
          label: time.label,
          value: _TimeValue(day: time.day, time: time.value),
        ),
      switch (order.place) {
        DeliveredTo(:final areaName, :final description) => _InfoRow(
          label: l10n.checkoutAddress,
          value: _Texts(main: areaName, sub: description),
        ),
        PickedUp() => _BranchRow(branch: branch, onOpenMap: onOpenMap),
      },
      _InfoRow(
        label: l10n.placedItems,
        value: _Texts(main: l10n.checkoutItems(order.lines.length)),
      ),
      if (fee != null)
        _InfoRow(
          label: l10n.cartDeliveryFee,
          value: _Texts(main: fee),
        ),
      _InfoRow(
        label: l10n.cartTotal,
        value: _Texts(main: l10n.money(order.total)),
      ),
      _InfoRow(
        label: l10n.checkoutPayment,
        value: _PaymentValue(
          method: placedPaymentOf(l10n, order),
          review: placedReviewOf(l10n, order),
        ),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OrderPlacedFrame(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < rows.length; i++)
                i == rows.length - 1
                    ? rows[i]
                    : DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border(bottom: BorderSide(color: c.border)),
                        ),
                        child: rows[i],
                      ),
            ],
          ),
        ),
        if (points != null)
          Padding(
            padding: const EdgeInsets.only(top: _pointsTop),
            child: Semantics(
              container: true,
              child: Text(
                points,
                style: context.textStyles.caption.copyWith(
                  color: c.textSecondary,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The white card around the rows, also under the bars of the skeleton.
class OrderPlacedFrame extends StatelessWidget {
  const OrderPlacedFrame({required this.child, super.key});

  final Widget child;

  // Design values.
  static const _padding = EdgeInsets.symmetric(
    horizontal: HikaSpacing.lg,
    vertical: HikaSpacing.xs,
  );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: _padding,
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.border),
        borderRadius: BorderRadius.circular(HikaRadii.lg),
      ),
      child: child,
    );
  }
}

/// The gray label at the start and the value at the end, read as one node.
class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: _rowPadding),
      child: _RowContent(label: label, value: value),
    ),
  );
}

/// Design value, off the 4 scale: the space over and under a row.
const _rowPadding = 10.0;

class _RowContent extends StatelessWidget {
  const _RowContent({required this.label, required this.value});

  final String label;
  final Widget value;

  // Design value.
  static const _gap = HikaSpacing.lg;

  /// A long label at a large font wraps at half the row.
  static const _labelMaxShare = 0.5;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: _gap,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: constraints.maxWidth * _labelMaxShare,
          ),
          child: Text(
            label,
            style: context.textStyles.bodySmall.copyWith(
              color: context.colors.textSecondary,
            ),
          ),
        ),
        Expanded(child: value),
      ],
    ),
  );
}

/// The value at the end of its row, and a gray line under it when there is
/// one (the address).
class _Texts extends StatelessWidget {
  const _Texts({required this.main, this.sub});

  final String main;
  final String? sub;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final sub = this.sub;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          main,
          textAlign: TextAlign.end,
          style: t.bodyStrong.copyWith(color: c.textPrimary),
        ),
        if (sub != null)
          Text(
            sub,
            textAlign: TextAlign.end,
            style: t.caption.copyWith(color: c.textSecondary),
          ),
      ],
    );
  }
}

/// `9:40 م`, or the day word and the slot side by side: `غدا  10:00 – 10:30 م`,
/// the slot under the day when they do not fit.
class _TimeValue extends StatelessWidget {
  const _TimeValue({required this.day, required this.time});

  final String? day;
  final String time;

  // Design value, off the 4 scale.
  static const _gap = 10.0;

  @override
  Widget build(BuildContext context) {
    final style = context.textStyles.bodyStrong.copyWith(
      color: context.colors.textPrimary,
    );
    final day = this.day;
    return Wrap(
      alignment: WrapAlignment.end,
      spacing: _gap,
      children: [
        if (day != null) Text(day, style: style),
        Text(time, textAlign: TextAlign.end, style: style),
      ],
    );
  }
}

/// The payment method, and «قيد المراجعة» in blue after it for a transfer,
/// under it when they do not fit.
class _PaymentValue extends StatelessWidget {
  const _PaymentValue({required this.method, required this.review});

  final String method;
  final String? review;

  // Design value, off the 4 scale.
  static const _gap = 10.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = context.textStyles.bodyStrong.copyWith(color: c.textPrimary);
    final review = this.review;
    if (review == null) return _Texts(main: method);
    return Wrap(
      alignment: WrapAlignment.end,
      spacing: _gap,
      children: [
        Text(method, style: style),
        Text(review, style: style.copyWith(color: c.infoFg)),
      ],
    );
  }
}

/// «الفرع»: the branch name and address of the config, read as one node, and
/// «فتح في الخرائط» under them when there is a branch (Z28).
class _BranchRow extends StatelessWidget {
  const _BranchRow({required this.branch, required this.onOpenMap});

  final Branch? branch;
  final VoidCallback onOpenMap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final branch = this.branch;
    return Padding(
      // The button's own height gives the space under the row.
      padding: EdgeInsets.only(
        top: _rowPadding,
        bottom: branch == null ? _rowPadding : 0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MergeSemantics(
            child: _RowContent(
              label: l10n.checkoutBranch,
              value: _Texts(
                main: branch?.name ?? l10n.checkoutBranchName,
                sub: branch?.address,
              ),
            ),
          ),
          if (branch != null)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: _MapLink(onPressed: onOpenMap),
            ),
        ],
      ),
    );
  }
}

/// «فتح في الخرائط» with the pin, as a text link (`primaryDeep`).
class _MapLink extends StatelessWidget {
  const _MapLink({required this.onPressed});

  final VoidCallback onPressed;

  // Design values.
  static const _iconSize = 18.0;
  static const _gap = HikaSpacing.inline;
  static const _padding = HikaSpacing.md;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.primaryDeep;
    return HikaPressable(
      onTap: onPressed,
      builder: (context, _) => ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: HikaSpacing.minTouchTarget,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: _padding),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: _gap,
            children: [
              HikaIcon(HikaIcons.pin, size: _iconSize, color: color),
              Flexible(
                child: Text(
                  AppLocalizations.of(context).checkoutBranchMap,
                  style: context.textStyles.labelStrong.copyWith(color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
