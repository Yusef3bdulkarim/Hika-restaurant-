import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_icon.dart';
import '../../../../core/widgets/hika_pressable.dart';
import '../../domain/entities/cart_preview.dart';

/// The promo code that is on the cart (design `M5-15-Parts`): the code, what it
/// takes off, and «إزالة». Below the lowest order of the code, how much is left
/// to it, read by screen readers when it appears.
///
/// It has no background: the discounts card draws it. A refused code is not
/// shown here, its field is.
class CartCodeChip extends StatelessWidget {
  const CartCodeChip({
    required this.code,
    required this.state,
    required this.showAmounts,
    required this.onRemove,
    super.key,
  });

  final String code;

  /// Null until the server answers for [code].
  final CodeState? state;

  /// False with a `LocalBill`: the code and «إزالة» only.
  final bool showAmounts;
  final VoidCallback onRemove;

  static const _iconSize = 22.0;

  // Design value, off the 4 scale.
  static const _gap = 10.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final t = context.textStyles;
    final (:discount, :belowMin) = switch (state) {
      CodeApplied(:final discount) when showAmounts && discount > 0 => (
        discount: discount,
        belowMin: null,
      ),
      final CodeBelowMin belowMin when showAmounts => (
        discount: null,
        belowMin: belowMin,
      ),
      CodeApplied() ||
      CodeBelowMin() ||
      CodeNotFound() ||
      CodeExpired() ||
      CodeUsed() ||
      null => (discount: null, belowMin: null),
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          // 56 high with the touch target of «إزالة». The warning sits 4 closer.
          padding: EdgeInsetsDirectional.fromSTEB(
            HikaSpacing.lg,
            HikaSpacing.xs,
            HikaSpacing.xs,
            belowMin == null ? HikaSpacing.xs : 0,
          ),
          child: Row(
            spacing: _gap,
            children: [
              HikaIcon(
                HikaIcons.offers,
                size: _iconSize,
                color: c.positiveDeep,
              ),
              Expanded(
                child: MergeSemantics(
                  // The amount goes under a long code.
                  child: Wrap(
                    spacing: _gap,
                    runSpacing: HikaSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _CodeBox(code: code),
                      if (discount != null)
                        Text(
                          l10n.offerAmountOff(l10n.money(discount)),
                          style: t.bodySemibold.copyWith(color: c.positiveDeep),
                        ),
                    ],
                  ),
                ),
              ),
              _RemoveButton(code: code, onTap: onRemove),
            ],
          ),
        ),
        if (belowMin != null) _BelowMin(state: belowMin),
      ],
    );
  }
}

/// The code on green, always left to right. A long code shrinks to the space.
class _CodeBox extends StatelessWidget {
  const _CodeBox({required this.code});

  final String code;

  // Design values.
  static const _minHeight = 26.0;
  static const _letterSpacing = 0.5;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      constraints: const BoxConstraints(minHeight: _minHeight),
      padding: const EdgeInsets.symmetric(horizontal: HikaSpacing.sm),
      decoration: BoxDecoration(
        color: c.positiveTint,
        borderRadius: BorderRadius.circular(HikaRadii.sm),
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
            style: context.textStyles.captionSemibold.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: _letterSpacing,
              color: c.positiveDeep,
            ),
          ),
        ),
      ),
    );
  }
}

class _RemoveButton extends StatelessWidget {
  const _RemoveButton({required this.code, required this.onTap});

  final String code;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return HikaPressable(
      onTap: onTap,
      semanticLabel: l10n.cartCodeRemove(code),
      builder: (context, _) => ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: HikaSpacing.minTouchTarget,
          minHeight: HikaSpacing.minTouchTarget,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: HikaSpacing.md),
          child: Align(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              l10n.cartRemoveLine,
              style: context.textStyles.labelStrong.copyWith(
                color: context.colors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Why the code takes nothing off yet, and how much is left.
class _BelowMin extends StatelessWidget {
  const _BelowMin({required this.state});

  final CodeBelowMin state;

  static const _iconSize = 16.0;

  // Design values, off the 4 scale.
  static const _iconTop = 2.0;
  static const _bottomPadding = 14.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.colors;
    final caption = context.textStyles.caption;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          HikaSpacing.lg,
          0,
          HikaSpacing.lg,
          _bottomPadding,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: HikaSpacing.inline,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: _iconTop),
              child: HikaIcon(
                HikaIcons.info,
                size: _iconSize,
                color: c.warningFg,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.cartCodeBelowMin(
                      state.code,
                      l10n.money(state.minOrder),
                    ),
                    style: caption.copyWith(color: c.warningFg),
                  ),
                  Text(
                    l10n.cartCodeLeft(l10n.money(state.left)),
                    style: caption.copyWith(color: c.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
