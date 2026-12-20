import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_button.dart';
import '../../../../core/widgets/hika_icon.dart';

/// The buttons of [AreaNotFoundSheet].
enum AreaNotFoundChoice { call, pickup, back }

/// What a customer whose area is not in the list can do (design `M2-07A-Area`,
/// `notfound`). The body of a core sheet with no title.
class AreaNotFoundSheet extends StatelessWidget {
  const AreaNotFoundSheet({
    required this.canCall,
    required this.offersPickup,
    required this.onChosen,
    super.key,
  });

  /// Whether the restaurant phone is known.
  final bool canCall;
  final bool offersPickup;
  final ValueChanged<AreaNotFoundChoice> onChosen;

  /// From the design, off the spacing scale.
  static const _top = 22.0;
  static const _buttonsTop = 20.0;
  static const _buttonGap = 10.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        HikaSpacing.screenMargin,
        _top,
        HikaSpacing.screenMargin,
        HikaSpacing.lg,
      ),
      child: Column(
        children: [
          _Info(
            message: canCall
                ? l10n.areaNotFoundMessage
                : l10n.areaNotFoundMessageNoPhone,
          ),
          const SizedBox(height: _buttonsTop),
          if (canCall) ...[
            HikaButton.primary(
              label: l10n.maintenanceCall,
              size: HikaButtonSize.large,
              icon: HikaIcons.phone,
              onPressed: () => onChosen(AreaNotFoundChoice.call),
            ),
            const SizedBox(height: _buttonGap),
          ],
          if (offersPickup) ...[
            HikaButton.secondary(
              label: l10n.areaPickup,
              size: HikaButtonSize.large,
              icon: HikaIcons.branch,
              onPressed: () => onChosen(AreaNotFoundChoice.pickup),
            ),
            const SizedBox(height: _buttonGap),
          ],
          HikaButton.text(
            label: l10n.areasBack,
            onPressed: () => onChosen(AreaNotFoundChoice.back),
          ),
        ],
      ),
    );
  }
}

/// A pin in a circle over the title and [message].
class _Info extends StatelessWidget {
  const _Info({required this.message});

  final String message;

  /// From the design.
  static const _circleSize = 64.0;
  static const _iconSize = 30.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    return Column(
      children: [
        Container(
          width: _circleSize,
          height: _circleSize,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: c.surfaceMuted,
            shape: BoxShape.circle,
          ),
          child: HikaIcon(
            HikaIcons.pin,
            size: _iconSize,
            color: c.textSecondary,
          ),
        ),
        const SizedBox(height: HikaSpacing.md),
        Semantics(
          header: true,
          namesRoute: true,
          child: Text(
            AppLocalizations.of(context).areaNotFoundTitle,
            textAlign: TextAlign.center,
            style: t.h2,
          ),
        ),
        const SizedBox(height: HikaSpacing.sm),
        Text(
          message,
          textAlign: TextAlign.center,
          style: t.body.copyWith(color: c.textSecondary),
        ),
      ],
    );
  }
}
