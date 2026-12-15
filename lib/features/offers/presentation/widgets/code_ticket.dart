import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/dashed_border_painter.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../cart/presentation/bloc/cart_bloc.dart';
import '../../../cart/presentation/use_promo_code.dart';
import '../../domain/entities/offers.dart';
import '../../domain/entities/promo_code.dart';
import 'offer_end_label.dart';
import 'offer_pill_button.dart';
import 'offer_ticket.dart';

/// A promo code (design `M4-14`): «استخدام» puts it in the cart, then the
/// ticket says «سيطبق في السلة» as long as the cart has exactly this code.
class CodeTicket extends StatelessWidget {
  const CodeTicket({required this.offer, super.key});

  final CodeOffer offer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final PromoCode(:code, value: promo) = offer.code;
    final (:value, :unit, :discount) = switch (promo) {
      PercentOff(:final percent) => (
        value: '$percent%',
        unit: l10n.offerStubDiscount,
        discount: l10n.menuBadgeDiscount(percent),
      ),
      AmountOff(:final amount) => (
        value: formatNumber(amount),
        unit: l10n.offerStubPounds,
        discount: l10n.offerAmountOff(l10n.money(amount)),
      ),
    };
    return Semantics(
      container: true,
      // Says the discount: screen readers skip the stub.
      label: l10n.offerCodeTicket(code, discount),
      child: BlocSelector<CartBloc, CartState, bool>(
        selector: (state) => state.cart.promoCode == code,
        builder: (context, inCart) => OfferTicket(
          value: value,
          unit: unit,
          highlighted: inCart,
          body: _Body(offer: offer),
          footer: inCart
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _CodeBox(code: code),
                    const _InCartStatus(),
                  ],
                )
              : Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: HikaSpacing.sm,
                  children: [
                    _CodeBox(code: code),
                    OfferPillButton(
                      label: l10n.offerUse,
                      semanticLabel: l10n.offerUseCode(code),
                      onTap: () => usePromoCode(context, code),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.offer});

  final CodeOffer offer;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final l10n = AppLocalizations.of(context);
    final PromoCode(:value, :minOrder) = offer.code;
    final lines = [
      ?switch (value) {
        PercentOff(:final maxDiscount?) => l10n.offerMaxDiscount(
          l10n.money(maxDiscount),
        ),
        PercentOff() => null,
        AmountOff(:final amount) => l10n.offerAmountOff(l10n.money(amount)),
      },
      if (minOrder != null) l10n.offerMinOrder(l10n.money(minOrder)),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        Text(
          l10n.offerWholeOrder,
          style: t.micro.copyWith(
            fontWeight: FontWeight.w600,
            color: c.textSecondary,
          ),
        ),
        for (final line in lines)
          Text(line, style: t.bodySemibold.copyWith(color: c.textPrimary)),
        OfferEndLabel(offer: offer),
      ],
    );
  }
}

/// The code in a dashed box, always left to right. A long code shrinks to the
/// ticket. Screen readers skip it: the ticket label says the code.
class _CodeBox extends StatelessWidget {
  const _CodeBox({required this.code});

  final String code;

  static const _minHeight = 36.0;

  // Off the 4 scale on purpose (design `M4-14`).
  static const _sidePadding = 10.0;
  static const _radius = 10.0;
  static const _borderWidth = 1.5;
  static const _letterSpacing = 1.5;

  /// Makes the box as high as the button's touch target next to it.
  static const _margin = EdgeInsets.symmetric(
    vertical: (HikaSpacing.minTouchTarget - _minHeight) / 2,
  );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: Padding(
        padding: _margin,
        child: CustomPaint(
          foregroundPainter: DashedBorderPainter(
            color: c.borderStrong,
            radius: _radius,
            strokeWidth: _borderWidth,
          ),
          child: Container(
            constraints: const BoxConstraints(minHeight: _minHeight),
            padding: const EdgeInsets.symmetric(horizontal: _sidePadding),
            decoration: BoxDecoration(
              color: c.background,
              borderRadius: BorderRadius.circular(_radius),
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  code,
                  textDirection: TextDirection.ltr,
                  maxLines: 1,
                  style: context.textStyles.bodySemibold.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: _letterSpacing,
                    color: c.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// «سيطبق في السلة», read out when it appears.
class _InCartStatus extends StatelessWidget {
  const _InCartStatus();

  static const _minHeight = 36.0;
  static const _check = 18.0;

  /// The bottom one is what the button row leaves under its 36 button.
  static const _margin = EdgeInsets.only(top: 2, bottom: 6);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Padding(
        padding: _margin,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _minHeight),
          child: Row(
            spacing: HikaSpacing.xs,
            children: [
              HikaIcon(HikaIcons.check, size: _check, color: c.positiveDeep),
              Flexible(
                child: Text(
                  AppLocalizations.of(context).offerCodeInCart,
                  style: context.textStyles.captionSemibold.copyWith(
                    fontWeight: FontWeight.w700,
                    color: c.positiveDeep,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
