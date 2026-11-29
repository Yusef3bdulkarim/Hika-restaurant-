import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../theme/theme_context.dart';
import '../utils/formatters.dart';
import 'hika_icon.dart';
import 'hika_logo.dart';

enum _StampKind { order, delivered }

/// The Hika stamp (design `M1-Stamp`): the logo rings in one ink color with
/// the order number or the added balance inside, 168, turned −8°, at 0.94
/// opacity. Only on order confirmed and order delivered; anywhere else the
/// app uses the plain [HikaLogo]. Screen readers hear one label.
class HikaStamp extends StatelessWidget {
  /// Order confirmed: `primary` rings, the word logo and [number].
  const HikaStamp.order({required int number, super.key})
    : _kind = _StampKind.order,
      _value = number;

  /// Order delivered: `positive` rings, a check and the [amount] added to
  /// the balance in `positiveDeep`.
  const HikaStamp.delivered({required num amount, super.key})
    : _kind = _StampKind.delivered,
      _value = amount;

  static const size = 168.0;

  /// −8°, the resting turn.
  static const angle = -8 * math.pi / 180;
  static const opacity = 0.94;

  final _StampKind _kind;
  final num _value;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final l10n = AppLocalizations.of(context);
    final (ring, ink) = switch (_kind) {
      _StampKind.order => (c.primary, c.primary),
      _StampKind.delivered => (c.positive, c.positiveDeep),
    };
    final small = t.micro.copyWith(color: ink);
    // Stamp-only sizes, from `priceLarge` (20/700 Readex).
    final number = t.priceLarge.copyWith(
      fontSize: 32,
      height: 40 / 32,
      color: ink,
    );
    final amount = t.priceLarge.copyWith(
      fontSize: 24,
      height: 32 / 24,
      color: ink,
    );

    final (label, content) = switch (_kind) {
      _StampKind.order => (
        '${l10n.stampOrderNumber} $_value',
        [
          HikaLogo(width: 64, variant: HikaLogoVariant.word, color: ink),
          Text('$_value', textDirection: TextDirection.ltr, style: number),
          Text(l10n.stampOrderNumber, style: small),
        ],
      ),
      _StampKind.delivered => (
        '${l10n.stampAddedToBalance} ${l10n.money(_value)}',
        [
          HikaIcon(HikaIcons.check, size: 36, color: ink),
          Text('+${l10n.money(_value)}', style: amount),
          Text(l10n.stampAddedToBalance, style: small),
        ],
      ),
    };

    return Semantics(
      container: true,
      label: label,
      excludeSemantics: true,
      child: Transform.rotate(
        angle: angle,
        child: Opacity(
          opacity: opacity,
          child: SizedBox.square(
            dimension: size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                HikaLogo(
                  width: size,
                  variant: HikaLogoVariant.rings,
                  color: ring,
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 2,
                  children: content,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
