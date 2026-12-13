import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_colors.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_badge.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_pressable.dart';
import '../../domain/entities/menu_item.dart';
import '../../domain/utils/menu_item_display.dart';

/// «الحجم» with one card per size [item] has (design `M4-12`): a circle that
/// grows with the size, the size name and its price at [now] (after an active
/// discount). [selected] is drawn chosen; a sold out size reads «نفد اليوم»
/// and takes no taps. The caller hides the picker for a fixed price item.
class ItemSizePicker extends StatelessWidget {
  const ItemSizePicker({
    required this.item,
    required this.selected,
    required this.now,
    required this.onChosen,
    super.key,
  });

  final MenuItem item;
  final SizeKey? selected;

  /// Decides the discount.
  final DateTime now;
  final ValueChanged<SizeKey> onChosen;

  /// Off the spacing scale, from the design.
  static const _titleMinHeight = 28.0;

  @override
  Widget build(BuildContext context) {
    final t = context.textStyles;
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    final discount = item.discountAt(now);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: HikaSpacing.md,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _titleMinHeight),
          child: Row(
            spacing: HikaSpacing.sm,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l10n.itemSizeTitle,
                  style: t.h3.copyWith(color: c.textPrimary),
                ),
              ),
              HikaBadge(label: l10n.itemRequired, tone: HikaBadgeTone.neutral),
            ],
          ),
        ),
        Semantics(
          container: true,
          label: l10n.itemSizeGroupLabel(item.name),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: HikaSpacing.sm,
              children: [
                for (final size in item.sizes)
                  Expanded(
                    child: _SizeCard(
                      size: size,
                      price: discount == null
                          ? size.price
                          : discountedPrice(size.price, discount.percent),
                      chosen: size.key == selected,
                      onTap: size.soldOut ? null : () => onChosen(size.key),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// One size: chosen = 1.5 primary border, tint and a check, so never color
/// only. Sold out = faded circle and «نفد اليوم», no taps.
class _SizeCard extends StatelessWidget {
  const _SizeCard({
    required this.size,
    required this.price,
    required this.chosen,
    required this.onTap,
  });

  final ItemSize size;

  /// [size]'s price after an active discount.
  final int price;
  final bool chosen;
  final VoidCallback? onTap;

  // Off the spacing scale, from the design.
  static const _minHeight = 136.0;
  static const _padding = EdgeInsets.fromLTRB(4, 10, 4, 12);
  static const _circleBox = 72.0;
  static const _nameTop = 6.0;
  static const _check = 20.0;
  static const _checkIcon = 14.0;
  static const _soldOutOpacity = 0.4;

  double get _circle => switch (size.key) {
    SizeKey.small => 44,
    SizeKey.medium => 56,
    SizeKey.large => 68,
  };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final l10n = AppLocalizations.of(context);
    final soldOut = size.soldOut;
    final name = switch (size.key) {
      SizeKey.small => l10n.itemSizeSmall,
      SizeKey.medium => l10n.itemSizeMedium,
      SizeKey.large => l10n.itemSizeLarge,
    };
    final detail = soldOut ? l10n.menuSoldOutToday : l10n.money(price);

    final (Color background, BoxBorder border) = switch ((chosen, soldOut)) {
      (true, _) => (c.primaryTint, Border.all(color: c.primary, width: 1.5)),
      (false, true) => (c.background, Border.all(color: c.borderStrong)),
      (false, false) => (c.surface, Border.all(color: c.border)),
    };

    return HikaPressable(
      onTap: onTap,
      checked: chosen,
      inMutuallyExclusiveGroup: true,
      semanticLabel: '$name\n$detail',
      builder: (context, _) => ExcludeSemantics(
        child: Container(
          constraints: const BoxConstraints(minHeight: _minHeight),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(HikaRadii.lg),
            border: border,
          ),
          child: Stack(
            children: [
              Padding(
                padding: _padding,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: _circleBox,
                      child: Center(
                        child: Opacity(
                          opacity: soldOut ? _soldOutOpacity : 1,
                          child: _circleArt(c),
                        ),
                      ),
                    ),
                    const SizedBox(height: _nameTop),
                    Text(
                      name,
                      textAlign: TextAlign.center,
                      style: t.bodySemibold.copyWith(
                        fontWeight: chosen ? FontWeight.w700 : null,
                        color: switch ((chosen, soldOut)) {
                          (true, _) => c.primaryDeep,
                          (false, true) => c.textDisabled,
                          (false, false) => c.textPrimary,
                        },
                      ),
                    ),
                    Text(
                      detail,
                      textAlign: TextAlign.center,
                      style: (chosen ? t.captionSemibold : t.caption).copyWith(
                        color: chosen ? c.primaryDeep : c.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (chosen)
                PositionedDirectional(
                  top: HikaSpacing.sm,
                  end: HikaSpacing.sm,
                  child: _checkMark(c),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// The pizza stand-in: a muted circle with the oven icon, sized by [size].
  Widget _circleArt(HikaColors c) => Container(
    width: _circle,
    height: _circle,
    decoration: BoxDecoration(color: c.surfaceMuted, shape: BoxShape.circle),
    alignment: Alignment.center,
    child: HikaIcon(HikaIcons.oven, size: _circle / 2, color: c.textSecondary),
  );

  Widget _checkMark(HikaColors c) => Container(
    width: _check,
    height: _check,
    decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle),
    alignment: Alignment.center,
    child: HikaIcon(HikaIcons.check, size: _checkIcon, color: c.onPrimary),
  );
}
