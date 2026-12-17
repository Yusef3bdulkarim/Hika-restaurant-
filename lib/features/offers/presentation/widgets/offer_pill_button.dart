import 'package:flutter/material.dart';

import '../../../../core/theme/hika_radii.dart';
import '../../../../core/theme/hika_spacing.dart';
import '../../../../core/theme/theme_context.dart';
import '../../../../core/widgets/hika_pressable.dart';

/// The small button on a ticket («استخدام», «اطلبه»): a 36 pill in a 48 touch
/// target (design `M4-14`).
///
/// [semanticLabel] names the offer too, because the same [label] is on many
/// tickets.
class OfferPillButton extends StatelessWidget {
  const OfferPillButton({
    required this.label,
    required this.semanticLabel,
    required this.onTap,
    super.key,
  });

  final String label;
  final String semanticLabel;
  final VoidCallback onTap;

  static const _height = 36.0;

  /// Off the 4 scale on purpose (design `M4-14`).
  static const _sidePadding = 18.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return HikaPressable(
      onTap: onTap,
      semanticLabel: semanticLabel,
      builder: (context, pressed) => ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: HikaSpacing.minTouchTarget,
          minHeight: HikaSpacing.minTouchTarget,
        ),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Container(
            constraints: const BoxConstraints(minHeight: _height),
            padding: const EdgeInsets.symmetric(horizontal: _sidePadding),
            decoration: BoxDecoration(
              color: pressed ? c.primaryPressed : c.primary,
              borderRadius: BorderRadius.circular(HikaRadii.full),
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                label,
                style: context.textStyles.labelStrong.copyWith(
                  color: c.onPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
