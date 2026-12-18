import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_badge.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/hika_logo.dart';
import '../../../auth/domain/entities/auth_reason.dart';
import '../../../auth/presentation/account_gate.dart';

/// The short points card on Home (design `M3-08`, short version of
/// `M1-Loyalty`). Until E9 there are no points: [HomePointsCard.guest] asks
/// for an account, [HomePointsCard.firstTime] shows an empty bronze card.
/// The first time card opens nothing and has no chevron until E9 brings the
/// wallet. It brings its own space above and on the sides.
class HomePointsCard extends StatelessWidget {
  const HomePointsCard.guest({super.key}) : _isGuest = true;

  const HomePointsCard.firstTime({super.key}) : _isGuest = false;

  final bool _isGuest;

  static const markSize = 52.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        HikaSpacing.screenMargin,
        HikaSpacing.lg,
        HikaSpacing.screenMargin,
        0,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border.all(color: colors.border),
          borderRadius: BorderRadius.circular(HikaRadii.lg),
        ),
        child: Padding(
          padding: const EdgeInsets.all(HikaSpacing.lg),
          child: _isGuest ? const _GuestBody() : const _FirstTimeBody(),
        ),
      ),
    );
  }
}

class _GuestBody extends StatelessWidget {
  const _GuestBody();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, constraints) => Row(
        spacing: HikaSpacing.md,
        children: [
          const HikaLogo(width: HomePointsCard.markSize),
          Expanded(
            child: Text(
              l10n.homePointsGuest,
              style: context.textStyles.bodySmall.copyWith(
                color: context.colors.textPrimary,
              ),
            ),
          ),
          // Half the row at most: a large font wraps the label, no overflow.
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: constraints.maxWidth / 2),
            // Hugs its label (the secondary button fills the width otherwise).
            child: IntrinsicWidth(
              child: HikaButton.secondary(
                label: l10n.homePointsCreateAccount,
                onPressed: () =>
                    unawaited(requireAccount(context, AuthReason.loyalty)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FirstTimeBody extends StatelessWidget {
  const _FirstTimeBody();

  // Off the spacing scale, from the design.
  static const _barHeight = 6.0;
  static const _titleGap = 2.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final styles = context.textStyles;
    return Semantics(
      container: true,
      label: l10n.homePointsFirstTimeLabel,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: HikaSpacing.md,
            children: [
              const HikaLogo(width: HomePointsCard.markSize),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: _titleGap,
                  children: [
                    Wrap(
                      spacing: HikaSpacing.sm,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          l10n.homePointsTitle,
                          style: styles.caption.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                        const _BronzeChip(),
                      ],
                    ),
                    Text(
                      l10n.homePointsZero,
                      style: styles.priceLarge.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: HikaSpacing.md),
          // Empty progress bar: no points yet.
          Container(
            height: _barHeight,
            decoration: BoxDecoration(
              color: colors.surfaceMuted,
              borderRadius: BorderRadius.circular(HikaRadii.full),
            ),
          ),
          const SizedBox(height: HikaSpacing.inline),
          Text(
            l10n.homePointsFirstOrder,
            style: styles.caption.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// «برونزي» in the bronze tier colors, shaped as a `HikaBadge`.
class _BronzeChip extends StatelessWidget {
  const _BronzeChip();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ConstrainedBox(
      // minHeight, not height: the text grows with the font scale.
      constraints: const BoxConstraints(minHeight: HikaBadge.minHeight),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.tierBronzeTint,
          borderRadius: BorderRadius.circular(HikaRadii.sm),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: HikaSpacing.sm),
          // Hugs the text and centers it inside the minimum height.
          child: Align(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              AppLocalizations.of(context).homePointsTierBronze,
              style: context.textStyles.micro.copyWith(
                color: colors.tierBronze,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
