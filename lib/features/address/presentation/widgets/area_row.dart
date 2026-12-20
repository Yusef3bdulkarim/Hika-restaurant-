import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_pressable.dart';
import '../../domain/entities/delivery_area.dart';

/// One area of the areas sheet (design `M2-07A-Area`): its name, and the fee
/// with the time under it at the other end. Read as one radio node.
///
/// The current one has a red name with a check next to it. A closed one is
/// faded, says so in place of the fee, and does not tap.
class AreaRow extends StatelessWidget {
  const AreaRow({
    required this.area,
    required this.isCurrent,
    required this.onTap,
    super.key,
  });

  final DeliveryArea area;
  final bool isCurrent;
  final VoidCallback onTap;

  /// From the design.
  static const _minHeight = 56.0;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.colors.border)),
      ),
      child: HikaPressable(
        onTap: area.isOpen ? onTap : null,
        checked: isCurrent,
        inMutuallyExclusiveGroup: true,
        builder: (context, _) => Container(
          constraints: const BoxConstraints(minHeight: _minHeight),
          padding: const EdgeInsets.symmetric(vertical: HikaSpacing.inline),
          child: Row(
            spacing: HikaSpacing.md,
            children: [
              Expanded(
                child: area.isOpen
                    ? _Name(area.name, isCurrent: isCurrent)
                    : _ClosedName(area.name, isCurrent: isCurrent),
              ),
              if (area.isOpen) _Fee(area.fee),
            ],
          ),
        ),
      ),
    );
  }
}

class _Name extends StatelessWidget {
  const _Name(this.name, {required this.isCurrent});

  final String name;
  final bool isCurrent;

  static const _checkSize = 18.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      spacing: HikaSpacing.inline,
      children: [
        Flexible(
          child: Text(
            name,
            style: context.textStyles.bodyStrong.copyWith(
              color: isCurrent ? c.primary : c.textPrimary,
            ),
          ),
        ),
        if (isCurrent)
          HikaIcon(HikaIcons.check, size: _checkSize, color: c.primary),
      ],
    );
  }
}

class _ClosedName extends StatelessWidget {
  const _ClosedName(this.name, {required this.isCurrent});

  final String name;
  final bool isCurrent;

  /// From the design.
  static const _opacity = 0.45;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: _opacity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Name(name, isCurrent: isCurrent),
          Text(
            AppLocalizations.of(context).areaClosed,
            style: context.textStyles.caption.copyWith(
              color: context.colors.warningFg,
            ),
          ),
        ],
      ),
    );
  }
}

class _Fee extends StatelessWidget {
  const _Fee(this.fee);

  final AreaFee fee;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final l10n = AppLocalizations.of(context);
    return switch (fee) {
      FixedFee(:final amount, :final minutes) => Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            l10n.money(amount),
            style: t.bodySemibold.copyWith(color: c.textPrimary),
          ),
          Text(
            l10n.areaMinutes(minutes),
            style: t.caption.copyWith(color: c.textSecondary),
          ),
        ],
      ),
      FeeByPhone() => Text(
        l10n.areaFeeByPhone,
        style: t.captionSemibold.copyWith(color: c.textSecondary),
      ),
    };
  }
}
