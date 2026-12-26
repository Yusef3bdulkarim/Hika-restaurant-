import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_motion.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../domain/entities/cart_preview.dart';

/// The bar over the bottom nav of the cart (design `M5-15-Cart`): the free
/// delivery strip, then the checkout button with the total of the bill.
class CartFooter extends StatelessWidget {
  const CartFooter({
    required this.bill,
    required this.strip,
    required this.nothingToOrder,
    required this.onCheckout,
    super.key,
  });

  /// Null while the area is not here: the button has no total then.
  final CartPreview? bill;

  /// Not read from [bill]: it stays for the moment [bill] is not of the cart on
  /// the screen, so the footer keeps its height.
  final FooterStrip strip;

  /// No line can be ordered: the button is off and says why.
  final bool nothingToOrder;
  final VoidCallback onCheckout;

  // Design value, off the 4 scale.
  static const _gap = 10.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final total = bill?.total;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: HikaSpacing.lg,
        vertical: HikaSpacing.md,
      ),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: _gap,
        children: [
          ?switch (strip) {
            NoStrip() => null,
            FreeDeliveryLeft(:final left, :final progress) => _Strip(
              icon: HikaIcons.delivery,
              iconColor: c.textSecondary,
              text: l10n.cartFreeDeliveryLeft(l10n.money(left)),
              textStyle: context.textStyles.captionStrong.copyWith(
                color: c.textPrimary,
              ),
              progress: progress,
              barColor: c.primary,
            ),
            FreeDeliveryReached() => _Strip(
              icon: HikaIcons.check,
              iconColor: c.positiveDeep,
              text: l10n.cartFreeDeliveryReached,
              textStyle: context.textStyles.captionSemibold.copyWith(
                color: c.positiveDeep,
              ),
              progress: 1,
              barColor: c.positive,
            ),
          },
          HikaButton.primary(
            label: l10n.cartCheckout,
            price: total == null ? null : l10n.money(total),
            priceLoading: total == null,
            size: HikaButtonSize.large,
            disabledReason: l10n.cartNothingToOrder,
            onPressed: nothingToOrder ? null : onCheckout,
          ),
        ],
      ),
    );
  }
}

/// [text] over a thin bar filled up to [progress]. The bar moves to a new
/// progress over [HikaMotion.base], or at once with reduced motion. Screen
/// readers hear the text when it changes; the bar says nothing more.
class _Strip extends StatelessWidget {
  const _Strip({
    required this.icon,
    required this.iconColor,
    required this.text,
    required this.textStyle,
    required this.progress,
    required this.barColor,
  });

  final HikaIcons icon;
  final Color iconColor;
  final String text;
  final TextStyle textStyle;

  /// 0-1.
  final double progress;
  final Color barColor;

  // Design values.
  static const _iconSize = 16.0;
  static const _barHeight = 4.0;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: true,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: HikaSpacing.inline,
      children: [
        Row(
          spacing: HikaSpacing.inline,
          children: [
            HikaIcon(icon, size: _iconSize, color: iconColor),
            Expanded(child: Text(text, style: textStyle)),
          ],
        ),
        Container(
          height: _barHeight,
          alignment: AlignmentDirectional.centerStart,
          decoration: ShapeDecoration(
            color: context.colors.surfaceMuted,
            shape: const StadiumBorder(),
          ),
          child: AnimatedFractionallySizedBox(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : HikaMotion.base,
            widthFactor: progress,
            heightFactor: 1,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: barColor,
                shape: const StadiumBorder(),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
