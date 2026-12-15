import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../domain/entities/offers.dart';
import '../../domain/utils/build_offers.dart';

/// When an offer ends (assumption 8): «ينتهي غدا» in orange with a clock when
/// few days are left, else the date «حتى 5 نوفمبر».
class OfferEndLabel extends StatelessWidget {
  const OfferEndLabel({required this.offer, super.key});

  final Offer offer;

  /// Off the 4 scale on purpose (design `M4-14`).
  static const _clock = 14.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final l10n = AppLocalizations.of(context);
    if (offer.daysLeft > endingSoonDays) {
      return Text(
        l10n.offerUntil(l10n.dayMonth(offer.lastDay)),
        style: t.caption.copyWith(color: c.textSecondary),
      );
    }
    return Row(
      spacing: HikaSpacing.xs,
      children: [
        HikaIcon(HikaIcons.clock, size: _clock, color: c.warningIcon),
        Flexible(
          child: Text(
            l10n.offerEndsSoon(offer.daysLeft),
            style: t.captionSemibold.copyWith(color: c.warningFg),
          ),
        ),
      ],
    );
  }
}
