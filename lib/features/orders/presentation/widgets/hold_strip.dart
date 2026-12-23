import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_icon.dart';
import 'hold_timer.dart';

/// The strip at the top of the transfer page (design `M5-18-Transfer`):
/// «طلب #1024» and «محجوز حتى 10:05 م», blue. In the last 10 minutes it is
/// amber with the countdown (`M5-18-Expiring`, plan 08 X2, X32). While the
/// picture uploads in a hold the restaurant extended, only the line
/// «جار رفع الإيصال ويبقى الطلب محجوزا حتى ينتهي الرفع», blue
/// (`M5-18-HoldExtended`, X18). The page gives the margins.
class HoldStrip extends StatelessWidget {
  const HoldStrip({
    required this.orderNumber,
    required this.holdUntil,
    required this.uploadsInExtendedHold,
    this.clock = DateTime.now,
    super.key,
  });

  final int orderNumber;

  /// When the hold ends, as the order has it.
  final DateTime holdUntil;

  /// The picture uploads and the restaurant extended the hold (X18).
  final bool uploadsInExtendedHold;

  /// The current time; tests pass a fake one.
  final DateTime Function() clock;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (uploadsInExtendedHold) {
      return _Strip(child: Text(l10n.transferExtended));
    }
    final order = Text(l10n.transferOrder(orderNumber));
    final heldUntil = Text(
      l10n.transferHeldUntil(l10n.time(holdUntil.toLocal())),
    );
    return HoldTimer(
      end: holdUntil,
      clock: clock,
      builder: (context, left) => _Strip(
        countdown: left,
        child: Wrap(spacing: HikaSpacing.md, children: [order, heldUntil]),
      ),
    );
  }
}

/// Blue, or amber with the [countdown] when there is one. Blue is read by
/// screen readers when it appears or changes. Amber is not a live region, so
/// its countdown is not read every second.
class _Strip extends StatelessWidget {
  const _Strip({required this.child, this.countdown});

  final Widget child;
  final Duration? countdown;

  // Design values, off the 4 scale.
  static const _padding = EdgeInsets.symmetric(horizontal: 14, vertical: 10);
  static const _iconSize = 20.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final countdown = this.countdown;
    final (background, foreground, icon) = countdown == null
        ? (c.infoBg, c.infoFg, c.infoFg)
        : (c.warningBg, c.warningFg, c.warningIcon);
    final style = context.textStyles.label.copyWith(color: foreground);
    return Semantics(
      container: true,
      liveRegion: countdown == null,
      child: Container(
        padding: _padding,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(HikaRadii.md),
        ),
        // The texts of [child] take their style from here.
        child: DefaultTextStyle.merge(
          style: style,
          child: Row(
            spacing: HikaSpacing.sm,
            children: [
              HikaIcon(HikaIcons.clock, size: _iconSize, color: icon),
              Expanded(child: child),
              if (countdown != null)
                HoldCountdown(
                  left: countdown,
                  style: style.copyWith(fontWeight: FontWeight.w700),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
