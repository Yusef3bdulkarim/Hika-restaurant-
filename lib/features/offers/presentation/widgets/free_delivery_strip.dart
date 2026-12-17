import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hika_icon.dart';

/// «توصيل مجاني للطلبات من 300 ج.م» over the offers (design `M4-14`).
class FreeDeliveryStrip extends StatelessWidget {
  const FreeDeliveryStrip({required this.minOrder, super.key});

  /// Smallest order with free delivery, in EGP.
  final int minOrder;

  static const _minHeight = 44.0;
  static const _icon = 22.0;

  // Off the 4 scale on purpose (design `M4-14`).
  static const _sidePadding = 14.0;
  static const _verticalPadding = 10.0;
  static const _gap = 10.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = AppLocalizations.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: _minHeight),
      padding: const EdgeInsets.symmetric(
        horizontal: _sidePadding,
        vertical: _verticalPadding,
      ),
      decoration: BoxDecoration(
        color: c.positiveTint,
        borderRadius: BorderRadius.circular(HikaRadii.md),
      ),
      child: Row(
        spacing: _gap,
        children: [
          HikaIcon(HikaIcons.delivery, size: _icon, color: c.positiveDeep),
          Expanded(
            child: Text(
              l10n.offersFreeDelivery(l10n.money(minOrder)),
              style: context.textStyles.labelStrong.copyWith(
                color: c.positiveDeep,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
