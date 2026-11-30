import 'package:flutter/material.dart';

import '../theme/hika_spacing.dart';
import '../theme/theme_context.dart';
import 'hika_pressable.dart';

/// A small text action inside a message: «إعادة المحاولة», «عرض السلة»
/// (designs `M1-Feedback`, `HO-C-Feedback`). `labelStrong`, at least 48 × 48.
///
/// `primaryDeep` on light backgrounds; [onDark] = `primaryTint` (snackbar).
/// [padding] is the space on each side; pass `0` to line the label up with
/// the text above it (inline alert). A null [onPressed] disables it.
class HikaLinkButton extends StatelessWidget {
  const HikaLinkButton({
    required this.label,
    required this.onPressed,
    this.onDark = false,
    this.padding = HikaSpacing.md,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool onDark;
  final double padding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = onPressed == null
        ? c.textDisabled
        : onDark
        ? c.primaryTint
        : c.primaryDeep;

    return HikaPressable(
      onTap: onPressed,
      builder: (context, _) => ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: HikaSpacing.minTouchTarget,
          minHeight: HikaSpacing.minTouchTarget,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: padding),
          child: Align(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              label,
              style: context.textStyles.labelStrong.copyWith(color: color),
            ),
          ),
        ),
      ),
    );
  }
}
